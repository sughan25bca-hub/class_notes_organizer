import 'package:flutter_test/flutter_test.dart';

import 'package:class_notes_organizer/models/note.dart';

void main() {
  group('Note', () {
    final createdAt = DateTime.utc(2026, 12, 24, 10, 30);
    final updatedAt = DateTime.utc(2026, 12, 25, 11, 45);

    test('converts fields, pin state, and timestamps to a map', () {
      final note = Note(
        id: 12,
        subjectId: 7,
        title: 'Algebra',
        content: 'Linear equations',
        isPinned: true,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );

      expect(note.toMap(), {
        'id': 12,
        'subjectId': 7,
        'title': 'Algebra',
        'content': 'Linear equations',
        'isPinned': 1,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      });
    });

    test('creates a note from a map and converts integer pin state', () {
      final note = Note.fromMap({
        'id': 12,
        'subjectId': 7,
        'title': 'Algebra',
        'content': 'Linear equations',
        'isPinned': 1,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      });

      expect(note.id, 12);
      expect(note.subjectId, 7);
      expect(note.title, 'Algebra');
      expect(note.content, 'Linear equations');
      expect(note.isPinned, isTrue);
      expect(note.createdAt, createdAt);
      expect(note.updatedAt, updatedAt);
    });

    test('defaults to unpinned and supports a null id', () {
      final note = Note(
        subjectId: 7,
        title: 'Physics',
        content: 'Motion',
        createdAt: createdAt,
        updatedAt: updatedAt,
      );

      expect(note.id, isNull);
      expect(note.isPinned, isFalse);
      expect(note.toMap()['id'], isNull);
      expect(note.toMap()['isPinned'], 0);
    });
  });
}
