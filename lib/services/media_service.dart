import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import '../config/config.dart';
import 'package:flutter/foundation.dart';

class MediaService {
  static final FlutterSoundRecorder _recorder = FlutterSoundRecorder();
  static final FlutterSoundPlayer _player = FlutterSoundPlayer();

  static Future<String> getAppDocumentsDirectory() async {
    final dir = await getApplicationDocumentsDirectory();
    return dir.path;
  }

  static Future<String> getMediaCacheDirectory() async {
    final dir = await getTemporaryDirectory();
    final mediaDir = Directory('${dir.path}/media_cache');

    if (!await mediaDir.exists()) {
      await mediaDir.create(recursive: true);
    }

    return mediaDir.path;
  }

  static Future<String> downloadAudio(String videoUrl,
      {Function(double)? onProgress}) async {
    return _downloadAudioInternal(videoUrl, onProgress: onProgress);
  }

  static Future<String> downloadAudioOnly(String videoUrl,
      {Function(double)? onProgress}) async {
    return _downloadAudioInternal(videoUrl, onProgress: onProgress);
  }

  static Future<String> _downloadAudioInternal(String videoUrl,
      {Function(double)? onProgress}) async {
    final cacheDir = await getMediaCacheDirectory();
    final fileName =
        'audio_${DateTime.now().millisecondsSinceEpoch}.${AppConfig.audioFormat}';
    final filePath = '$cacheDir/$fileName';

    debugPrint(
        '[MediaService] download audio start: url=$videoUrl -> $filePath');

    // 优先使用 youtube_explode_dart（无需外部依赖，跨平台）
    try {
      debugPrint('[MediaService] using youtube_explode_dart to download audio');
      return await _downloadAudioViaExplode(videoUrl, filePath,
              onProgress: onProgress)
          .timeout(
        Duration(minutes: 20), // 增加到20分钟，适应大文件
        onTimeout: () {
          throw Exception('Download timeout after 20 minutes');
        },
      );
    } catch (e) {
      debugPrint('[MediaService] youtube_explode_dart failed: $e');

      // 如果是移动平台且 yt-dlp 不可用，直接抛出异常
      if (e.toString().contains('timeout') ||
          e.toString().contains('No audio stream')) {
        rethrow;
      }
    }

    // youtube_explode_dart 失败时尝试 yt-dlp 作为备选
    try {
      debugPrint('[MediaService] trying yt-dlp as fallback');
      final result = await Process.run(
        'yt-dlp',
        [
          '-f',
          'bestaudio',
          '-x',
          '--audio-format',
          AppConfig.audioFormat,
          '--audio-quality',
          '192',
          '-o',
          filePath,
          videoUrl,
        ],
      );

      if (result.exitCode == 0) {
        debugPrint('[MediaService] yt-dlp download success: $filePath');
        onProgress?.call(1.0);
        return filePath;
      }

      debugPrint(
          '[MediaService] yt-dlp failed code=${result.exitCode} stderr=${result.stderr}');
      throw Exception('yt-dlp failed: ${result.stderr}');
    } catch (e) {
      debugPrint('[MediaService] yt-dlp also failed: $e');
      throw Exception(
          'Failed to download audio with both youtube_explode_dart and yt-dlp: $e');
    }
  }

  /// 使用 youtube_explode_dart 下载音频，带进度回调
  static Future<String> _downloadAudioViaExplode(
      String videoUrl, String outputPath,
      {Function(double)? onProgress}) async {
    final yt = YoutubeExplode();
    File? file;

    try {
      // 提取视频 ID
      final videoId = VideoId(videoUrl);
      debugPrint('[MediaService] explode videoId: ${videoId.value}');

      // 获取流清单（音频流，不是字幕）
      debugPrint('[MediaService] explode getting manifest...');
      final manifest = await yt.videos.streams.getManifest(videoId);

      // 获取音频流列表并按比特率从低到高排序
      final audioStreams = manifest.audioOnly.toList();
      audioStreams.sort((a, b) => a.bitrate.compareTo(b.bitrate));

      // 打印所有可用的音频流，方便调试
      debugPrint('[MediaService] available audio streams:');
      for (int i = 0; i < audioStreams.length; i++) {
        final stream = audioStreams[i];
        debugPrint(
            '  [$i] bitrate=${stream.bitrate}, size=${stream.size}, codec=${stream.codec.mimeType}');
      }

      // 直接选择最低质量（最小体积，下载最快）
      if (audioStreams.isEmpty) {
        throw Exception('No audio stream available');
      }

      final audioStream = audioStreams.first; // 第一个就是最低质量
      debugPrint(
          '[MediaService] selected LOWEST quality: bitrate=${audioStream.bitrate}, size=${audioStream.size}');

      final totalSize = audioStream.size.totalBytes;
      debugPrint(
          '[MediaService] explode found audio stream: bitrate=${audioStream.bitrate}, size=${audioStream.size}');

      // ✅ 正确做法：直接使用 youtube_explode_dart 提供的流
      // 不要提取 URL 再用 Dio 下载，那样会丢失必要的签名和上下文信息
      debugPrint(
          '[MediaService] starting stream download... (total: $totalSize bytes)');

      // 获取音频流（带有所有必要的认证信息）
      final stream = yt.videos.streams.get(audioStream);

      file = File(outputPath);
      final sink = file.openWrite();

      var downloadedBytes = 0;
      var lastProgressUpdate = DateTime.now();
      var oldProgressPercent = -1; // 避免重复打印相同的百分比

      // 手动监听流以实现进度回调
      await for (final data in stream) {
        downloadedBytes += data.length;
        sink.add(data);

        // 每500ms更新一次进度
        final now = DateTime.now();
        if (now.difference(lastProgressUpdate).inMilliseconds > 500) {
          final progress = downloadedBytes / totalSize;
          final progressPercent = (progress * 100).toInt();

          // 只有百分比变化时才打印，避免刷屏
          if (progressPercent != oldProgressPercent) {
            debugPrint(
                '[Download] Progress: $progressPercent% ($downloadedBytes/$totalSize bytes)');
            oldProgressPercent = progressPercent;
          }

          // 调用进度回调
          if (onProgress != null) {
            onProgress(progress);
          }

          lastProgressUpdate = now;
        }
      }

      // 确保数据写入完成
      await sink.flush();
      await sink.close();

      debugPrint('[MediaService] stream download complete');

      // 验证文件
      if (await file.exists()) {
        final fileSize = await file.length();
        debugPrint(
            '[MediaService] file saved: $outputPath, size: $fileSize bytes');

        if (fileSize < 1000) {
          throw Exception('Downloaded file too small: $fileSize bytes');
        }
      } else {
        throw Exception('Downloaded file not found');
      }

      onProgress?.call(1.0);
      debugPrint('[MediaService] explode download success: $outputPath');
      return outputPath;
    } catch (e, stackTrace) {
      debugPrint('[MediaService] explode download error: $e');
      debugPrint('[MediaService] stack trace: $stackTrace');

      // 清理可能部分下载的文件
      try {
        if (file != null && await file.exists()) {
          await file.delete();
          debugPrint('[MediaService] cleaned up partial download file');
        }
      } catch (cleanupError) {
        debugPrint('[MediaService] cleanup error: $cleanupError');
      }

      rethrow;
    } finally {
      yt.close();
      debugPrint('[MediaService] explode closed');
    }
  }

  static Future<void> initializeRecorder() async {
    await _recorder.openRecorder();
  }

  static Future<void> initializePlayer() async {
    await _player.openPlayer();
  }

  static Future<void> closeRecorder() async {
    await _recorder.closeRecorder();
  }

  static Future<void> closePlayer() async {
    await _player.closePlayer();
  }

  static Future<void> playAudio(String audioPath) async {
    try {
      await _player.startPlayer(
        fromURI: audioPath,
        codec: Codec.pcm16WAV,
      );
    } catch (e) {
      throw Exception('Error playing audio: $e');
    }
  }

  static Future<void> stopPlayback() async {
    await _player.stopPlayer();
  }

  static Future<void> cleanupMediaCache() async {
    try {
      final cacheDir = Directory(await getMediaCacheDirectory());
      if (await cacheDir.exists()) {
        await cacheDir.delete(recursive: true);
      }
    } catch (e) {
      // 忽略清理错误
    }
  }
}
