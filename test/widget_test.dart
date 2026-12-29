import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:class_notes_organizer/models/note.dart';
import 'package:class_notes_organizer/models/subject.dart';
import 'package:class_notes_organizer/repositories/note_repository.dart';
import 'package:class_notes_organizer/repositories/subject_repository.dart';
import 'package:class_notes_organizer/screens/auth_screen.dart';
import 'package:class_notes_organizer/screens/home_screen.dart';
import 'package:class_notes_organizer/screens/subject_details_screen.dart';
import 'package:class_notes_organizer/theme/app_theme.dart';

void main() {
  testWidgets('login form provides required-field validation', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_buildAuthScreen());
    await tester.tap(find.widgetWithText(FilledButton, 'Log In'));
    await tester.pumpAndSettle();

    expect(find.text('Email address is required.'), findsOneWidget);
    expect(find.text('Password is required.'), findsOneWidget);
  });

  testWidgets('registration checks that password entries match', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_buildAuthScreen());
    final createAccount = find.text('Create account');
    await tester.ensureVisible(createAccount);
    await tester.tap(createAccount);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('auth-full-name-field')),
      'Taylor Student',
    );
    await tester.enterText(
      find.byKey(const ValueKey('auth-email-field')),
      'taylor@example.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('auth-password-field')),
      'semester-notes',
    );
    await tester.enterText(
      find.byKey(const ValueKey('auth-confirm-password-field')),
      'different-password',
    );
    final submit = find.widgetWithText(FilledButton, 'Create Account');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(find.text('Passwords do not match.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('authentication layout fits phone, tablet, and desktop sizes', (
    WidgetTester tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final size in [
      const Size(320, 900),
      const Size(768, 1024),
      const Size(1440, 900),
    ]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(_buildAuthScreen());
      await tester.pumpAndSettle();

      expect(find.text('Welcome Back'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('shows the home screen content and initial summary values', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_buildHomeScreen(_FakeSubjectRepository()));
    await tester.pumpAndSettle();

    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good Morning'
        : hour < 17
        ? 'Good Afternoon'
        : 'Good Evening';
    expect(find.text(greeting), findsOneWidget);
    expect(find.text('Your Learning Space'), findsOneWidget);
    expect(find.text('Search subjects and notes'), findsOneWidget);
    expect(find.text('My Subjects'), findsNWidgets(2));
    expect(find.text('Total Notes'), findsOneWidget);
    expect(find.text('No Subjects Yet'), findsOneWidget);
    expect(find.text('Create Subject'), findsOneWidget);
    expect(find.text('0'), findsNWidgets(2));
    expect(find.byType(BottomNavigationBar), findsNothing);
  });

  testWidgets('shows subject note counts and opens a recent note', (
    WidgetTester tester,
  ) async {
    final subjects = _FakeSubjectRepository()
      ..subjects.add(_subject(id: 30, name: 'Biology'));
    final notes = _FakeNoteRepository()
      ..notes.add(
        _note(
          id: 31,
          subjectId: 30,
          title: 'Cell structure',
          content: 'A quick review of cell components.',
        ),
      );

    await tester.pumpWidget(_buildHomeScreen(subjects, noteRepository: notes));
    await tester.pumpAndSettle();

    expect(find.text('1 note'), findsOneWidget);
    expect(find.text('Recent Notes'), findsOneWidget);
    expect(find.text('Cell structure'), findsOneWidget);

    await tester.ensureVisible(find.text('Cell structure'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cell structure'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Note'), findsOneWidget);
  });

  testWidgets('View all expands and collapses the loaded recent notes', (
    WidgetTester tester,
  ) async {
    final subjects = _FakeSubjectRepository()
      ..subjects.add(_subject(id: 40, name: 'Chemistry'));
    final notes = _FakeNoteRepository()
      ..notes.addAll([
        _note(
          id: 41,
          subjectId: 40,
          title: 'Topic one',
          content: 'First review.',
        ),
        _note(
          id: 42,
          subjectId: 40,
          title: 'Topic two',
          content: 'Second review.',
        ),
        _note(
          id: 43,
          subjectId: 40,
          title: 'Topic three',
          content: 'Third review.',
        ),
        _note(
          id: 44,
          subjectId: 40,
          title: 'Topic four',
          content: 'Fourth review.',
        ),
      ]);

    await tester.pumpWidget(_buildHomeScreen(subjects, noteRepository: notes));
    await tester.pumpAndSettle();

    expect(find.text('Topic one'), findsOneWidget);
    expect(find.text('Topic four'), findsNothing);
    await tester.ensureVisible(find.text('View all'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View all'));
    await tester.pumpAndSettle();

    expect(find.text('Topic four'), findsOneWidget);
    await tester.ensureVisible(find.text('Show less'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show less'));
    await tester.pumpAndSettle();
    expect(find.text('Topic four'), findsNothing);
  });

  testWidgets('fits a narrow mobile viewport without layout errors', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_buildHomeScreen(_FakeSubjectRepository()));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Create Subject'), findsOneWidget);
  });

  testWidgets('renders without overflow at tablet and desktop widths', (
    WidgetTester tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final size in [const Size(768, 1024), const Size(1440, 900)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(_buildHomeScreen(_FakeSubjectRepository()));
      await tester.pumpAndSettle();

      expect(find.text('Your Learning Space'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('creates a subject and refreshes the subject count and list', (
    WidgetTester tester,
  ) async {
    final repository = _FakeSubjectRepository();
    await tester.pumpWidget(_buildHomeScreen(repository));
    await tester.pumpAndSettle();

    final createButton = find.widgetWithText(FilledButton, 'Create Subject');
    await tester.ensureVisible(createButton);
    await tester.pumpAndSettle();
    await tester.tap(createButton);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Save Subject'));
    await tester.pumpAndSettle();
    expect(find.text('Subject name is required.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('subject-name-field')),
      'Biology',
    );
    await tester.enterText(
      find.byKey(const ValueKey('subject-description-field')),
      'Life sciences',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save Subject'));
    await tester.pumpAndSettle();

    expect(repository.subjects, hasLength(1));
    expect(find.text('Biology'), findsOneWidget);
    expect(find.text('Life sciences'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('Biology created.'), findsOneWidget);
  });

  testWidgets('opens the create subject dialog from the FAB', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_buildHomeScreen(_FakeSubjectRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add Subject'));
    await tester.pumpAndSettle();

    expect(find.text('Save Subject'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
  });

  testWidgets('edits a subject with its existing values prefilled', (
    WidgetTester tester,
  ) async {
    final repository = _FakeSubjectRepository()
      ..subjects.add(_subject(id: 7, name: 'Physics', description: 'Motion'));
    await tester.pumpWidget(_buildHomeScreen(repository));
    await tester.pumpAndSettle();

    final actions = find.byTooltip('Actions for Physics');
    await tester.ensureVisible(actions);
    await tester.pumpAndSettle();
    await tester.tap(actions);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    expect(find.text('Edit Subject'), findsOneWidget);
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const ValueKey('subject-name-field')),
          )
          .controller!
          .text,
      'Physics',
    );
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const ValueKey('subject-description-field')),
          )
          .controller!
          .text,
      'Motion',
    );

    await tester.enterText(
      find.byKey(const ValueKey('subject-name-field')),
      'Chemistry',
    );
    await tester.enterText(
      find.byKey(const ValueKey('subject-description-field')),
      'Reactions',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save Changes'));
    await tester.pumpAndSettle();

    expect(repository.subjects.single.name, 'Chemistry');
    expect(repository.subjects.single.description, 'Reactions');
    expect(find.text('Chemistry'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('Chemistry updated.'), findsOneWidget);
  });

  testWidgets('confirms subject deletion and refreshes the list and count', (
    WidgetTester tester,
  ) async {
    final repository = _FakeSubjectRepository()
      ..subjects.add(_subject(id: 9, name: 'Chemistry'));
    await tester.pumpWidget(_buildHomeScreen(repository));
    await tester.pumpAndSettle();

    final actions = find.byTooltip('Actions for Chemistry');
    await tester.ensureVisible(actions);
    await tester.pumpAndSettle();
    await tester.tap(actions);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Delete subject?'), findsOneWidget);
    expect(find.textContaining('all of its notes'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Delete Subject'));
    await tester.pumpAndSettle();

    expect(repository.subjects, isEmpty);
    expect(find.text('No Subjects Yet'), findsOneWidget);
    expect(find.text('0'), findsNWidgets(2));
    expect(find.text('Chemistry deleted.'), findsOneWidget);
  });

  testWidgets('creates a subject note and refreshes the details list', (
    WidgetTester tester,
  ) async {
    final subject = _subject(id: 3, name: 'History');
    final repository = _FakeNoteRepository();
    await tester.pumpWidget(_buildSubjectDetailsScreen(subject, repository));
    await tester.pumpAndSettle();

    expect(find.text('No notes yet'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Create Note'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Save Note'));
    await tester.pumpAndSettle();
    expect(find.text('Note title is required.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('note-title-field')),
      'Roman Empire',
    );
    await tester.enterText(
      find.byKey(const ValueKey('note-content-field')),
      'The empire expanded across Europe.',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save Note'));
    await tester.pumpAndSettle();

    expect(repository.notes.single.subjectId, 3);
    expect(find.text('Roman Empire'), findsOneWidget);
    expect(find.text('Notes (1)'), findsOneWidget);
    expect(find.text('Roman Empire created.'), findsOneWidget);
  });

  testWidgets('edits and deletes a note with confirmation', (
    WidgetTester tester,
  ) async {
    final subject = _subject(id: 4, name: 'Geography');
    final repository = _FakeNoteRepository()
      ..notes.add(
        _note(
          id: 8,
          subjectId: 4,
          title: 'Rivers',
          content: 'Notes about river systems.',
        ),
      );
    await tester.pumpWidget(_buildSubjectDetailsScreen(subject, repository));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Rivers'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextFormField>(find.byKey(const ValueKey('note-title-field')))
          .controller!
          .text,
      'Rivers',
    );

    await tester.enterText(
      find.byKey(const ValueKey('note-title-field')),
      'Waterways',
    );
    await tester.enterText(
      find.byKey(const ValueKey('note-content-field')),
      'Updated river notes.',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save Changes'));
    await tester.pumpAndSettle();

    expect(repository.notes.single.title, 'Waterways');
    expect(find.text('Waterways'), findsOneWidget);
    expect(find.text('Notes (1)'), findsOneWidget);

    final actions = find.byTooltip('Actions for Waterways');
    await tester.ensureVisible(actions);
    await tester.pumpAndSettle();
    await tester.tap(actions);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete note?'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Delete Note'));
    await tester.pumpAndSettle();
    expect(repository.notes, isEmpty);
    expect(find.text('No notes yet'), findsOneWidget);
    expect(find.text('Notes (0)'), findsOneWidget);
  });

  testWidgets('pins notes before unpinned notes and supports oldest sorting', (
    WidgetTester tester,
  ) async {
    final subject = _subject(id: 5, name: 'Science');
    final repository = _FakeNoteRepository()
      ..notes.addAll([
        _note(
          id: 11,
          subjectId: 5,
          title: 'Pinned Old',
          content: 'Old pinned note',
          isPinned: true,
          createdAt: DateTime.utc(2026, 12, 20),
        ),
        _note(
          id: 12,
          subjectId: 5,
          title: 'Pinned New',
          content: 'New pinned note',
          isPinned: true,
          createdAt: DateTime.utc(2026, 12, 28),
        ),
        _note(
          id: 13,
          subjectId: 5,
          title: 'Regular Old',
          content: 'Old unpinned note',
          createdAt: DateTime.utc(2026, 12, 21),
        ),
        _note(
          id: 14,
          subjectId: 5,
          title: 'Regular New',
          content: 'New unpinned note',
          createdAt: DateTime.utc(2026, 12, 29),
        ),
      ]);
    await tester.pumpWidget(_buildSubjectDetailsScreen(subject, repository));
    await tester.pumpAndSettle();

    expect(
      tester.getTopLeft(find.text('Pinned New')).dy,
      lessThan(tester.getTopLeft(find.text('Pinned Old')).dy),
    );
    expect(
      tester.getTopLeft(find.text('Pinned Old')).dy,
      lessThan(tester.getTopLeft(find.text('Regular New')).dy),
    );

    final regularActions = find.byTooltip('Actions for Regular New');
    await tester.ensureVisible(regularActions);
    await tester.pumpAndSettle();
    await tester.tap(regularActions);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pin'));
    await tester.pumpAndSettle();
    expect(
      repository.notes.singleWhere((note) => note.id == 14).isPinned,
      isTrue,
    );

    await tester.tap(find.byType(DropdownButton<NoteSortOrder>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oldest').last);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Pinned Old')).dy,
      lessThan(tester.getTopLeft(find.text('Pinned New')).dy),
    );
    expect(
      tester.getTopLeft(find.text('Pinned New')).dy,
      lessThan(tester.getTopLeft(find.text('Regular New')).dy),
    );

    await tester.pumpWidget(_buildSubjectDetailsScreen(subject, repository));
    await tester.pumpAndSettle();
    expect(
      repository.notes.singleWhere((note) => note.id == 14).isPinned,
      isTrue,
    );

    final pinnedActions = find.byTooltip('Actions for Regular New');
    await tester.ensureVisible(pinnedActions);
    await tester.pumpAndSettle();
    await tester.tap(pinnedActions);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unpin'));
    await tester.pumpAndSettle();
    expect(
      repository.notes.singleWhere((note) => note.id == 14).isPinned,
      isFalse,
    );
  });

  testWidgets('searches subject descriptions and notes, with clear action', (
    WidgetTester tester,
  ) async {
    final subjects = _FakeSubjectRepository()
      ..subjects.add(_subject(id: 6, name: 'Physics', description: 'Energy'));
    final notes = _FakeNoteRepository()
      ..notes.add(
        _note(
          id: 15,
          subjectId: 6,
          title: 'Conservation',
          content: 'Energy cannot be created or destroyed.',
        ),
      );
    await tester.pumpWidget(_buildHomeScreen(subjects, noteRepository: notes));
    await tester.pumpAndSettle();
    final subjectQueries = subjects.getAllSubjectsCalls;
    final noteQueries = notes.getAllNotesCalls;

    await tester.enterText(
      find.byKey(const ValueKey('home-search-field')),
      'energy',
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('Physics'), findsOneWidget);
    expect(find.text('Conservation'), findsOneWidget);
    expect(subjects.getAllSubjectsCalls, subjectQueries);
    expect(notes.getAllNotesCalls, noteQueries);

    final noteResult = find.text('Conservation');
    await tester.ensureVisible(noteResult);
    await tester.pumpAndSettle();
    await tester.tap(noteResult);
    await tester.pumpAndSettle();
    expect(find.text('Edit Note'), findsOneWidget);
    expect(
      tester
          .widget<TextFormField>(find.byKey(const ValueKey('note-title-field')))
          .controller!
          .text,
      'Conservation',
    );
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Physics'), findsNWidgets(2));
    expect(find.text('Conservation'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('home-search-field')),
      'PHYSICS',
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('Physics'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('home-search-field')),
      'CONSERVATION',
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('Conservation'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('home-search-field')),
      'not-found',
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.textContaining('No results for'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
  });

  testWidgets('opens Subject Details from the Home subject list', (
    WidgetTester tester,
  ) async {
    final notes = _FakeNoteRepository();
    final repository = _FakeSubjectRepository()
      ..subjects.add(_subject(id: 16, name: 'Art'));
    await tester.pumpWidget(
      _buildHomeScreen(repository, noteRepository: notes),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Art'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Art'));
    await tester.pumpAndSettle();

    expect(find.text('Notes (0)'), findsOneWidget);
    expect(find.text('No notes yet'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Create Note'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('note-title-field')),
      'Drawing basics',
    );
    await tester.enterText(
      find.byKey(const ValueKey('note-content-field')),
      'Perspective and shading.',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save Note'));
    await tester.pumpAndSettle();
    expect(notes.notes.single.subjectId, 16);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('1'), findsNWidgets(2));
  });

  testWidgets('shows subject loading and database error states', (
    WidgetTester tester,
  ) async {
    final completer = Completer<List<Note>>();
    final notes = _FakeNoteRepository()..pendingNotes = completer;
    await tester.pumpWidget(
      _buildSubjectDetailsScreen(_subject(id: 20, name: 'Literature'), notes),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    completer.complete(const []);
    await tester.pumpAndSettle();
    expect(find.text('No notes yet'), findsOneWidget);

    final errorRepository = _FakeNoteRepository()
      ..loadError = StateError('Test read failure');
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      _buildSubjectDetailsScreen(
        _subject(id: 20, name: 'Literature'),
        errorRepository,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Unable to load notes.'), findsOneWidget);

    errorRepository.loadError = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('No notes yet'), findsOneWidget);
  });

  testWidgets('shows Home Screen database errors and supports retry', (
    WidgetTester tester,
  ) async {
    final repository = _FakeSubjectRepository()
      ..loadError = StateError('Test database failure');
    await tester.pumpWidget(_buildHomeScreen(repository));
    await tester.pumpAndSettle();

    expect(find.text('Unable to load subjects.'), findsOneWidget);
    repository.loadError = null;
    await tester.ensureVisible(find.text('Try again'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('No Subjects Yet'), findsOneWidget);
  });

  testWidgets('shows note save errors without closing the editor', (
    WidgetTester tester,
  ) async {
    final repository = _FakeNoteRepository()
      ..insertError = StateError('Test write failure');
    await tester.pumpWidget(
      _buildSubjectDetailsScreen(_subject(id: 21, name: 'Math'), repository),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Create Note'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('note-title-field')),
      'Equations',
    );
    await tester.enterText(
      find.byKey(const ValueKey('note-content-field')),
      'Linear equations',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save Note'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Unable to save note:'), findsOneWidget);
    expect(find.text('Create Note'), findsOneWidget);
  });
}

Widget _buildAuthScreen() {
  return MaterialApp(
    theme: AppTheme.light,
    home: AuthScreen(onAuthenticated: (_) async {}),
  );
}

Widget _buildHomeScreen(
  SubjectRepository repository, {
  NoteRepository? noteRepository,
}) {
  return MaterialApp(
    theme: AppTheme.light,
    home: HomeScreen(
      repository: repository,
      noteRepository: noteRepository ?? _FakeNoteRepository(),
    ),
  );
}

Widget _buildSubjectDetailsScreen(
  Subject subject,
  NoteRepository repository, {
  Key? key,
}) {
  return MaterialApp(
    theme: AppTheme.light,
    home: SubjectDetailsScreen(
      key: key,
      subject: subject,
      repository: repository,
    ),
  );
}

class _FakeSubjectRepository extends SubjectRepository {
  final List<Subject> subjects = [];
  int _nextId = 1;
  int getAllSubjectsCalls = 0;
  Object? loadError;

  @override
  Future<int> insertSubject(Subject subject) async {
    final id = _nextId++;
    subjects.add(
      Subject(
        id: id,
        name: subject.name,
        description: subject.description,
        createdAt: subject.createdAt,
        updatedAt: subject.updatedAt,
      ),
    );
    return id;
  }

  @override
  Future<List<Subject>> getAllSubjects() async {
    getAllSubjectsCalls++;
    if (loadError != null) {
      throw loadError!;
    }
    return List<Subject>.of(subjects);
  }

  @override
  Future<Subject?> getSubjectById(int id) async {
    for (final subject in subjects) {
      if (subject.id == id) {
        return subject;
      }
    }
    return null;
  }

  @override
  Future<int> updateSubject(Subject subject) async {
    final index = subjects.indexWhere((existing) => existing.id == subject.id);
    if (index < 0) {
      return 0;
    }

    subjects[index] = subject;
    return 1;
  }

  @override
  Future<int> deleteSubject(int id) async {
    final count = subjects.where((subject) => subject.id == id).length;
    subjects.removeWhere((subject) => subject.id == id);
    return count;
  }
}

class _FakeNoteRepository extends NoteRepository {
  final List<Note> notes = [];
  int _nextId = 1;
  int getAllNotesCalls = 0;
  Object? loadError;
  Object? insertError;
  Completer<List<Note>>? pendingNotes;

  @override
  Future<int> insertNote(Note note) async {
    if (insertError != null) {
      throw insertError!;
    }
    final id = _nextId++;
    notes.add(
      Note(
        id: id,
        subjectId: note.subjectId,
        title: note.title,
        content: note.content,
        isPinned: note.isPinned,
        createdAt: note.createdAt,
        updatedAt: note.updatedAt,
      ),
    );
    return id;
  }

  @override
  Future<List<Note>> getAllNotes() async {
    getAllNotesCalls++;
    return List<Note>.of(notes);
  }

  @override
  Future<List<Note>> getNotesBySubjectId(int subjectId) async {
    if (pendingNotes != null) {
      return pendingNotes!.future;
    }
    if (loadError != null) {
      throw loadError!;
    }
    return notes.where((note) => note.subjectId == subjectId).toList();
  }

  @override
  Future<Note?> getNoteById(int id) async {
    for (final note in notes) {
      if (note.id == id) {
        return note;
      }
    }
    return null;
  }

  @override
  Future<int> updateNote(Note note) async {
    final index = notes.indexWhere((existing) => existing.id == note.id);
    if (index < 0) {
      return 0;
    }
    notes[index] = note;
    return 1;
  }

  @override
  Future<int> deleteNote(int id) async {
    final count = notes.where((note) => note.id == id).length;
    notes.removeWhere((note) => note.id == id);
    return count;
  }
}

Subject _subject({required int id, required String name, String? description}) {
  final timestamp = DateTime.utc(2026, 12, 29);
  return Subject(
    id: id,
    name: name,
    description: description,
    createdAt: timestamp,
    updatedAt: timestamp,
  );
}

Note _note({
  required int id,
  required int subjectId,
  required String title,
  required String content,
  bool isPinned = false,
  DateTime? createdAt,
}) {
  final timestamp = createdAt ?? DateTime.utc(2026, 12, 29);
  return Note(
    id: id,
    subjectId: subjectId,
    title: title,
    content: content,
    isPinned: isPinned,
    createdAt: timestamp,
    updatedAt: timestamp,
  );
}
