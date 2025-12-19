/// YouTube 音频处理示例
/// 
/// 展示如何使用新的音频处理功能

import 'package:get/get.dart';
import '../controllers/audio_controller.dart';
import '../services/youtube_channel_parser.dart';
import '../services/youtube_video_service.dart';
import '../services/subtitle_service.dart';
import '../services/cache_service.dart';

/// 示例 1: 直接输入频道链接
Future<void> example1_ChannelLink() async {
  print('=== 示例 1: 直接输入频道链接 ===');

  try {
    // 支持的频道链接格式
    final channelUrls = [
      'https://www.youtube.com/c/TED',
      'https://www.youtube.com/channel/UCAuUUnT045iQcfqNcggglxQ',
      'https://www.youtube.com/@TED',
    ];

    for (final url in channelUrls) {
      print('处理: $url');

      // 提取频道 ID
      final channelId = YoutubeChannelParser.extractChannelId(url);
      print('频道 ID: $channelId');

      // 生成 RSS feed URL
      final rssUrl = YoutubeChannelParser.generateRssFeedUrl(channelId);
      print('RSS URL: $rssUrl');

      // 获取频道信息
      final channelInfo = await YoutubeChannelParser.getChannelInfo(channelId);
      print('频道名称: ${channelInfo['title']}');
      print('订阅数: ${channelInfo['subscriberCount']}');
      print('视频数: ${channelInfo['videoCount']}');
    }
  } catch (e) {
    print('错误: $e');
  }
}

/// 示例 2: 获取视频音频和元数据
Future<void> example2_VideoAudioAndMetadata() async {
  print('\n=== 示例 2: 获取视频音频和元数据 ===');

  try {
    const videoId = 'dQw4w9WgXcQ';

    // 获取完整信息（元数据 + 字幕）
    print('获取视频信息...');
    final fullInfo = await YoutubeVideoService.getVideoFullInfo(videoId);

    print('标题: ${fullInfo['title']}');
    print('频道: ${fullInfo['channelTitle']}');
    print('时长: ${fullInfo['duration']}');
    print('观看数: ${fullInfo['viewCount']}');
    print('字幕数: ${(fullInfo['subtitles'] as List).length}');

    // 下载音频
    print('下载音频...');
    final audioPath = await YoutubeVideoService.downloadVideoAudio(videoId);
    print('音频已保存: $audioPath');
  } catch (e) {
    print('错误: $e');
  }
}

/// 示例 3: 获取多语言字幕
Future<void> example3_MultiLanguageSubtitles() async {
  print('\n=== 示例 3: 获取多语言字幕 ===');

  try {
    const videoId = 'dQw4w9WgXcQ';

    // 获取可用语言
    print('获取可用字幕语言...');
    final languages = await YoutubeVideoService.getAvailableSubtitleLanguages(videoId);
    print('可用语言: $languages');

    // 获取多种格式的字幕
    print('获取字幕...');
    final formats = await YoutubeVideoService.getSubtitlesInMultipleFormats(
      videoId,
      language: 'en',
    );

    print('SRT 格式字幕长度: ${formats['srt']?.length}');
    print('VTT 格式字幕长度: ${formats['vtt']?.length}');
    print('JSON 格式字幕长度: ${formats['json']?.length}');

    // 打印前几行 SRT
    final srtLines = formats['srt']?.split('\n').take(10).join('\n');
    print('SRT 预览:\n$srtLines');
  } catch (e) {
    print('错误: $e');
  }
}

/// 示例 4: 使用 AudioController 处理视频
Future<void> example4_AudioController() async {
  print('\n=== 示例 4: 使用 AudioController ===');

  try {
    final audioController = Get.put(AudioController());

    // 监听进度
    ever(audioController.progress, (value) {
      print('进度: ${(value * 100).toStringAsFixed(0)}%');
    });

    // 监听当前步骤
    ever(audioController.currentStep, (value) {
      print('步骤: $value');
    });

    // 处理视频
    const videoId = 'dQw4w9WgXcQ';
    await audioController.processVideo(
      videoId,
      subtitleLanguage: 'en',
      downloadAudio: true,
      chunkSeconds: 30,
      overlapSeconds: 5,
    );

    print('处理完成!');
    print('元数据: ${audioController.metadata.value}');
    print('字幕数: ${audioController.subtitles.length}');
    print('切片数: ${audioController.chunks.length}');

    // 导出结果
    final srt = audioController.exportSubtitlesAsSrt();
    print('SRT 字幕长度: ${srt.length}');

    final chunks = audioController.exportChunks();
    print('导出的切片数: ${chunks.length}');
  } catch (e) {
    print('错误: $e');
  }
}

/// 示例 5: 字幕处理
Future<void> example5_SubtitleProcessing() async {
  print('\n=== 示例 5: 字幕处理 ===');

  try {
    const videoId = 'dQw4w9WgXcQ';

    // 获取字幕
    print('获取字幕...');
    final subtitles = await SubtitleService.getSubtitles(videoId);
    print('字幕数: ${subtitles.length}');

    // 合并相邻字幕
    print('合并字幕...');
    final merged = SubtitleService.mergeSubtitles(subtitles, maxGapMs: 500);
    print('合并后字幕数: ${merged.length}');

    // 按时间范围过滤
    print('按时间范围过滤...');
    final filtered = SubtitleService.filterByTimeRange(
      subtitles,
      startMs: 0,
      endMs: 60000, // 前 60 秒
    );
    print('过滤后字幕数: ${filtered.length}');

    // 转换格式
    print('转换为 SRT 格式...');
    final srt = SubtitleService.toSrtFormat(subtitles.take(5).toList());
    print('SRT 预览:\n$srt');

    print('转换为 VTT 格式...');
    final vtt = SubtitleService.toVttFormat(subtitles.take(5).toList());
    print('VTT 预览:\n$vtt');
  } catch (e) {
    print('错误: $e');
  }
}

/// 示例 6: 缓存管理
Future<void> example6_CacheManagement() async {
  print('\n=== 示例 6: 缓存管理 ===');

  try {
    // 获取缓存统计
    print('获取缓存统计...');
    final stats = CacheService.getCacheStats();
    print('缓存统计: $stats');

    // 清除过期缓存
    print('清除过期缓存...');
    await CacheService.clearExpiredCache();
    print('完成!');

    // 获取更新后的统计
    final updatedStats = CacheService.getCacheStats();
    print('更新后的缓存统计: $updatedStats');
  } catch (e) {
    print('错误: $e');
  }
}

/// 示例 7: 批量处理视频
Future<void> example7_BatchProcessing() async {
  print('\n=== 示例 7: 批量处理视频 ===');

  try {
    final audioController = Get.put(AudioController());

    // 视频 ID 列表
    final videoIds = [
      'dQw4w9WgXcQ',
      'jNQXAC9IVRw',
      '9bZkp7q19f0',
    ];

    // 批量处理
    await audioController.processVideos(
      videoIds,
      subtitleLanguage: 'en',
      downloadAudio: true,
    );

    print('批量处理完成!');
  } catch (e) {
    print('错误: $e');
  }
}

/// 示例 8: 完整工作流
Future<void> example8_CompleteWorkflow() async {
  print('\n=== 示例 8: 完整工作流 ===');

  try {
    // 1. 从频道链接获取视频
    print('1. 从频道链接获取视频...');
    const channelUrl = 'https://www.youtube.com/c/TED';
    final channelId = YoutubeChannelParser.extractChannelId(channelUrl);
    final videoIds = await YoutubeChannelParser.getChannelVideoIds(
      channelId,
      maxResults: 5,
    );
    print('获取了 ${videoIds.length} 个视频');

    // 2. 处理每个视频
    print('2. 处理视频...');
    final audioController = Get.put(AudioController());

    for (final videoId in videoIds) {
      print('处理视频: $videoId');

      final result = await YoutubeVideoService.processVideo(
        videoId,
        subtitleLanguage: 'en',
        downloadAudio: true,
      );

      if (result['status'] == 'completed') {
        print('✓ 成功');
        print('  音频: ${result['audioPath']}');
      } else {
        print('✗ 失败: ${result['error']}');
      }
    }

    print('3. 完成!');
  } catch (e) {
    print('错误: $e');
  }
}

/// 运行所有示例
Future<void> runAllAudioExamples() async {
  print('开始运行音频处理示例...\n');

  // 注意: 某些示例需要有效的 API keys 和网络连接
  // 根据需要注释掉某些示例

  await example1_ChannelLink();
  // await example2_VideoAudioAndMetadata();
  // await example3_MultiLanguageSubtitles();
  // await example4_AudioController();
  // await example5_SubtitleProcessing();
  // await example6_CacheManagement();
  // await example7_BatchProcessing();
  // await example8_CompleteWorkflow();

  print('\n示例运行完成!');
}
