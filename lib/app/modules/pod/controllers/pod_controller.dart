import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

import '../../../models/pod_models.dart';
import '../../../api/llm_api.dart';

// 扩展 ChapterWithSubtitles 添加 dataId
class ChapterData {
  final String dataId;
  final ChapterWithSubtitles chapter;
  final int originalIndex;
  
  ChapterData({
    required this.dataId,
    required this.chapter,
    required this.originalIndex,
  });
}

class PodController extends GetxController {
  // 所有数据源 ID
  static const List<String> dataSources = ['6qAB6aUMIeA', '8TpakBfsmcQ', 'aUnkugQhqyg'];
  
  final allChapters = <ChapterData>[].obs;
  final filteredChapters = <ChapterData>[].obs; // 筛选后的章节
  final clipsMap = <String, List<ClipInfo>>{}.obs;
  final isLoading = true.obs;
  final isFiltering = false.obs; // AI 筛选中
  final selectedChapterIndex = 0.obs;
  final errorMessage = ''.obs;
  final filterQuery = ''.obs; // 当前筛选条件
  
  // 当前播放的数据源
  String currentDataId = '';

  // Audio player
  late AudioPlayer audioPlayer;
  final isPlaying = false.obs;
  final currentPosition = Duration.zero.obs;
  final totalDuration = Duration.zero.obs;
  final isAudioReady = false.obs;

  // Current subtitle
  final currentSubtitle = ''.obs;
  final currentSubtitleIndex = (-1).obs;

  StreamSubscription? _positionSubscription;
  StreamSubscription? _playerStateSubscription;
  StreamSubscription? _durationSubscription;

  @override
  void onInit() {
    super.onInit();
    audioPlayer = AudioPlayer();
    _setupAudioListeners();
    loadAllData();
  }

  @override
  void onClose() {
    _positionSubscription?.cancel();
    _playerStateSubscription?.cancel();
    _durationSubscription?.cancel();
    audioPlayer.dispose();
    super.onClose();
  }

  void _setupAudioListeners() {
    _positionSubscription = audioPlayer.positionStream.listen((position) {
      currentPosition.value = position;
      _updateCurrentSubtitle(position);
    });

    _playerStateSubscription = audioPlayer.playerStateStream.listen((state) {
      isPlaying.value = state.playing;
      if (state.processingState == ProcessingState.completed) {
        _onChapterCompleted();
      }
    });

    _durationSubscription = audioPlayer.durationStream.listen((duration) {
      if (duration != null) {
        totalDuration.value = duration;
      }
    });
  }

  void _updateCurrentSubtitle(Duration position) {
    if (allChapters.isEmpty) return;

    final chapterIndex = selectedChapterIndex.value;
    if (chapterIndex < 0 || chapterIndex >= allChapters.length) return;

    final chapterData = allChapters[chapterIndex];
    final chapterSubtitles = chapterData.chapter.subtitles;

    if (chapterSubtitles.isEmpty) {
      currentSubtitle.value = '';
      return;
    }

    final positionInSeconds = position.inMilliseconds / 1000.0;
    final globalTime = chapterData.chapter.start + positionInSeconds;

    for (int i = 0; i < chapterSubtitles.length; i++) {
      final sub = chapterSubtitles[i];
      if (globalTime >= sub.start && globalTime < sub.end) {
        if (currentSubtitleIndex.value != i) {
          currentSubtitleIndex.value = i;
          currentSubtitle.value = sub.text;
        }
        return;
      }
    }

    if (currentSubtitleIndex.value != -1) {
      currentSubtitleIndex.value = -1;
      currentSubtitle.value = '';
    }
  }

  void _onChapterCompleted() {
    if (selectedChapterIndex.value < allChapters.length - 1) {
      selectChapter(selectedChapterIndex.value + 1);
      play();
    } else {
      isPlaying.value = false;
    }
  }

  Future<void> loadAllData() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';
      allChapters.clear();
      clipsMap.clear();

      for (final dataId in dataSources) {
        await _loadDataSource(dataId);
      }

      // 加载第一个章节的音频
      if (allChapters.isNotEmpty) {
        final firstChapter = allChapters.first;
        currentDataId = firstChapter.dataId;
        await _loadChapterAudio(0);
      }

      isLoading.value = false;
    } catch (e, stack) {
      print('Error loading data: $e');
      print('Stack: $stack');
      errorMessage.value = 'Error: $e';
      isLoading.value = false;
    }
  }

  Future<void> _loadDataSource(String dataId) async {
    try {
      print('[LOAD] Loading data source: $dataId');
      // Load chapters with subtitles
      final chaptersJson = await rootBundle.loadString(
        'lib/app/data/$dataId/chapters_with_subtitles.json',
      );
      final chaptersData = ChaptersWithSubtitlesData.fromJson(jsonDecode(chaptersJson));
      print('[LOAD] Parsed ${chaptersData.chapters.length} chapters for $dataId');
      
      // 添加章节数据，带上 dataId
      for (int i = 0; i < chaptersData.chapters.length; i++) {
        allChapters.add(ChapterData(
          dataId: dataId,
          chapter: chaptersData.chapters[i],
          originalIndex: i,
        ));
        print('[LOAD] Chapter $i: "${chaptersData.chapters[i].chapterTitle.substring(0, min(20, chaptersData.chapters[i].chapterTitle.length))}..." start=${chaptersData.chapters[i].start}');
      }

      // Load clips manifest
      try {
        final manifestJson = await rootBundle.loadString(
          'lib/app/data/$dataId/chapters_clips/manifest.json',
        );
        final manifestData = jsonDecode(manifestJson);
        final clipsList = (manifestData['clips'] as List)
            .map((e) => ClipInfo.fromJson(e as Map<String, dynamic>))
            .toList();
        clipsMap[dataId] = clipsList;
        print('[LOAD] Loaded ${clipsList.length} clips for $dataId');
        
        // 验证章节和 clips 的对应关系
        for (int i = 0; i < chaptersData.chapters.length; i++) {
          final clipIndex = i + 1;
          final clip = clipsList.firstWhereOrNull((c) => c.index == clipIndex);
          if (clip == null) {
            print('[WARN] No clip found for chapter $i (clipIndex=$clipIndex) in $dataId');
          } else if ((clip.start - chaptersData.chapters[i].start).abs() > 1.0) {
            print('[WARN] Time mismatch for chapter $i in $dataId: chapter.start=${chaptersData.chapters[i].start}, clip.start=${clip.start}');
          }
        }
      } catch (e) {
        print('[LOAD] No manifest for $dataId: $e');
        clipsMap[dataId] = [];
      }
      
      print('[LOAD] Total chapters now: ${allChapters.length}');
    } catch (e, stack) {
      print('[ERROR] Error loading data source $dataId: $e');
      print('Stack: $stack');
    }
  }

  Future<void> _loadChapterAudio(int index) async {
    if (index < 0 || index >= allChapters.length) {
      errorMessage.value = 'Invalid chapter index: $index';
      return;
    }

    try {
      isAudioReady.value = false;
      final chapterData = allChapters[index];
      final dataId = chapterData.dataId;
      final originalIndex = chapterData.originalIndex;
      
      print('[AUDIO] Loading chapter $index: dataId=$dataId, originalIndex=$originalIndex, title="${chapterData.chapter.chapterTitle.substring(0, min(30, chapterData.chapter.chapterTitle.length))}..."');
      
      final clips = clipsMap[dataId] ?? [];
      if (clips.isEmpty) {
        errorMessage.value = 'No clips available for $dataId';
        print('[AUDIO] ERROR: No clips available for $dataId');
        return;
      }
      
      // 通过 clip.index 匹配（manifest 中 index 从 1 开始）
      final clipIndex = originalIndex + 1;
      final clip = clips.firstWhereOrNull((c) => c.index == clipIndex);
      
      if (clip == null) {
        errorMessage.value = 'No audio clip found for chapter index $clipIndex in $dataId';
        print('[AUDIO] ERROR: No clip with index=$clipIndex found. Available: ${clips.map((c) => c.index).toList()}');
        return;
      }
      
      print('[AUDIO] Found clip: index=${clip.index}, title="${clip.title.substring(0, min(30, clip.title.length))}...", file=${clip.file}');
      
      final fileName = clip.file.split('\\').last.split('/').last;
      final assetPath = 'lib/app/data/$dataId/chapters_clips/$fileName';

      print('[AUDIO] Loading: $assetPath');
      currentDataId = dataId;

      if (kIsWeb) {
        await audioPlayer.setAsset(assetPath);
      } else {
        final tempDir = await getTemporaryDirectory();
        // 使用 dataId 作为前缀避免不同视频的同名文件冲突
        final tempFile = File('${tempDir.path}/${dataId}_$fileName');

        if (!await tempFile.exists()) {
          print('Copying asset to temp file...');
          final data = await rootBundle.load(assetPath);
          await tempFile.writeAsBytes(data.buffer.asUint8List());
          print('Asset copied to: ${tempFile.path}');
        }

        await audioPlayer.setFilePath(tempFile.path);
      }

      currentPosition.value = Duration.zero;
      currentSubtitle.value = '';
      currentSubtitleIndex.value = -1;
      isAudioReady.value = true;
      errorMessage.value = '';

      print('Audio loaded successfully');
    } catch (e, stack) {
      print('Error loading audio: $e');
      print('Stack: $stack');
      errorMessage.value = 'Audio error: $e';
      isAudioReady.value = false;
    }
  }

  Future<void> selectChapter(int index) async {
    if (index == selectedChapterIndex.value && isAudioReady.value) return;

    await audioPlayer.stop();
    selectedChapterIndex.value = index;
    await _loadChapterAudio(index);
    currentSubtitle.value = '';
    currentSubtitleIndex.value = -1;
  }

  // 获取当前章节数据
  ChapterData? get currentChapterData {
    if (selectedChapterIndex.value < 0 || selectedChapterIndex.value >= allChapters.length) {
      return null;
    }
    return allChapters[selectedChapterIndex.value];
  }

  Future<void> play() async {
    if (!isAudioReady.value) {
      print('Audio not ready, loading...');
      await _loadChapterAudio(selectedChapterIndex.value);
    }

    try {
      await audioPlayer.play();
      print('Playing...');
    } catch (e) {
      print('Play error: $e');
      errorMessage.value = 'Play error: $e';
    }
  }

  Future<void> pause() async {
    await audioPlayer.pause();
  }

  Future<void> togglePlayPause() async {
    if (isPlaying.value) {
      await pause();
    } else {
      await play();
    }
  }

  Future<void> seekTo(Duration position) async {
    await audioPlayer.seek(position);
  }

  Future<void> previousChapter() async {
    if (selectedChapterIndex.value > 0) {
      await selectChapter(selectedChapterIndex.value - 1);
    }
  }

  Future<void> nextChapter() async {
    if (selectedChapterIndex.value < allChapters.length - 1) {
      await selectChapter(selectedChapterIndex.value + 1);
    }
  }

  String formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  /// 获取当前显示的章节列表
  List<ChapterData> get displayChapters => 
      filterQuery.value.isEmpty ? allChapters : filteredChapters;

  /// 使用语音/文本筛选章节
  Future<void> filterChaptersByQuery(String query) async {
    if (query.trim().isEmpty) {
      clearFilter();
      return;
    }

    print('[FILTER] 开始筛选: $query');
    isFiltering.value = true;
    filterQuery.value = query;

    try {
      // 构建章节摘要数据
      final manifests = allChapters.map((c) => {
        'dataId': c.dataId,
        'index': c.originalIndex,
        'title': c.chapter.chapterTitle,
        'description': c.chapter.chapterDescription,
      }).toList();

      final result = await LlmApi.filterChapters(
        userQuery: query,
        allManifests: manifests,
      );

      if (result != null && result.isNotEmpty) {
        // 根据返回结果筛选章节
        filteredChapters.clear();
        for (final item in result) {
          final dataId = item['dataId'] as String?;
          final index = item['index'] as int?;
          if (dataId != null && index != null) {
            final match = allChapters.firstWhereOrNull(
              (c) => c.dataId == dataId && c.originalIndex == index,
            );
            if (match != null) {
              filteredChapters.add(match);
            }
          }
        }
        print('[FILTER] 筛选完成，结果: ${filteredChapters.length} 个章节');
      } else {
        print('[FILTER] 无匹配结果');
        filteredChapters.clear();
      }
    } catch (e) {
      print('[FILTER] 筛选失败: $e');
      errorMessage.value = '筛选失败: $e';
    } finally {
      isFiltering.value = false;
    }
  }

  /// 清除筛选
  void clearFilter() {
    filterQuery.value = '';
    filteredChapters.clear();
  }
}
