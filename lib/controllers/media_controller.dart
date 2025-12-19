import 'package:get/get.dart';
import '../models/rss_models.dart';
import '../services/media_service.dart';
import '../services/transcription_service.dart';
import '../services/chunker_service.dart';

class MediaController extends GetxController {
  final isProcessing = RxBool(false);
  final progress = RxDouble(0.0);
  final error = RxString('');
  final videoPath = RxString('');
  final audioPath = RxString('');
  final segments = RxList<TranscriptSegment>([]);
  final chunks = RxList<TranscriptChunk>([]);
  final currentStep = RxString('');

  @override
  void onInit() {
    super.onInit();
    _initializeServices();
  }

  Future<void> _initializeServices() async {
    try {
      await MediaService.initializeRecorder();
      await MediaService.initializePlayer();
    } catch (e) {
      error.value = 'Failed to initialize services: $e';
    }
  }

  Future<void> downloadVideo(String videoUrl) async {
    try {
      isProcessing.value = true;
      error.value = '';
      currentStep.value = 'Downloading video...';
      progress.value = 0.2;

      final path = await MediaService.downloadVideo(videoUrl);
      videoPath.value = path;
      progress.value = 0.4;
    } catch (e) {
      error.value = e.toString();
    } finally {
      isProcessing.value = false;
    }
  }

  Future<void> extractAudio(String videoPath) async {
    try {
      isProcessing.value = true;
      error.value = '';
      currentStep.value = 'Extracting audio...';
      progress.value = 0.4;

      final path = await MediaService.extractAudio(videoPath);
      audioPath.value = path;
      progress.value = 0.6;
    } catch (e) {
      error.value = e.toString();
    } finally {
      isProcessing.value = false;
    }
  }

  Future<void> downloadAudio(String videoUrl) async {
    try {
      isProcessing.value = true;
      error.value = '';
      currentStep.value = 'Downloading audio...';
      progress.value = 0.2;

      final path = await MediaService.downloadAudio(videoUrl);
      audioPath.value = path;
      progress.value = 0.4;
    } catch (e) {
      error.value = e.toString();
    } finally {
      isProcessing.value = false;
    }
  }

  Future<void> transcribeAudio(String audioPath) async {
    try {
      isProcessing.value = true;
      error.value = '';
      currentStep.value = 'Transcribing audio...';
      progress.value = 0.6;

      final transcriptSegments = await TranscriptionService.transcribeAudio(
        audioPath,
        provider: 'baidu',
      );
      segments.value = transcriptSegments;
      progress.value = 0.8;
    } catch (e) {
      error.value = e.toString();
    } finally {
      isProcessing.value = false;
    }
  }

  Future<void> createChunks({
    int chunkSeconds = 30,
    int overlapSeconds = 5,
  }) async {
    try {
      isProcessing.value = true;
      error.value = '';
      currentStep.value = 'Creating chunks...';
      progress.value = 0.8;

      if (segments.isEmpty) {
        throw Exception('No segments available for chunking');
      }

      final transcriptChunks = ChunkerService.chunkTranscript(
        segments,
        chunkSeconds: chunkSeconds,
        overlapSeconds: overlapSeconds,
        metadata: {
          'videoPath': videoPath.value,
          'audioPath': audioPath.value,
        },
      );

      chunks.value = transcriptChunks;
      progress.value = 1.0;
    } catch (e) {
      error.value = e.toString();
    } finally {
      isProcessing.value = false;
    }
  }

  Future<void> processPipeline(
    String videoUrl, {
    int chunkSeconds = 30,
    int overlapSeconds = 5,
  }) async {
    try {
      isProcessing.value = true;
      error.value = '';
      progress.value = 0.0;

      // 下载音频
      currentStep.value = 'Downloading audio...';
      await downloadAudio(videoUrl);

      // 转录音频
      currentStep.value = 'Transcribing audio...';
      await transcribeAudio(audioPath.value);

      // 创建切片
      currentStep.value = 'Creating chunks...';
      await createChunks(
        chunkSeconds: chunkSeconds,
        overlapSeconds: overlapSeconds,
      );

      progress.value = 1.0;
      currentStep.value = 'Complete!';
    } catch (e) {
      error.value = e.toString();
    } finally {
      isProcessing.value = false;
    }
  }

  Future<void> playAudio(String audioPath) async {
    try {
      await MediaService.playAudio(audioPath);
    } catch (e) {
      error.value = e.toString();
    }
  }

  Future<void> stopPlayback() async {
    try {
      await MediaService.stopPlayback();
    } catch (e) {
      error.value = e.toString();
    }
  }

  Future<void> cleanup() async {
    try {
      await MediaService.stopPlayback();
      await MediaService.cleanupMediaCache();
      videoPath.value = '';
      audioPath.value = '';
      segments.clear();
      chunks.clear();
    } catch (e) {
      error.value = e.toString();
    }
  }

  @override
  void onClose() {
    MediaService.closeRecorder();
    MediaService.closePlayer();
    super.onClose();
  }
}
