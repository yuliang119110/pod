import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:pod/app/services/speech_service.dart';
import 'package:pod/app/services/recorder_service.dart';
import 'package:pod/app/api/audio_api.dart';
import '../controllers/pod_controller.dart';
import 'pod_player_view.dart';

// 公开的枚举和类，供其他文件使用
enum PatternType { horizontalLines, grid, waves, diagonalStripes, dots, zigzag, crosshatch, circles }

class CardStyle {
  final Color color;
  final PatternType pattern;
  const CardStyle(this.color, this.pattern);
}

class PodView extends StatefulWidget {
  const PodView({super.key});

  static const List<CardStyle> cardStyles = [
    CardStyle(Color(0xFFE91E63), PatternType.horizontalLines),
    CardStyle(Color(0xFF00E5CC), PatternType.grid),
    CardStyle(Color(0xFF2196F3), PatternType.waves),
    CardStyle(Color(0xFFFFEB3B), PatternType.diagonalStripes),
    CardStyle(Color(0xFF9C27B0), PatternType.dots),
    CardStyle(Color(0xFFFF5722), PatternType.zigzag),
    CardStyle(Color(0xFF4CAF50), PatternType.crosshatch),
    CardStyle(Color(0xFFFF9800), PatternType.circles),
  ];

  @override
  State<PodView> createState() => _PodViewState();
}

class _PodViewState extends State<PodView> {
  final PodController controller = Get.find<PodController>();
  
  // 语音识别
  final SpeechService _speech = SpeechService();
  final RecorderService _recorder = RecorderService();
  bool _useBaiduApi = false;
  bool _isListening = false;
  bool _isProcessing = false;
  String _currentText = '';

  @override
  void initState() {
    super.initState();
    _initSpeech();
  }

  Future<void> _initSpeech() async {
    final ok = await _speech.init();
    if (!ok) {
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

  @override
  void dispose() {
    _speech.dispose();
    _recorder.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF00E5CC)),
            );
          }
          return Stack(
            children: [
              Column(
                children: [
                  if (controller.filterQuery.value.isNotEmpty)
                    _buildFilterBar(),
                  Expanded(child: _buildChapterList()),
                ],
              ),
              // 底部语音按钮
              Positioned(
                left: 0,
                right: 0,
                bottom: 16,
                child: Center(child: _buildVoiceButton()),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildFilterBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      color: const Color(0xFF1A1A1A),
      child: Row(
        children: [
          const Icon(Icons.filter_list, color: Color(0xFF00E5CC), size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '筛选: ${controller.filterQuery.value}',
              style: const TextStyle(color: Colors.white70, fontSize: 14),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            '${controller.displayChapters.length} 个结果',
            style: const TextStyle(color: Colors.white54, fontSize: 12),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: controller.clearFilter,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white12,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Icon(Icons.close, color: Colors.white70, size: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChapterList() {
    return Obx(() {
      final chapters = controller.displayChapters;
      return ListView.builder(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
        itemCount: chapters.length,
        itemBuilder: (context, index) {
          final chapterData = chapters[index];
          final chapter = chapterData.chapter;
          final style = PodView.cardStyles[index % PodView.cardStyles.length];
          final originalIndex = controller.allChapters.indexOf(chapterData);

          return GestureDetector(
            onTap: () => _navigateToPlayer(originalIndex, style, chapterData.dataId),
            child: ChapterCard(
              title: chapter.chapterTitle,
              description: chapter.chapterDescription,
              style: style,
            ),
          );
        },
      );
    });
  }

  Widget _buildVoiceButton() {
    return VoiceButton(
      isProcessing: _isProcessing,
      onTap: _showVoiceSheet,
    );
  }

  void _showVoiceSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => VoiceRecordSheet(
        onStart: _startListening,
        onStop: _stopListening,
        isListening: _isListening,
        currentText: _currentText,
        title: '点击开始语音搜索',
        subtitle: '说出关键词筛选章节',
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
      await _processRecognitionResult(text);
    } else {
      setState(() => _isProcessing = false);
      Get.snackbar('未识别到内容', '请重试',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.orange.shade400,
          colorText: Colors.white);
    }
  }

  Future<void> _processRecognitionResult(String text) async {
    Navigator.of(context).pop(); // 关闭底部面板
    
    Get.snackbar('识别成功', text,
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 2),
        backgroundColor: Colors.green.shade400,
        colorText: Colors.white);

    await controller.filterChaptersByQuery(text);
    setState(() => _isProcessing = false);

    if (controller.filteredChapters.isNotEmpty) {
      Get.snackbar('筛选完成', '找到 ${controller.filteredChapters.length} 个相关章节',
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 2),
          backgroundColor: Colors.green.shade400,
          colorText: Colors.white);
    }
  }

  void _navigateToPlayer(int index, CardStyle style, String dataId) {
    Get.to(
      () => PodPlayerView(chapterIndex: index, cardStyle: style, dataId: dataId),
      transition: Transition.rightToLeft,
    );
  }
}

// 语音录制底部面板 - 公共组件
class VoiceRecordSheet extends StatefulWidget {
  final Future<void> Function() onStart;
  final Future<void> Function() onStop;
  final bool isListening;
  final String currentText;
  final String title;
  final String subtitle;

  const VoiceRecordSheet({
    super.key,
    required this.onStart,
    required this.onStop,
    required this.isListening,
    required this.currentText,
    this.title = '点击开始语音搜索',
    this.subtitle = '说出关键词筛选章节',
  });

  @override
  State<VoiceRecordSheet> createState() => _VoiceRecordSheetState();
}

class _VoiceRecordSheetState extends State<VoiceRecordSheet> {
  bool _isRecording = false;
  String _text = '';

  @override
  void initState() {
    super.initState();
    _isRecording = widget.isListening;
    _text = widget.currentText;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Color(0xFF1A1A1A),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 24),
            decoration: BoxDecoration(
              color: Colors.grey.shade600,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Text(
            _isRecording ? '正在听...' : widget.title,
            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            _isRecording ? '说完后点击按钮停止' : widget.subtitle,
            style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 14),
          ),
          if (_text.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(_text, style: const TextStyle(color: Colors.white70, fontSize: 16)),
            ),
          ],
          const SizedBox(height: 32),
          GestureDetector(
            onTap: () async {
              if (_isRecording) {
                await widget.onStop();
              } else {
                await widget.onStart();
                setState(() => _isRecording = true);
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: _isRecording ? 72 : 64,
              height: _isRecording ? 72 : 64,
              decoration: BoxDecoration(
                color: _isRecording ? Colors.red.shade400 : const Color(0xFF00E5CC),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: (_isRecording ? Colors.red : const Color(0xFF00E5CC)).withOpacity(0.4),
                    blurRadius: _isRecording ? 20 : 12,
                  ),
                ],
              ),
              child: Icon(
                _isRecording ? Icons.stop : Icons.mic,
                size: _isRecording ? 32 : 28,
                color: _isRecording ? Colors.white : Colors.black,
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

/// 语音按钮组件 - 公共组件
class VoiceButton extends StatelessWidget {
  final bool isProcessing;
  final VoidCallback onTap;
  final Color? color;

  const VoiceButton({
    super.key,
    required this.isProcessing,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final btnColor = color ?? const Color(0xFF00E5CC);
    return GestureDetector(
      onTap: isProcessing ? null : onTap,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: isProcessing ? Colors.orange : btnColor,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: btnColor.withOpacity(0.4),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: isProcessing
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : Icon(Icons.mic, color: Colors.black, size: 28),
        ),
      ),
    );
  }
}


class ChapterCard extends StatelessWidget {
  final String title;
  final String description;
  final CardStyle style;

  const ChapterCard({
    super.key,
    required this.title,
    required this.description,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: PatternPainter(style.color, style.pattern),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.85),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        height: 1.3,
                      ),
                    ),
                    if (description.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        description,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PatternPainter extends CustomPainter {
  final Color color;
  final PatternType pattern;

  PatternPainter(this.color, this.pattern);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paint);

    final linePaint = Paint()
      ..color = darken(color, 0.15)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    switch (pattern) {
      case PatternType.horizontalLines:
        for (double y = 0; y < size.height; y += 6) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
        }
        break;
      case PatternType.grid:
        linePaint.strokeWidth = 1;
        const spacing = 20.0;
        for (double x = 0; x < size.width; x += spacing) {
          for (double y = 0; y < size.height; y += spacing) {
            canvas.drawLine(Offset(x - 5, y), Offset(x + 5, y), linePaint);
            canvas.drawLine(Offset(x, y - 5), Offset(x, y + 5), linePaint);
          }
        }
        break;
      case PatternType.waves:
        linePaint.strokeWidth = 3;
        for (double y = 0; y < size.height + 40; y += 12) {
          final path = Path();
          path.moveTo(0, y);
          for (double x = 0; x < size.width; x += 1) {
            path.lineTo(x, y + sin(x * 0.05 + y * 0.1) * 15);
          }
          canvas.drawPath(path, linePaint);
        }
        break;
      case PatternType.diagonalStripes:
        linePaint.strokeWidth = 8;
        for (double i = -size.height; i < size.width + size.height; i += 20) {
          canvas.drawLine(Offset(i, 0), Offset(i + size.height, size.height), linePaint);
        }
        break;
      case PatternType.dots:
        final dotPaint = Paint()..color = darken(color, 0.2);
        for (double x = 10; x < size.width; x += 25) {
          for (double y = 10; y < size.height; y += 25) {
            canvas.drawCircle(Offset(x, y), 4, dotPaint);
          }
        }
        break;
      case PatternType.zigzag:
        linePaint.strokeWidth = 3;
        for (double y = 0; y < size.height + 20; y += 20) {
          final path = Path();
          path.moveTo(0, y);
          for (double x = 0; x < size.width; x += 20) {
            path.lineTo(x + 10, y - 10);
            path.lineTo(x + 20, y);
          }
          canvas.drawPath(path, linePaint);
        }
        break;
      case PatternType.crosshatch:
        linePaint.strokeWidth = 1.5;
        for (double i = 0; i < size.width + size.height; i += 15) {
          canvas.drawLine(Offset(i, 0), Offset(0, i), linePaint);
          canvas.drawLine(Offset(size.width - i, 0), Offset(size.width, i), linePaint);
        }
        break;
      case PatternType.circles:
        linePaint.strokeWidth = 2;
        final center = Offset(size.width * 0.7, size.height * 0.5);
        for (double r = 20; r < size.width; r += 20) {
          canvas.drawCircle(center, r, linePaint);
        }
        break;
    }
  }

  static Color darken(Color c, double amount) {
    return Color.fromARGB(
      c.alpha,
      (c.red * (1 - amount)).round(),
      (c.green * (1 - amount)).round(),
      (c.blue * (1 - amount)).round(),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
