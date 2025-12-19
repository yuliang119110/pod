/// 示例：如何使用 YouTube RSS Processor
/// 
/// 这个文件展示了应用的各种使用方式

import 'package:get/get.dart';
import '../controllers/feed_controller.dart';
import '../controllers/media_controller.dart';
import '../services/pipeline_service.dart';
import '../services/rss_loader.dart';
import '../services/youtube_loader.dart';
import '../services/media_service.dart';
import '../services/transcription_service.dart';
import '../services/chunker_service.dart';

/// 示例 1: 基础 RSS 加载
Future<void> example1_BasicRssLoading() async {
  print('=== 示例 1: 基础 RSS 加载 ===');
  
  try {
    final feedUrl = 'https://www.youtube.com/feeds/videos.xml?channel_id=UCAuUUnT045iQcfqNcggglxQ';
    final feed = await RssLoader.parseFeed(feedUrl);
    
    print('频道: ${feed.title}');
    print('描述: ${feed.description}');
    print('视频数: ${feed.entries.length}');
    
    for (final entry in feed.entries.take(3)) {
      print('  - ${entry.title} (${entry.videoId})');
    }
  } catch (e) {
    print('错误: $e');
  }
}

/// 示例 2: 获取 YouTube 视频元数据
Future<void> example2_YoutubeMetadata() async {
  print('\n=== 示例 2: YouTube 视频元数据 ===');
  
  try {
    const videoId = 'dQw4w9WgXcQ'; // 示例视频 ID
    
    final metadata = await YoutubeLoader.getVideoMetadata(videoId);
    
    print('标题: ${metadata['title']}');
    print('频道: ${metadata['channelTitle']}');
    print('时长: ${metadata['duration']}');
    print('观看数: ${metadata['viewCount']}');
    print('点赞数: ${metadata['likeCount']}');
    
    // 获取评论
    final comments = await YoutubeLoader.getVideoComments(videoId, maxResults: 5);
    print('评论数: ${comments.length}');
    for (final comment in comments) {
      print('  - ${comment['author']}: ${comment['text']}');
    }
  } catch (e) {
    print('错误: $e');
  }
}

/// 示例 3: 使用 GetX 控制器加载 RSS
Future<void> example3_GetxController() async {
  print('\n=== 示例 3: GetX 控制器 ===');
  
  try {
    final feedController = Get.put(FeedController());
    
    // 监听加载状态
    ever(feedController.isLoading, (value) {
      print('加载状态: $value');
    });
    
    // 监听错误
    ever(feedController.error, (value) {
      if (value.isNotEmpty) {
        print('错误: $value');
      }
    });
    
    // 加载 feed
    const feedUrl = 'https://www.youtube.com/feeds/videos.xml?channel_id=UCAuUUnT045iQcfqNcggglxQ';
    await feedController.loadFeed(feedUrl);
    
    // 访问结果
    if (feedController.feed.value != null) {
      print('成功加载: ${feedController.feed.value!.title}');
      print('视频数: ${feedController.feed.value!.entries.length}');
    }
  } catch (e) {
    print('错误: $e');
  }
}

/// 示例 4: 媒体处理 - 下载和提取音频
Future<void> example4_MediaProcessing() async {
  print('\n=== 示例 4: 媒体处理 ===');
  
  try {
    const videoUrl = 'https://www.youtube.com/watch?v=dQw4w9WgXcQ';
    
    // 下载音频
    print('下载音频...');
    final audioPath = await MediaService.downloadAudio(videoUrl);
    print('音频已保存: $audioPath');
    
    // 或者下载视频然后提取音频
    // final videoPath = await MediaService.downloadVideo(videoUrl);
    // final audioPath = await MediaService.extractAudio(videoPath);
    
  } catch (e) {
    print('错误: $e');
  }
}

/// 示例 5: 音频转录
Future<void> example5_Transcription() async {
  print('\n=== 示例 5: 音频转录 ===');
  
  try {
    // 假设已有音频文件
    const audioPath = '/path/to/audio.wav';
    
    print('转录音频...');
    final segments = await TranscriptionService.transcribeAudio(
      audioPath,
      provider: 'baidu',
    );
    
    print('转录完成，共 ${segments.length} 个段落:');
    for (final segment in segments.take(3)) {
      print('  [${segment.start.toStringAsFixed(1)}s - ${segment.end.toStringAsFixed(1)}s]');
      print('  ${segment.text}');
    }
  } catch (e) {
    print('错误: $e');
  }
}

/// 示例 6: 创建转录切片
Future<void> example6_Chunking() async {
  print('\n=== 示例 6: 创建切片 ===');
  
  try {
    // 假设已有转录段落
    final segments = [
      // TranscriptSegment(start: 0, end: 5, text: '...'),
      // ...
    ];
    
    if (segments.isEmpty) {
      print('没有转录段落');
      return;
    }
    
    // 创建 30 秒切片，5 秒重叠
    final chunks = ChunkerService.chunkTranscript(
      segments,
      chunkSeconds: 30,
      overlapSeconds: 5,
      metadata: {
        'videoId': 'dQw4w9WgXcQ',
        'title': 'Example Video',
      },
    );
    
    print('创建了 ${chunks.length} 个切片:');
    for (final chunk in chunks.take(3)) {
      print('  [${chunk.startTime.toStringAsFixed(1)}s - ${chunk.endTime.toStringAsFixed(1)}s]');
      print('  ${chunk.content.substring(0, 50)}...');
      print('  元数据: ${chunk.metadata}');
    }
    
    // 合并切片
    final merged = ChunkerService.mergeChunks(chunks, mergeCount: 2);
    print('合并后: ${merged.length} 个切片');
    
    // 分割切片
    if (chunks.isNotEmpty) {
      final splits = ChunkerService.splitChunk(chunks.first, maxWords: 50);
      print('第一个切片分割为: ${splits.length} 个部分');
    }
  } catch (e) {
    print('错误: $e');
  }
}

/// 示例 7: 完整 Pipeline - 处理单个视频
Future<void> example7_SingleVideoPipeline() async {
  print('\n=== 示例 7: 单个视频 Pipeline ===');
  
  try {
    const videoUrl = 'https://www.youtube.com/watch?v=dQw4w9WgXcQ';
    
    final result = await PipelineService.runPipelineForVideo(
      videoUrl,
      chunkSeconds: 30,
      overlapSeconds: 5,
      onProgress: (message) {
        print('进度: $message');
      },
    );
    
    print('处理完成!');
    print('状态: ${result['status']}');
    print('音频: ${result['audioPath']}');
    print('段落数: ${(result['segments'] as List).length}');
    print('切片数: ${(result['chunks'] as List).length}');
  } catch (e) {
    print('错误: $e');
  }
}

/// 示例 8: 完整 Pipeline - 处理整个 RSS Feed
Future<void> example8_FeedPipeline() async {
  print('\n=== 示例 8: RSS Feed Pipeline ===');
  
  try {
    const feedUrl = 'https://www.youtube.com/feeds/videos.xml?channel_id=UCAuUUnT045iQcfqNcggglxQ';
    
    final result = await PipelineService.runPipelineForFeed(
      feedUrl,
      chunkSeconds: 30,
      overlapSeconds: 5,
      onProgress: (message) {
        print('进度: $message');
      },
    );
    
    print('处理完成!');
    print('频道: ${result['feed'].title}');
    print('处理的视频数: ${result['videos'].length}');
    
    for (final video in result['videos']) {
      if (video['status'] == 'completed') {
        print('✓ ${video['entry'].title}');
        print('  切片数: ${video['chunks'].length}');
      } else {
        print('✗ ${video['entry'].title}');
        print('  错误: ${video['error']}');
      }
    }
  } catch (e) {
    print('错误: $e');
  }
}

/// 示例 9: 使用 MediaController 处理视频
Future<void> example9_MediaController() async {
  print('\n=== 示例 9: MediaController ===');
  
  try {
    final mediaController = Get.put(MediaController());
    
    // 监听进度
    ever(mediaController.progress, (value) {
      print('进度: ${(value * 100).toStringAsFixed(0)}%');
    });
    
    // 监听当前步骤
    ever(mediaController.currentStep, (value) {
      print('步骤: $value');
    });
    
    // 监听切片
    ever(mediaController.chunks, (value) {
      print('切片数: ${value.length}');
    });
    
    // 处理视频
    const videoUrl = 'https://www.youtube.com/watch?v=dQw4w9WgXcQ';
    await mediaController.processPipeline(videoUrl);
    
    print('处理完成!');
    print('最终切片数: ${mediaController.chunks.length}');
  } catch (e) {
    print('错误: $e');
  }
}

/// 示例 10: 高级 - 自定义处理流程
Future<void> example10_CustomPipeline() async {
  print('\n=== 示例 10: 自定义处理流程 ===');
  
  try {
    const feedUrl = 'https://www.youtube.com/feeds/videos.xml?channel_id=UCAuUUnT045iQcfqNcggglxQ';
    
    // 1. 加载 RSS
    print('1. 加载 RSS...');
    final feed = await RssLoader.parseFeed(feedUrl);
    
    // 2. 处理前 3 个视频
    for (int i = 0; i < (feed.entries.length > 3 ? 3 : feed.entries.length); i++) {
      final entry = feed.entries[i];
      print('\n处理: ${entry.title}');
      
      try {
        // 3. 获取视频元数据
        final metadata = await YoutubeLoader.getVideoMetadata(entry.videoId);
        print('  时长: ${metadata['duration']}');
        
        // 4. 下载音频
        final videoUrl = YoutubeLoader.getVideoUrl(entry.videoId);
        final audioPath = await MediaService.downloadAudio(videoUrl);
        print('  音频: $audioPath');
        
        // 5. 转录
        final segments = await TranscriptionService.transcribeAudio(audioPath);
        print('  段落: ${segments.length}');
        
        // 6. 创建切片
        final chunks = ChunkerService.chunkTranscript(
          segments,
          chunkSeconds: 60,
          overlapSeconds: 10,
          metadata: {
            'videoId': entry.videoId,
            'title': entry.title,
            'author': entry.author,
          },
        );
        print('  切片: ${chunks.length}');
        
        // 7. 保存结果（示例）
        print('  ✓ 完成');
      } catch (e) {
        print('  ✗ 错误: $e');
      }
    }
  } catch (e) {
    print('错误: $e');
  }
}

/// 运行所有示例
Future<void> runAllExamples() async {
  print('开始运行示例...\n');
  
  // 注意: 某些示例需要有效的 API keys 和网络连接
  // 根据需要注释掉某些示例
  
  await example1_BasicRssLoading();
  // await example2_YoutubeMetadata();
  // await example3_GetxController();
  // await example4_MediaProcessing();
  // await example5_Transcription();
  // await example6_Chunking();
  // await example7_SingleVideoPipeline();
  // await example8_FeedPipeline();
  // await example9_MediaController();
  // await example10_CustomPipeline();
  
  print('\n示例运行完成!');
}
