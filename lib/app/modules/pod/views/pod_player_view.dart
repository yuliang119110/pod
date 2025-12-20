import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:pod/app/services/note_service.dart';
import 'package:pod/app/services/speech_service.dart';
import 'package:pod/app/services/recorder_service.dart';
import 'package:pod/app/api/audio_api.dart';
import 'package:pod/app/api/llm_api.dart';
import 'package:pod/app/modules/pod/controllers/pod_controller.dart';
import 'package:pod/app/modules/pod/views/pod_view.dart';
import 'package:pod/app/modules/pod/views/my_notes_view.dart';

class PodPlayerView extends StatefulWidget {
  final int chapterIndex;
  final CardStyle cardStyle;
  final String dataId;

  const PodPlayerView({
    super.key,
    required this.chapterIndex,
    required this.cardStyle,
    required this.dataId,
  });

  @override
  State<PodPlayerView> createState() => _PodPlayerViewState();
}

class _PodPlayerViewState extends State<PodPlayerView>
    with TickerProviderStateMixin {
  final PodController controller = Get.find<PodController>();
  final NoteService noteService = Get.find<NoteService>();
  final ScrollController _scrollController = ScrollController();
  
  // 语音识别服务
  final SpeechService _speech = SpeechService();
  final RecorderService _recorder = RecorderService();
  bool _useBaiduApi = false; // 是否使用百度 API

  late AnimationController _saveAnimController;
  late Animation<double> _saveAnimation;
  bool _showSaveSuccess = false;

  bool _isListening = false;
  bool _isProcessing = false;
  String _currentText = '';

  List<String> _cleanedTexts = [];

  @override
  void initState() {
    super.initState();
    _initPlayer();
    _initSpeech();

    _saveAnimController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _saveAnimation = CurvedAnimation(
      parent: _saveAnimController,
      curve: Curves.elasticOut,
    );
  }

  Future<void> _initSpeech() async {
    // 尝试初始化系统语音识别
    final ok = await _speech.init();
    if (!ok) {
      print('[VOICE] 系统语音识别不可用，使用百度 API');
      _useBaiduApi = true;
      await _recorder.init();
    } else {
      _speech.onResult = (text) {
        setState(() => _currentText = text);
      };
      _speech.onFinalResult = (text) async {
        if (text.isNotEmpty) {
          await _processRecognitionResult(text);
        }
      };
    }
  }

  Future<void> _processRecognitionResult(String text) async {
    print('[VOICE] 识别结果: $text');
    
    setState(() {
      _isListening = false;
      _isProcessing = true;
      _currentText = '';
    });

    // 检测是否是翻译指令
    final isTranslateCommand = _isTranslateKeyword(text);
    
    if (isTranslateCommand) {
      // 翻译当前字幕
      await _translateCurrentSubtitles();
    } else {
      // 章节筛选功能
      Get.snackbar(
        '识别成功',
        text,
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 2),
        backgroundColor: Colors.green.shade400,
        colorText: Colors.white,
      );

      await controller.filterChaptersByQuery(text);

      // 筛选完成后返回 Pod 页面查看结果
      if (controller.filteredChapters.isNotEmpty) {
        Get.back();
        Get.snackbar(
          '筛选完成',
          '找到 ${controller.filteredChapters.length} 个相关章节',
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 2),
          backgroundColor: Colors.green.shade400,
          colorText: Colors.white,
        );
      }
    }

    setState(() => _isProcessing = false);
  }

  /// 检测是否包含翻译关键字
  bool _isTranslateKeyword(String text) {
    final keywords = ['翻译', '翻譯', 'translate', 'translation', '译', '譯'];
    final lowerText = text.toLowerCase();
    return keywords.any((k) => lowerText.contains(k));
  }

  /// 翻译当前章节字幕
  Future<void> _translateCurrentSubtitles() async {
    if (_cleanedTexts.isEmpty) {
      Get.snackbar('无内容', '当前没有可翻译的字幕',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.orange.shade400,
          colorText: Colors.white);
      return;
    }

    Get.snackbar(
      '正在翻译...',
      '请稍候',
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 2),
      backgroundColor: Colors.blue.shade400,
      colorText: Colors.white,
    );

    final translated = await LlmApi.translateSubtitles(subtitles: _cleanedTexts);
    
    if (translated != null && translated.isNotEmpty) {
      setState(() {
        _cleanedTexts = translated;
      });
      Get.snackbar(
        '翻译完成',
        '字幕已更新',
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 2),
        backgroundColor: Colors.green.shade400,
        colorText: Colors.white,
      );
    } else {
      Get.snackbar(
        '翻译失败',
        '请重试',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade400,
        colorText: Colors.white,
      );
    }
  }

  Future<void> _initPlayer() async {
    await controller.selectChapter(widget.chapterIndex);
    _buildTextCache();
    await controller.play();
  }

  void _buildTextCache() {
    final chapterData =
        controller.allChapters[controller.selectedChapterIndex.value];
    _cleanedTexts =
        chapterData.chapter.subtitles.map((s) => _cleanText(s.text)).toList();
  }

  String _cleanText(String text) {
    return text
        .replaceAll(RegExp(r'^>>\s*'), '')
        .replaceAll(RegExp(r'\s*>>\s*'), ' ')
        .trim();
  }

  void _saveNote(String text) {
    if (text.trim().isEmpty) return;
    final chapterData =
        controller.allChapters[controller.selectedChapterIndex.value];
    // 使用当前章节的 dataId，而不是初始传入的 widget.dataId
    // 因为用户可能在播放器中切换到不同视频的章节
    noteService.addNote(
      text: text.trim(),
      chapterTitle: chapterData.chapter.chapterTitle,
      cardStyle: widget.cardStyle,
      dataId: chapterData.dataId,
    );
    _showSaveAnimation();
  }

  void _showSaveAnimation() {
    setState(() => _showSaveSuccess = true);
    _saveAnimController.forward(from: 0).then((_) {
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) setState(() => _showSaveSuccess = false);
      });
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _saveAnimController.dispose();
    _speech.dispose();
    _recorder.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = widget.cardStyle.color;
    final overlayColor = Color.lerp(bgColor, Colors.white, 0.6)!;

    return Scaffold(
      body: GestureDetector(
        onDoubleTap: controller.togglePlayPause,
        child: Stack(
          children: [
            Positioned.fill(
              child: Container(
                color: bgColor,
                child: CustomPaint(
                  size: Size.infinite,
                  painter: PatternPainter(bgColor, widget.cardStyle.pattern),
                ),
              ),
            ),
            Positioned.fill(
              child: Container(color: overlayColor.withOpacity(0.55)),
            ),
            SafeArea(
              child: Column(
                children: [
                  _buildTopBar(),
                  Expanded(child: _buildSubtitleContent()),
                  _buildVoiceButton(),
                ],
              ),
            ),
            if (_showSaveSuccess) _buildSaveSuccessOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _buildSaveSuccessOverlay() {
    return Positioned.fill(
      child: IgnorePointer(
        child: Container(
          color: Colors.black26,
          child: Center(
            child: ScaleTransition(
              scale: _saveAnimation,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle,
                        color: Colors.greenAccent, size: 48),
                    SizedBox(height: 12),
                    Text('Saved!',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black87, size: 26),
            onPressed: () {
              controller.pause();
              Get.back();
            },
          ),
          const Spacer(),
          Obx(() => GestureDetector(
                onTap: controller.togglePlayPause,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        controller.isPlaying.value
                            ? Icons.pause
                            : Icons.play_arrow,
                        color: Colors.black87,
                        size: 20,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        controller.isPlaying.value ? 'Playing' : 'Paused',
                        style: const TextStyle(
                            color: Colors.black87, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              )),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.person_outline,
                color: Colors.black87, size: 26),
            onPressed: () => Get.to(() => const MyNotesView()),
          ),
        ],
      ),
    );
  }

  Widget _buildSubtitleContent() {
    return Obx(() {
      final chapterIndex = controller.selectedChapterIndex.value;
      if (chapterIndex < 0 || chapterIndex >= controller.allChapters.length) {
        return const Center(child: Text('No content'));
      }

      final chapterData = controller.allChapters[chapterIndex];
      final subtitles = chapterData.chapter.subtitles;
      final currentIndex = controller.currentSubtitleIndex.value;

      if (subtitles.isEmpty) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            chapterData.chapter.chapterTitle,
            style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: Colors.black87,
                height: 1.4),
          ),
        );
      }

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients && currentIndex >= 0) {
          final targetOffset = (currentIndex * 45.0)
              .clamp(0.0, _scrollController.position.maxScrollExtent);
          if ((targetOffset - _scrollController.offset).abs() > 50) {
            _scrollController.animateTo(
              targetOffset,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
            );
          }
        }
      });

      return SingleChildScrollView(
        controller: _scrollController,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: _buildSelectableText(subtitles, currentIndex),
      );
    });
  }

  Widget _buildSelectableText(List subtitles, int currentIndex) {
    if (_cleanedTexts.isEmpty) {
      _cleanedTexts = subtitles.map((s) => _cleanText(s.text)).toList();
    }

    return Text.rich(
      TextSpan(
        children: List.generate(_cleanedTexts.length, (index) {
          final isActive = index == currentIndex;
          final isPast = index < currentIndex;
          final text = _cleanedTexts[index];

          return TextSpan(
            text: '$text ',
            style: TextStyle(
              fontSize: 22,
              fontWeight: isActive ? FontWeight.w700 : FontWeight.w400,
              color: isActive
                  ? Colors.black
                  : isPast
                      ? Colors.black54
                      : Colors.black38,
              height: 1.6,
              letterSpacing: 0.2,
            ),
            recognizer: LongPressGestureRecognizer()
              ..onLongPress = () {
                HapticFeedback.mediumImpact();
                _showTextMenu(text);
              },
          );
        }),
      ),
    );
  }

  void _showTextMenu(String text) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Text(
              text,
              style: const TextStyle(fontSize: 16, color: Colors.black87),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildMenuButton(
                  icon: Icons.copy,
                  label: 'Copy',
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: text));
                    Navigator.pop(ctx);
                    Get.snackbar(
                      'Copied',
                      'Text copied to clipboard',
                      snackPosition: SnackPosition.BOTTOM,
                      duration: const Duration(seconds: 1),
                    );
                  },
                ),
                _buildMenuButton(
                  icon: Icons.bookmark_add,
                  label: 'Save Note',
                  onTap: () {
                    Navigator.pop(ctx);
                    _saveNote(text);
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: Colors.black87, size: 24),
          ),
          const SizedBox(height: 8),
          Text(label,
              style: const TextStyle(fontSize: 13, color: Colors.black54)),
        ],
      ),
    );
  }

  Widget _buildVoiceButton() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: VoiceButton(
        isProcessing: _isProcessing,
        onTap: _showVoiceSheet,
        color: Colors.white.withOpacity(0.9),
      ),
    );
  }

  void _showVoiceSheet() {
    if (controller.isPlaying.value) {
      controller.pause();
    }
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => VoiceRecordSheet(
        onStart: _startListening,
        onStop: _stopListening,
        isListening: _isListening,
        currentText: _currentText,
        title: '语音指令',
        subtitle: '说"翻译"翻译字幕，或说关键词筛选章节',
      ),
    );
  }

  Future<void> _startListening() async {
    HapticFeedback.mediumImpact();
    _currentText = '';

    bool ok;
    if (_useBaiduApi) {
      ok = await _recorder.startRecording();
    } else {
      ok = await _speech.startListening();
    }

    if (ok) {
      setState(() => _isListening = true);
    } else {
      Get.snackbar('语音识别失败', '请检查麦克风权限',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.shade400,
          colorText: Colors.white);
    }
  }

  Future<void> _stopListening() async {
    HapticFeedback.lightImpact();
    setState(() {
      _isListening = false;
      _isProcessing = true;
    });

    String? text;
    if (_useBaiduApi) {
      final audioData = await _recorder.stopRecording();
      if (audioData != null && audioData.length > 100) {
        text = await AudioApi.recognizePcm(audioData);
      }
    } else {
      text = await _speech.stopListening();
    }

    setState(() => _currentText = '');

    if (text != null && text.isNotEmpty) {
      Navigator.of(context).pop(); // 关闭底部面板
      await _processRecognitionResult(text);
    } else {
      setState(() => _isProcessing = false);
      Get.snackbar('未识别到内容', '请重试',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.orange.shade400,
          colorText: Colors.white);
    }
  }
}
