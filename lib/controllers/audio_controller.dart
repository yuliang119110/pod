import 'package:get/get.dart';
import 'package:flutter/foundation.dart';
import '../models/rss_models.dart';
import '../services/youtube_video_service.dart';
import '../services/transcription_service.dart';
import '../services/chunker_service.dart';
import '../services/cache_service.dart';

class AudioController extends GetxController {
  final isProcessing = RxBool(false);
  final progress = RxDouble(0.0);
  final error = RxString('');
  final currentStep = RxString('');

  final audioPath = RxString('');
  final segments = RxList<TranscriptSegment>([]);
  final chunks = RxList<TranscriptChunk>([]);
  final metadata = Rx<Map<String, dynamic>?>(null);
  final subtitles = RxList<Map<String, dynamic>>([]);
  final subtitleFormats = Rx<Map<String, String>?>(null);

  @override
  void onInit() {
    super.onInit();
    _initializeCache();
  }

  Future<void> _initializeCache() async {
    try {
      await CacheService.initialize();
    } catch (e) {
      error.value = 'Failed to initialize cache: $e';
    }
  }

  /// 处理单个视频（获取音频 + 元数据 + 字幕）
  Future<void> processVideo(
    String videoId, {
    String subtitleLanguage = 'en',
    bool downloadAudio = true,
    int chunkSeconds = 30,
    int overlapSeconds = 5,
    dynamic rssEntry, // 可选：从 RSS 条目复用元数据
  }) async {
    try {
      isProcessing.value = true;
      error.value = '';
      progress.value = 0.0;

      // 步骤 1: 获取视频完整信息
      currentStep.value = 'Fetching video information...';
      progress.value = 0.1;

      // 优先使用 RSS 条目的元数据，避免重复请求
      Map<String, dynamic> fullInfo;
      if (rssEntry != null) {
        fullInfo = YoutubeVideoService.createMetadataFromRssEntry(rssEntry);
        // 尝试获取字幕，但失败时不影响流程
        try {
          final subs = await YoutubeVideoService.getSubtitlesInMultipleFormats(
            videoId,
            language: subtitleLanguage,
          );
          fullInfo['subtitles'] = subs;
        } catch (e) {
          // 字幕获取失败时忽略
        }
      } else {
        fullInfo = await YoutubeVideoService.getVideoFullInfo(
          videoId,
          subtitleLanguage: subtitleLanguage,
        );
      }
      metadata.value = fullInfo;

      // 步骤 2: 获取字幕
      currentStep.value = 'Processing subtitles...';
      progress.value = 0.3;

      final subs = fullInfo['subtitles'] as List<Map<String, dynamic>>? ?? [];
      subtitles.value = subs;

      // 步骤 3: 获取多种格式的字幕（容错处理）
      currentStep.value = 'Converting subtitle formats...';
      progress.value = 0.4;

      try {
        final formats = await YoutubeVideoService.getSubtitlesInMultipleFormats(
          videoId,
          language: subtitleLanguage,
        );
        subtitleFormats.value = formats;
      } catch (e) {
        // 字幕格式转换失败时继续处理，不阻断音频下载
        debugPrint(
            '[AudioController] subtitle format conversion failed: $e, continuing...');
      }

      // 步骤 4: 下载音频（带进度更新）
      if (downloadAudio) {
        currentStep.value = 'Downloading audio...';
        progress.value = 0.5;

        final path = await YoutubeVideoService.downloadVideoAudio(
          videoId,
          onProgress: (downloadProgress) {
            // 下载占用 0.5 到 0.7 的进度范围
            progress.value = 0.5 + (downloadProgress * 0.2);
            currentStep.value =
                'Downloading audio... ${(downloadProgress * 100).toStringAsFixed(0)}%';
          },
        );
        audioPath.value = path;
        progress.value = 0.7;
        currentStep.value = 'Audio download complete';
      }

      // 步骤 5: 转录音频（可选，需要配置百度 API）
      if (audioPath.value.isNotEmpty) {
        currentStep.value = 'Transcribing audio...';
        progress.value = 0.7;

        try {
          final transcriptSegments = await TranscriptionService.transcribeAudio(
            audioPath.value,
            provider: 'baidu',
          );
          segments.value = transcriptSegments;

          // 步骤 6: 创建切片
          currentStep.value = 'Creating chunks...';
          progress.value = 0.85;

          final transcriptChunks = ChunkerService.chunkTranscript(
            segments,
            chunkSeconds: chunkSeconds,
            overlapSeconds: overlapSeconds,
            metadata: {
              'videoId': videoId,
              'title': metadata.value?['title'],
              'channelTitle': metadata.value?['channelTitle'],
            },
          );
          chunks.value = transcriptChunks;
        } catch (e) {
          // 转录失败时继续，不阻断流程
          debugPrint('[AudioController] transcription failed: $e, skipping...');
          currentStep.value = 'Transcription skipped (API not configured)';
        }
      }

      progress.value = 1.0;
      currentStep.value = 'Complete!';
    } catch (e) {
      error.value = e.toString();
    } finally {
      isProcessing.value = false;
    }
  }

  /// 批量处理视频
  Future<void> processVideos(
    List<String> videoIds, {
    String subtitleLanguage = 'en',
    bool downloadAudio = true,
    int chunkSeconds = 30,
    int overlapSeconds = 5,
  }) async {
    try {
      isProcessing.value = true;
      error.value = '';

      for (int i = 0; i < videoIds.length; i++) {
        currentStep.value = 'Processing video ${i + 1}/${videoIds.length}...';
        progress.value = (i / videoIds.length);

        await processVideo(
          videoIds[i],
          subtitleLanguage: subtitleLanguage,
          downloadAudio: downloadAudio,
          chunkSeconds: chunkSeconds,
          overlapSeconds: overlapSeconds,
        );
      }

      progress.value = 1.0;
      currentStep.value = 'All videos processed!';
    } catch (e) {
      error.value = e.toString();
    } finally {
      isProcessing.value = false;
    }
  }

  /// 获取可用的字幕语言
  Future<List<String>> getAvailableSubtitleLanguages(String videoId) async {
    try {
      return await YoutubeVideoService.getAvailableSubtitleLanguages(videoId);
    } catch (e) {
      error.value = e.toString();
      return ['en'];
    }
  }

  /// 导出字幕为 SRT 格式
  String exportSubtitlesAsSrt() {
    if (subtitleFormats.value == null) {
      return '';
    }
    return subtitleFormats.value!['srt'] ?? '';
  }

  /// 导出字幕为 VTT 格式
  String exportSubtitlesAsVtt() {
    if (subtitleFormats.value == null) {
      return '';
    }
    return subtitleFormats.value!['vtt'] ?? '';
  }

  /// 导出字幕为 JSON 格式
  String exportSubtitlesAsJson() {
    if (subtitleFormats.value == null) {
      return '';
    }
    return subtitleFormats.value!['json'] ?? '';
  }

  /// 导出元数据
  Map<String, dynamic> exportMetadata() {
    return metadata.value ?? {};
  }

  /// 导出切片
  List<Map<String, dynamic>> exportChunks() {
    return chunks.map((chunk) {
      return {
        'id': chunk.id,
        'startTime': chunk.startTime,
        'endTime': chunk.endTime,
        'content': chunk.content,
        'metadata': chunk.metadata,
      };
    }).toList();
  }

  /// 清理资源
  Future<void> cleanup() async {
    try {
      audioPath.value = '';
      segments.clear();
      chunks.clear();
      metadata.value = null;
      subtitles.clear();
      subtitleFormats.value = null;
      error.value = '';
    } catch (e) {
      error.value = e.toString();
    }
  }

  /// 清理缓存
  Future<void> clearCache() async {
    try {
      await CacheService.clearAllCache();
      Get.snackbar('Success', 'Cache cleared');
    } catch (e) {
      error.value = e.toString();
    }
  }

  /// 获取缓存统计
  Map<String, int> getCacheStats() {
    return CacheService.getCacheStats();
  }
}
