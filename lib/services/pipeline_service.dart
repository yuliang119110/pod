import '../models/rss_models.dart';
import 'rss_loader.dart';
import 'youtube_loader.dart';
import 'media_service.dart';
import 'transcription_service.dart';
import 'chunker_service.dart';
import 'package:flutter/foundation.dart';

class PipelineService {
  static Future<Map<String, dynamic>> runPipelineForFeed(
    String feedUrl, {
    int chunkSeconds = 30,
    int overlapSeconds = 5,
    Function(String)? onProgress,
  }) async {
    try {
      onProgress?.call('Loading RSS feed...');
      debugPrint('[Pipeline] load feed $feedUrl');
      final feed = await RssLoader.parseFeed(feedUrl);

      final results = <String, dynamic>{
        'feed': feed,
        'videos': <Map<String, dynamic>>[],
      };

      for (int i = 0; i < feed.entries.length; i++) {
        final entry = feed.entries[i];
        onProgress?.call(
            'Processing ${i + 1}/${feed.entries.length}: ${entry.title}');
        debugPrint('[Pipeline] process entry ${entry.videoId} ${entry.title}');

        try {
          final videoResult = await _processVideo(
            entry,
            chunkSeconds: chunkSeconds,
            overlapSeconds: overlapSeconds,
            onProgress: onProgress,
          );
          results['videos'].add(videoResult);
        } catch (e) {
          onProgress?.call('Error processing ${entry.title}: $e');
        }
      }

      return results;
    } catch (e) {
      throw Exception('Pipeline error: $e');
    }
  }

  static Future<Map<String, dynamic>> _processVideo(
    RssEntry entry, {
    int chunkSeconds = 30,
    int overlapSeconds = 5,
    Function(String)? onProgress,
  }) async {
    try {
      final videoUrl = YoutubeLoader.getVideoUrl(entry.videoId);

      onProgress?.call('Downloading audio for: ${entry.title}');
      debugPrint('[Pipeline] download audio ${entry.videoId} ${entry.title}');
      final audioPath = await MediaService.downloadAudio(videoUrl);

      onProgress?.call('Transcribing audio...');
      debugPrint('[Pipeline] transcribe ${entry.videoId}');
      final segments = await TranscriptionService.transcribeAudio(audioPath);

      onProgress?.call('Creating chunks...');
      debugPrint('[Pipeline] chunk ${entry.videoId}');
      final chunks = ChunkerService.chunkTranscript(
        segments,
        chunkSeconds: chunkSeconds,
        overlapSeconds: overlapSeconds,
        metadata: {
          'videoId': entry.videoId,
          'title': entry.title,
          'author': entry.author,
          'link': entry.link,
        },
      );

      return {
        'entry': entry,
        'audioPath': audioPath,
        'segments': segments,
        'chunks': chunks,
        'status': 'completed',
      };
    } catch (e) {
      return {
        'entry': entry,
        'status': 'failed',
        'error': e.toString(),
      };
    }
  }

  static Future<Map<String, dynamic>> runPipelineForVideo(
    String videoUrl, {
    int chunkSeconds = 30,
    int overlapSeconds = 5,
    Function(String)? onProgress,
  }) async {
    try {
      onProgress?.call('Downloading audio...');
      final audioPath = await MediaService.downloadAudio(videoUrl);

      onProgress?.call('Transcribing audio...');
      final segments = await TranscriptionService.transcribeAudio(audioPath);

      onProgress?.call('Creating chunks...');
      final chunks = ChunkerService.chunkTranscript(
        segments,
        chunkSeconds: chunkSeconds,
        overlapSeconds: overlapSeconds,
        metadata: {
          'videoUrl': videoUrl,
        },
      );

      return {
        'videoUrl': videoUrl,
        'audioPath': audioPath,
        'segments': segments,
        'chunks': chunks,
        'status': 'completed',
      };
    } catch (e) {
      throw Exception('Pipeline error: $e');
    }
  }
}
