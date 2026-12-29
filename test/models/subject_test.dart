import 'package:flutter_test/flutter_test.dart';

import 'package:class_notes_organizer/models/subject.dart';

void main() {
  group('Subject', () {
    final createdAt = DateTime.utc(2026, 12, 24, 10, 30);
    final updatedAt = DateTime.utc(2026, 12, 25, 11, 45);

    test('converts fields and timestamps to a map', () {
      final subject = Subject(
        id: 7,
        name: 'Mathematics',
        description: 'Algebra and geometry',
        createdAt: createdAt,
        updatedAt: updatedAt,
      );

      expect(subject.toMap(), {
        'id': 7,
        'name': 'Mathematics',
        'description': 'Algebra and geometry',
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      });
    });

    test('creates a subject from a map and parses ISO 8601 timestamps', () {
      final subject = Subject.fromMap({
        'id': 7,
        'name': 'Mathematics',
        'description': 'Algebra and geometry',
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      });

      expect(subject.id, 7);
      expect(subject.name, 'Mathematics');
      expect(subject.description, 'Algebra and geometry');
      expect(subject.createdAt, createdAt);
      expect(subject.updatedAt, updatedAt);
    });

    test('supports null id and description', () {
      final subject = Subject.fromMap({
        'id': null,
        'name': 'Physics',
        'description': null,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      });

      expect(subject.id, isNull);
      expect(subject.description, isNull);
      expect(subject.toMap()['id'], isNull);
      expect(subject.toMap()['description'], isNull);
    });
  });
}
