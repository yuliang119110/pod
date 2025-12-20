import 'package:flutter/material.dart';
import '../modules/pod/views/pod_view.dart' show CardStyle, PatternType;

class Note {
  final String id;
  final String text;
  final String chapterTitle;
  final Color cardColor;
  final PatternType pattern;
  final DateTime createdAt;
  final String dataId;

  Note({
    required this.id,
    required this.text,
    required this.chapterTitle,
    required this.cardColor,
    required this.pattern,
    required this.createdAt,
    this.dataId = '6qAB6aUMIeA',
  });

  CardStyle get cardStyle => CardStyle(cardColor, pattern);

  Map<String, dynamic> toJson() => {
    'id': id,
    'text': text,
    'chapterTitle': chapterTitle,
    'cardColor': cardColor.value,
    'pattern': pattern.index,
    'createdAt': createdAt.toIso8601String(),
    'dataId': dataId,
  };

  factory Note.fromJson(Map<String, dynamic> json) => Note(
    id: json['id'],
    text: json['text'],
    chapterTitle: json['chapterTitle'],
    cardColor: Color(json['cardColor']),
    pattern: PatternType.values[json['pattern']],
    createdAt: DateTime.parse(json['createdAt']),
    dataId: json['dataId'] ?? '6qAB6aUMIeA',
  );
}
