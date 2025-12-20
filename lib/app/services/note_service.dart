import 'dart:convert';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/note_model.dart';
import '../modules/pod/views/pod_view.dart';

class NoteService extends GetxService {
  final notes = <Note>[].obs;
  late Box<String> _notesBox;

  Future<NoteService> init() async {
    _notesBox = await Hive.openBox<String>('notes');
    _loadNotes();
    return this;
  }

  void _loadNotes() {
    final notesList = <Note>[];
    for (final key in _notesBox.keys) {
      try {
        final jsonStr = _notesBox.get(key);
        if (jsonStr != null) {
          notesList.add(Note.fromJson(jsonDecode(jsonStr)));
        }
      } catch (e) {
        print('Error loading note $key: $e');
      }
    }
    notesList.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    notes.value = notesList;
  }

  void _saveNotes() {
    _notesBox.clear();
    for (final note in notes) {
      _notesBox.put(note.id, jsonEncode(note.toJson()));
    }
  }

  void addNote({
    required String text,
    required String chapterTitle,
    required CardStyle cardStyle,
    String dataId = '6qAB6aUMIeA',
  }) {
    final note = Note(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      text: text,
      chapterTitle: chapterTitle,
      cardColor: cardStyle.color,
      pattern: cardStyle.pattern,
      createdAt: DateTime.now(),
      dataId: dataId,
    );
    notes.insert(0, note);
    _saveNotes();
  }

  void removeNote(String id) {
    notes.removeWhere((n) => n.id == id);
    _saveNotes();
  }
}
