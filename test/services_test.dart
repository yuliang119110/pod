import 'package:flutter_test/flutter_test.dart';
import 'package:pod/models/rss_models.dart';
import 'package:pod/services/chunker_service.dart';

void main() {
  group('ChunkerService Tests', () {
    test('chunkTranscript creates chunks correctly', () {
      // 创建测试数据
      final segments = [
        TranscriptSegment(start: 0, end: 5, text: 'Hello world'),
        TranscriptSegment(start: 5, end: 10, text: 'This is a test'),
        TranscriptSegment(start: 10, end: 15, text: 'Flutter is awesome'),
        TranscriptSegment(start: 15, end: 20, text: 'GetX is great'),
        TranscriptSegment(start: 20, end: 25, text: 'Let us continue'),
        TranscriptSegment(start: 25, end: 30, text: 'More content here'),
      ];

      // 创建切片
      final chunks = ChunkerService.chunkTranscript(
        segments,
        chunkSeconds: 10,
        overlapSeconds: 2,
      );

      // 验证
      expect(chunks.isNotEmpty, true);
      expect(chunks.length, greaterThan(0));

      for (final chunk in chunks) {
        expect(chunk.id.isNotEmpty, true);
        expect(chunk.content.isNotEmpty, true);
        expect(chunk.endTime >= chunk.startTime, true);
      }
    });

    test('mergeChunks merges chunks correctly', () {
      final segments = [
        TranscriptSegment(start: 0, end: 5, text: 'Chunk 1'),
        TranscriptSegment(start: 5, end: 10, text: 'Chunk 2'),
        TranscriptSegment(start: 10, end: 15, text: 'Chunk 3'),
        TranscriptSegment(start: 15, end: 20, text: 'Chunk 4'),
      ];

      final chunks = ChunkerService.chunkTranscript(segments);
      final merged = ChunkerService.mergeChunks(chunks, mergeCount: 2);

      expect(merged.length, lessThanOrEqualTo(chunks.length));
    });

    test('splitChunk splits chunks correctly', () {
      final segment = TranscriptSegment(
        start: 0,
        end: 10,
        text: 'word ' * 50, // 250 words
      );

      final chunk = TranscriptChunk(
        id: 'test',
        startTime: 0,
        endTime: 10,
        content: segment.text,
        metadata: {},
      );

      final splits = ChunkerService.splitChunk(chunk, maxWords: 50);

      expect(splits.length, greaterThan(1));
      for (final split in splits) {
        expect(split.content.split(' ').length, lessThanOrEqualTo(50));
      }
    });
  });

  group('RssModels Tests', () {
    test('RssEntry creation', () {
      final entry = RssEntry(
        id: 'test-id',
        videoId: 'dQw4w9WgXcQ',
        title: 'Test Video',
        link: 'https://youtube.com/watch?v=dQw4w9WgXcQ',
        description: 'Test description',
        author: 'Test Author',
        published: DateTime.now(),
        thumbnail: 'https://example.com/thumb.jpg',
      );

      expect(entry.videoId, 'dQw4w9WgXcQ');
      expect(entry.title, 'Test Video');
      expect(entry.author, 'Test Author');
    });

    test('TranscriptSegment creation', () {
      final segment = TranscriptSegment(
        start: 0,
        end: 5,
        text: 'Hello world',
      );

      expect(segment.start, 0);
      expect(segment.end, 5);
      expect(segment.text, 'Hello world');
    });

    test('TranscriptChunk creation', () {
      final chunk = TranscriptChunk(
        id: 'chunk-1',
        startTime: 0,
        endTime: 30,
        content: 'This is a test chunk',
        metadata: {'videoId': 'test'},
      );

      expect(chunk.id, 'chunk-1');
      expect(chunk.startTime, 0);
      expect(chunk.endTime, 30);
      expect(chunk.metadata['videoId'], 'test');
    });
  });
}
