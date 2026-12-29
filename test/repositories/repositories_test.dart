import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:class_notes_organizer/database/database_helper.dart';
import 'package:class_notes_organizer/models/note.dart';
import 'package:class_notes_organizer/models/subject.dart';
import 'package:class_notes_organizer/repositories/auth_repository.dart';
import 'package:class_notes_organizer/repositories/note_repository.dart';
import 'package:class_notes_organizer/repositories/subject_repository.dart';

late Directory _testDirectory;
late Database _database;

void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    _testDirectory = await Directory.systemTemp.createTemp(
      'class_notes_organizer_tests_',
    );
    await databaseFactoryFfi.setDatabasesPath(_testDirectory.path);
    _database = await DatabaseHelper.instance.getDatabase();
  });

  setUp(() async {
    await _database.delete('app_session');
    await _database.delete('local_users');
    await _database.delete('notes');
    await _database.delete('subjects');
  });

  tearDownAll(() async {
    await _database.close();
    await _testDirectory.delete(recursive: true);
  });

  group('AuthRepository', () {
    final repository = AuthRepository();

    test('registers a local user with a salted password hash', () async {
      final user = await repository.register(
        fullName: '  Taylor Student  ',
        email: ' Taylor@Example.com ',
        password: 'semester-notes',
      );

      expect(user.fullName, 'Taylor Student');
      expect(user.email, 'taylor@example.com');
      expect(user.id, greaterThan(0));
      expect(await repository.getCurrentUser(), isNotNull);

      final storedUser = (await _database.query('local_users')).single;
      expect(storedUser['passwordHash'], isNot('semester-notes'));
      expect(storedUser['passwordSalt'], isNotEmpty);
    });

    test(
      'rejects invalid credentials and honors remembered sessions',
      () async {
        await repository.register(
          fullName: 'Taylor Student',
          email: 'taylor@example.com',
          password: 'semester-notes',
        );
        await repository.logout();

        await expectLater(
          repository.login(
            email: 'taylor@example.com',
            password: 'incorrect-password',
            rememberMe: true,
          ),
          throwsA(isA<AuthException>()),
        );
        expect(await repository.getCurrentUser(), isNull);

        await repository.login(
          email: 'taylor@example.com',
          password: 'semester-notes',
          rememberMe: false,
        );
        expect(await repository.getCurrentUser(), isNull);

        await repository.login(
          email: 'TAYLOR@example.com',
          password: 'semester-notes',
          rememberMe: true,
        );
        expect(
          (await repository.getCurrentUser())?.email,
          'taylor@example.com',
        );
        await repository.logout();
        expect(await repository.getCurrentUser(), isNull);
      },
    );

    test(
      'keeps existing subjects and notes when creating a local account',
      () async {
        final subjectRepository = SubjectRepository();
        final noteRepository = NoteRepository();
        final subjectId = await subjectRepository.insertSubject(
          _subject(name: 'Biology'),
        );
        await noteRepository.insertNote(
          _note(subjectId: subjectId, title: 'Cell structure'),
        );

        await repository.register(
          fullName: 'Taylor Student',
          email: 'taylor@example.com',
          password: 'semester-notes',
        );

        expect(
          (await subjectRepository.getAllSubjects()).single.name,
          'Biology',
        );
        expect(
          (await noteRepository.getAllNotes()).single.title,
          'Cell structure',
        );
      },
    );
  });

  group('SubjectRepository', () {
    final repository = SubjectRepository();

    test('inserts, orders, finds, updates, and deletes subjects', () async {
      final olderSubject = _subject(
        name: 'History',
        createdAt: DateTime.utc(2025, 1, 1),
      );
      final newerSubject = _subject(
        name: 'Biology',
        createdAt: DateTime.utc(2025, 2, 1),
        description: 'Life sciences',
      );

      final olderId = await repository.insertSubject(olderSubject);
      final newerId = await repository.insertSubject(newerSubject);

      expect(olderId, greaterThan(0));
      expect(newerId, greaterThan(olderId));
      expect((await repository.getAllSubjects()).map((subject) => subject.id), [
        newerId,
        olderId,
      ]);

      final fetchedSubject = await repository.getSubjectById(newerId);
      expect(fetchedSubject?.name, 'Biology');
      expect(fetchedSubject?.description, 'Life sciences');

      final updatedSubject = Subject(
        id: newerId,
        name: 'Biology II',
        description: null,
        createdAt: newerSubject.createdAt,
        updatedAt: newerSubject.updatedAt,
      );
      expect(await repository.updateSubject(updatedSubject), 1);

      final updated = await repository.getSubjectById(newerId);
      expect(updated?.name, 'Biology II');
      expect(updated?.description, isNull);
      expect(updated!.updatedAt.isAfter(newerSubject.updatedAt), isTrue);

      expect(await repository.deleteSubject(newerId), 1);
      expect(await repository.getSubjectById(newerId), isNull);
    });
  });

  group('NoteRepository', () {
    final subjectRepository = SubjectRepository();
    final noteRepository = NoteRepository();

    test(
      'performs note CRUD, filters by subject, and persists pin status',
      () async {
        final firstSubjectId = await subjectRepository.insertSubject(
          _subject(name: 'Physics'),
        );
        final secondSubjectId = await subjectRepository.insertSubject(
          _subject(name: 'Chemistry'),
        );
        final olderNote = _note(
          subjectId: firstSubjectId,
          title: 'Motion',
          createdAt: DateTime.utc(2025, 1, 1),
        );
        final newerNote = _note(
          subjectId: firstSubjectId,
          title: 'Energy',
          content: 'Energy and work.',
          createdAt: DateTime.utc(2025, 2, 1),
        );
        final otherSubjectNote = _note(
          subjectId: secondSubjectId,
          title: 'Atoms',
        );

        final olderId = await noteRepository.insertNote(olderNote);
        final newerId = await noteRepository.insertNote(newerNote);
        final otherId = await noteRepository.insertNote(otherSubjectNote);

        expect((await noteRepository.getAllNotes()).map((note) => note.id), [
          newerId,
          olderId,
          otherId,
        ]);
        expect(
          (await noteRepository.getNotesBySubjectId(firstSubjectId))
              .map((note) => note.id),
          [newerId, olderId],
        );

        final fetched = await noteRepository.getNoteById(newerId);
        expect(fetched?.title, 'Energy');

        final pinnedNote = Note(
          id: newerId,
          subjectId: firstSubjectId,
          title: 'Energy',
          content: 'Energy and work.',
          isPinned: true,
          createdAt: newerNote.createdAt,
          updatedAt: newerNote.updatedAt,
        );
        expect(await noteRepository.updateNote(pinnedNote), 1);
        expect((await noteRepository.getNoteById(newerId))?.isPinned, isTrue);

        expect(await noteRepository.deleteNote(olderId), 1);
        expect(await noteRepository.getNoteById(olderId), isNull);
      },
    );

    test('deleting a subject cascades to its notes', () async {
      final subjectId = await subjectRepository.insertSubject(
        _subject(name: 'Geography'),
      );
      await noteRepository.insertNote(
        _note(subjectId: subjectId, title: 'Rivers'),
      );

      expect(await noteRepository.getNotesBySubjectId(subjectId), hasLength(1));
      expect(await subjectRepository.deleteSubject(subjectId), 1);
      expect(await noteRepository.getNotesBySubjectId(subjectId), isEmpty);
    });
  });
}

Subject _subject({
  required String name,
  String? description,
  DateTime? createdAt,
}) {
  final timestamp = createdAt ?? DateTime.utc(2025, 1, 1);
  return Subject(
    name: name,
    description: description,
    createdAt: timestamp,
    updatedAt: timestamp,
  );
}

Note _note({
  required int subjectId,
  required String title,
  String content = 'Lecture notes.',
  DateTime? createdAt,
}) {
  final timestamp = createdAt ?? DateTime.utc(2025, 1, 1);
  return Note(
    subjectId: subjectId,
    title: title,
    content: content,
    createdAt: timestamp,
    updatedAt: timestamp,
  );
}
