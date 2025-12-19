class RssFeed {
  final String channel;
  final String title;
  final String description;
  final String link;
  final List<RssEntry> entries;

  RssFeed({
    required this.channel,
    required this.title,
    required this.description,
    required this.link,
    required this.entries,
  });
}

class RssEntry {
  final String id;
  final String videoId;
  final String title;
  final String link;
  final String description;
  final String author;
  final DateTime published;
  final String? thumbnail;

  RssEntry({
    required this.id,
    required this.videoId,
    required this.title,
    required this.link,
    required this.description,
    required this.author,
    required this.published,
    this.thumbnail,
  });
}

class TranscriptSegment {
  final double start;
  final double end;
  final String text;

  TranscriptSegment({
    required this.start,
    required this.end,
    required this.text,
  });
}

class TranscriptChunk {
  final String id;
  final double startTime;
  final double endTime;
  final String content;
  final Map<String, dynamic> metadata;

  TranscriptChunk({
    required this.id,
    required this.startTime,
    required this.endTime,
    required this.content,
    required this.metadata,
  });
}
