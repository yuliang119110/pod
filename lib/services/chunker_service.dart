import 'package:uuid/uuid.dart';
import '../models/rss_models.dart';

class ChunkerService {
  static const uuid = Uuid();

  static List<TranscriptChunk> chunkTranscript(
    List<TranscriptSegment> segments, {
    int chunkSeconds = 30,
    int overlapSeconds = 5,
    Map<String, dynamic>? metadata,
  }) {
    if (segments.isEmpty) {
      return [];
    }

    final chunks = <TranscriptChunk>[];
    final overlapMs = overlapSeconds * 1000;
    final chunkMs = chunkSeconds * 1000;

    double currentChunkStart = 0;
    double currentChunkEnd = chunkSeconds.toDouble();
    StringBuffer currentContent = StringBuffer();
    List<TranscriptSegment> currentSegments = [];

    for (final segment in segments) {
      final segmentStartMs = segment.start * 1000;
      final segmentEndMs = segment.end * 1000;

      // 检查是否需要创建新的 chunk
      if (segmentStartMs >= currentChunkEnd && currentContent.isNotEmpty) {
        // 保存当前 chunk
        chunks.add(_createChunk(
          startTime: currentChunkStart,
          endTime: currentChunkEnd,
          content: currentContent.toString(),
          segments: currentSegments,
          metadata: metadata,
        ));

        // 计算下一个 chunk 的起始位置（考虑重叠）
        currentChunkStart = currentChunkEnd - (overlapSeconds.toDouble());
        currentChunkEnd = currentChunkStart + chunkSeconds;
        currentContent = StringBuffer();
        currentSegments = [];
      }

      // 添加当前 segment 到 chunk
      if (currentContent.isNotEmpty) {
        currentContent.write(' ');
      }
      currentContent.write(segment.text);
      currentSegments.add(segment);
    }

    // 保存最后一个 chunk
    if (currentContent.isNotEmpty) {
      chunks.add(_createChunk(
        startTime: currentChunkStart,
        endTime: segments.last.end,
        content: currentContent.toString(),
        segments: currentSegments,
        metadata: metadata,
      ));
    }

    return chunks;
  }

  static TranscriptChunk _createChunk({
    required double startTime,
    required double endTime,
    required String content,
    required List<TranscriptSegment> segments,
    Map<String, dynamic>? metadata,
  }) {
    return TranscriptChunk(
      id: uuid.v4(),
      startTime: startTime,
      endTime: endTime,
      content: content,
      metadata: {
        ...?metadata,
        'segmentCount': segments.length,
        'duration': endTime - startTime,
        'wordCount': content.split(' ').length,
        'createdAt': DateTime.now().toIso8601String(),
      },
    );
  }

  static List<TranscriptChunk> mergeChunks(
    List<TranscriptChunk> chunks, {
    int mergeCount = 2,
  }) {
    if (chunks.isEmpty || mergeCount <= 1) {
      return chunks;
    }

    final merged = <TranscriptChunk>[];

    for (int i = 0; i < chunks.length; i += mergeCount) {
      final endIndex = (i + mergeCount).clamp(0, chunks.length);
      final chunksToMerge = chunks.sublist(i, endIndex);

      if (chunksToMerge.isEmpty) continue;

      final mergedContent = chunksToMerge
          .map((c) => c.content)
          .join(' ');

      merged.add(TranscriptChunk(
        id: uuid.v4(),
        startTime: chunksToMerge.first.startTime,
        endTime: chunksToMerge.last.endTime,
        content: mergedContent,
        metadata: {
          'mergedChunks': chunksToMerge.length,
          'originalIds': chunksToMerge.map((c) => c.id).toList(),
          'duration': chunksToMerge.last.endTime - chunksToMerge.first.startTime,
          'wordCount': mergedContent.split(' ').length,
          'createdAt': DateTime.now().toIso8601String(),
        },
      ));
    }

    return merged;
  }

  static List<TranscriptChunk> splitChunk(
    TranscriptChunk chunk, {
    int maxWords = 100,
  }) {
    final words = chunk.content.split(' ');
    if (words.length <= maxWords) {
      return [chunk];
    }

    final splits = <TranscriptChunk>[];
    final totalDuration = chunk.endTime - chunk.startTime;
    final wordsPerSecond = words.length / totalDuration;

    for (int i = 0; i < words.length; i += maxWords) {
      final endIndex = (i + maxWords).clamp(0, words.length);
      final splitWords = words.sublist(i, endIndex);
      final splitContent = splitWords.join(' ');

      final startOffset = i / wordsPerSecond;
      final endOffset = endIndex / wordsPerSecond;

      splits.add(TranscriptChunk(
        id: uuid.v4(),
        startTime: chunk.startTime + startOffset,
        endTime: chunk.startTime + endOffset,
        content: splitContent,
        metadata: {
          'parentId': chunk.id,
          'splitIndex': splits.length,
          'wordCount': splitWords.length,
          'createdAt': DateTime.now().toIso8601String(),
        },
      ));
    }

    return splits;
  }
}
