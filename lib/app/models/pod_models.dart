class ChapterSubtitle {
  final String text;
  final double start;
  final double duration;

  ChapterSubtitle({
    required this.text,
    required this.start,
    required this.duration,
  });

  factory ChapterSubtitle.fromJson(Map<String, dynamic> json) {
    return ChapterSubtitle(
      text: json['text'] as String,
      start: (json['start'] as num).toDouble(),
      duration: (json['duration'] as num).toDouble(),
    );
  }

  double get end => start + duration;
}

class ChapterWithSubtitles {
  final String chapterTitle;
  final String chapterDescription;
  final double start;
  final double end;
  final List<ChapterSubtitle> subtitles;

  ChapterWithSubtitles({
    required this.chapterTitle,
    required this.chapterDescription,
    required this.start,
    required this.end,
    required this.subtitles,
  });

  factory ChapterWithSubtitles.fromJson(Map<String, dynamic> json) {
    final subtitlesList = (json['subtitles'] as List?)
            ?.map((e) => ChapterSubtitle.fromJson(e as Map<String, dynamic>))
            .toList() ??
        [];

    return ChapterWithSubtitles(
      chapterTitle: (json['chapter_title'] as String?) ?? '',
      chapterDescription: (json['chapter_description'] as String?) ?? '',
      start: (json['start'] as num).toDouble(),
      end: (json['end'] as num).toDouble(),
      subtitles: subtitlesList,
    );
  }

  double get duration => end - start;
}

class ChaptersWithSubtitlesData {
  final List<ChapterWithSubtitles> chapters;

  ChaptersWithSubtitlesData({required this.chapters});

  factory ChaptersWithSubtitlesData.fromJson(Map<String, dynamic> json) {
    final list = json['chapters'] as List;
    return ChaptersWithSubtitlesData(
      chapters: list
          .map((e) => ChapterWithSubtitles.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class ClipInfo {
  final int index;
  final String title;
  final String description;
  final double start;
  final double end;
  final String file;

  ClipInfo({
    required this.index,
    required this.title,
    required this.description,
    required this.start,
    required this.end,
    required this.file,
  });

  factory ClipInfo.fromJson(Map<String, dynamic> json) {
    return ClipInfo(
      index: json['index'] as int,
      title: json['title'] as String,
      description: (json['description'] as String?) ?? '',
      start: (json['start'] as num).toDouble(),
      end: (json['end'] as num).toDouble(),
      file: json['file'] as String,
    );
  }
}
