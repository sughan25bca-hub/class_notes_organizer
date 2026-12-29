import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/note.dart';
import '../models/subject.dart';
import '../repositories/note_repository.dart';
import '../repositories/subject_repository.dart';
import 'create_subject_dialog.dart';
import 'note_editor_screen.dart';
import 'subject_details_screen.dart';
import 'subjects_screen.dart';
import '../widgets/empty_subjects_card.dart';
import '../widgets/home_header.dart';
import '../widgets/home_subject_card.dart';
import '../widgets/notes_search_field.dart';
import '../widgets/recent_note_card.dart';
import '../widgets/summary_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.repository,
    this.noteRepository,
    this.onLogout,
  });

  final SubjectRepository? repository;
  final NoteRepository? noteRepository;
  final Future<void> Function()? onLogout;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final SubjectRepository _repository;
  late final NoteRepository _noteRepository;
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;
  List<Subject> _subjects = const [];
  List<Note> _notes = const [];
  bool _isLoading = true;
  Object? _loadError;
  bool _showAllRecentNotes = false;
  String _searchText = '';
  String _activeSearchQuery = '';

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? SubjectRepository();
    _noteRepository = widget.noteRepository ?? NoteRepository();
    _fetchDashboard();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchDashboard() async {
    try {
      final subjects = await _repository.getAllSubjects();
      final notes = await _noteRepository.getAllNotes();
      if (!mounted) {
        return;
      }

      setState(() {
        _subjects = subjects;
        _notes = notes;
        _loadError = null;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _loadError = error;
        _isLoading = false;
      });
    }
  }

  void _retryLoading() {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    _fetchDashboard();
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    final query = value.trim().toLowerCase();
    setState(() {
      _searchText = value;
      if (query.isEmpty) {
        _activeSearchQuery = '';
      }
    });

    if (query.isEmpty) {
      return;
    }

    _searchDebounce = Timer(const Duration(milliseconds: 250), () {
      if (mounted) {
        setState(() => _activeSearchQuery = query);
      }
    });
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() {
      _searchText = '';
      _activeSearchQuery = '';
    });
  }

  Future<void> _openSubjectDetails(Subject subject) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) =>
            SubjectDetailsScreen(subject: subject, repository: _noteRepository),
      ),
    );
    if (mounted) {
      _retryLoading();
    }
  }

  Future<void> _openSubjectsScreen() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (context) => const SubjectsScreen()),
    );
    if (mounted) {
      _retryLoading();
    }
  }

  Future<void> _openNoteFromSearch(Note note) async {
    try {
      final subject = await _repository.getSubjectById(note.subjectId);
      if (!mounted) {
        return;
      }
      if (subject == null) {
        _showFeedback(
          'The subject for this note could not be found.',
          isError: true,
        );
        return;
      }

      final updatedNote = await Navigator.of(context).push<Note>(
        MaterialPageRoute<Note>(
          builder: (context) => NoteEditorScreen(
            subject: subject,
            note: note,
            repository: _noteRepository,
          ),
        ),
      );
      if (!mounted || updatedNote == null) {
        return;
      }
      _retryLoading();
      _showFeedback('${updatedNote.title} updated.');
    } catch (error) {
      if (mounted) {
        _showFeedback('Unable to open note: $error', isError: true);
      }
    }
  }

  Future<void> _openCreateSubject() async {
    final createdSubject = await showDialog<Subject>(
      context: context,
      barrierDismissible: false,
      builder: (context) => CreateSubjectDialog(repository: _repository),
    );

    if (!mounted || createdSubject == null) {
      return;
    }

    _retryLoading();
    _showFeedback('${createdSubject.name} created.');
  }

  Future<void> _editSubject(Subject subject) async {
    final updatedSubject = await showDialog<Subject>(
      context: context,
      barrierDismissible: false,
      builder: (context) =>
          CreateSubjectDialog(repository: _repository, subject: subject),
    );

    if (!mounted || updatedSubject == null) {
      return;
    }

    _retryLoading();
    _showFeedback('${updatedSubject.name} updated.');
  }

  Future<void> _confirmDeleteSubject(Subject subject) async {
    final id = subject.id;
    if (id == null) {
      _showFeedback(
        'This subject cannot be deleted because it has no ID.',
        isError: true,
      );
      return;
    }

    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) {
        final colorScheme = Theme.of(context).colorScheme;

        return AlertDialog(
          title: const Text('Delete subject?'),
          content: Text(
            'Delete "${subject.name}" and all of its notes? This action '
            'cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.error,
                foregroundColor: colorScheme.onError,
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Delete Subject'),
            ),
          ],
        );
      },
    );

    if (!mounted || shouldDelete != true) {
      return;
    }

    try {
      final deletedRows = await _repository.deleteSubject(id);
      if (!mounted) {
        return;
      }

      _retryLoading();
      if (deletedRows == 0) {
        _showFeedback(
          'The subject was not found and could not be deleted.',
          isError: true,
        );
        return;
      }

      _showFeedback('${subject.name} deleted.');
    } catch (error) {
      if (!mounted) {
        return;
      }
      _showFeedback('Unable to delete ${subject.name}: $error', isError: true);
    }
  }

  void _showFeedback(String message, {bool isError = false}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
        ),
      );
  }

  Future<void> _logout() async {
    final onLogout = widget.onLogout;
    if (onLogout == null) {
      return;
    }
    try {
      await onLogout();
    } catch (error) {
      if (mounted) {
        _showFeedback('Unable to log out: $error', isError: true);
      }
    }
  }

  Widget _buildSubjectsContent(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (_isLoading) {
      return const SizedBox(
        height: 150,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_loadError != null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: colorScheme.outlineVariant),
        ),
        child: Column(
          children: [
            Icon(Icons.error_outline_rounded, color: colorScheme.error),
            const SizedBox(height: 8),
            const Text('Unable to load subjects.'),
            const SizedBox(height: 4),
            Text(
              _loadError.toString(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _retryLoading,
              child: const Text('Try again'),
            ),
          ],
        ),
      );
    }

    if (_activeSearchQuery.isNotEmpty) {
      return _buildSearchResults(context);
    }

    if (_subjects.isEmpty) {
      return EmptySubjectsCard(onCreateSubject: _openCreateSubject);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth >= 340 ? 2 : 1;
        return GridView.builder(
          itemCount: _subjects.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            mainAxisExtent: 174,
          ),
          itemBuilder: (context, index) {
            final subject = _subjects[index];
            return HomeSubjectCard(
              name: subject.name,
              description: subject.description,
              accentIndex: index,
              noteCount: _notes
                  .where((note) => note.subjectId == subject.id)
                  .length,
              onTap: () => _openSubjectDetails(subject),
              onEdit: () => _editSubject(subject),
              onDelete: () => _confirmDeleteSubject(subject),
            );
          },
        );
      },
    );
  }

  Widget _buildSearchResults(BuildContext context) {
    final query = _activeSearchQuery;
    final matchingSubjects = _subjects
        .where(
          (subject) =>
              subject.name.toLowerCase().contains(query) ||
              (subject.description?.toLowerCase().contains(query) ?? false),
        )
        .toList();
    final matchingNotes = _notes
        .where(
          (note) =>
              note.title.toLowerCase().contains(query) ||
              note.content.toLowerCase().contains(query),
        )
        .toList();

    if (matchingSubjects.isEmpty && matchingNotes.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
        child: Column(
          children: [
            const Icon(Icons.search_off_rounded, size: 36),
            const SizedBox(height: 8),
            Text('No results for "${_searchText.trim()}".'),
            TextButton(
              onPressed: _clearSearch,
              child: const Text('Clear search'),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (matchingSubjects.isNotEmpty) ...[
          Text(
            'Subjects',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          for (final subject in matchingSubjects)
            _buildSubjectTile(context, subject),
        ],
        if (matchingNotes.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            'Notes',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          for (final note in matchingNotes)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                color: Colors.white,
                child: ListTile(
                  onTap: () => _openNoteFromSearch(note),
                  leading: Icon(
                    note.isPinned
                        ? Icons.push_pin_rounded
                        : Icons.description_outlined,
                    color: note.isPinned
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  title: Text(
                    note.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${_subjectNameForNote(note)}: ${note.content}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }

  String _subjectNameForNote(Note note) {
    for (final subject in _subjects) {
      if (subject.id == note.subjectId) {
        return subject.name;
      }
    }
    return 'Subject';
  }

  Widget _buildRecentNotes(BuildContext context) {
    final visibleNotes = _showAllRecentNotes ? _notes : _notes.take(3).toList();
    if (visibleNotes.isEmpty) {
      final colorScheme = Theme.of(context).colorScheme;
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: colorScheme.outlineVariant),
        ),
        child: Row(
          children: [
            Icon(Icons.note_alt_outlined, color: colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Your newest notes will appear here.',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: colorScheme.onSurfaceVariant),
              ),
            ),
          ],
        ),
      );
    }

    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeInOut,
      alignment: Alignment.topCenter,
      child: Column(
        children: [
          for (var index = 0; index < visibleNotes.length; index++) ...[
            RecentNoteCard(
              note: visibleNotes[index],
              subjectName: _subjectNameForNote(visibleNotes[index]),
              onTap: () => _openNoteFromSearch(visibleNotes[index]),
            ),
            if (index < visibleNotes.length - 1) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  Widget _buildSubjectTile(BuildContext context, Subject subject) {
    final colorScheme = Theme.of(context).colorScheme;
    final description = subject.description?.trim();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        color: Colors.white,
        child: ListTile(
          onTap: () => _openSubjectDetails(subject),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 6,
          ),
          leading: CircleAvatar(
            backgroundColor: colorScheme.primaryContainer,
            child: Icon(Icons.menu_book_rounded, color: colorScheme.primary),
          ),
          title: Text(
            subject.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: description?.isNotEmpty == true
              ? Text(description!, maxLines: 2, overflow: TextOverflow.ellipsis)
              : null,
          trailing: PopupMenuButton<_SubjectAction>(
            tooltip: 'Actions for ${subject.name}',
            onSelected: (action) {
              if (action == _SubjectAction.edit) {
                _editSubject(subject);
              } else {
                _confirmDeleteSubject(subject);
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: _SubjectAction.edit,
                child: Row(
                  children: [
                    Icon(Icons.edit_outlined),
                    SizedBox(width: 12),
                    Text('Edit'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: _SubjectAction.delete,
                child: Row(
                  children: [
                    Icon(Icons.delete_outline_rounded),
                    SizedBox(width: 12),
                    Text('Delete'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPadding = screenWidth < 380 ? 16.0 : 22.0;

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLow,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateSubject,
        tooltip: 'Add Subject',
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Subject'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            24,
            horizontalPadding,
            112,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 880),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  HomeHeader(
                    onLogout: widget.onLogout == null ? null : _logout,
                  ),
                  const SizedBox(height: 22),
                  NotesSearchField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    onClear: _clearSearch,
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: SummaryCard(
                          title: 'My Subjects',
                          value: _subjects.length,
                          icon: Icons.auto_stories_rounded,
                          iconColor: colorScheme.primary,
                          iconBackground: colorScheme.primaryContainer,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: SummaryCard(
                          title: 'Total Notes',
                          value: _notes.length,
                          icon: Icons.description_outlined,
                          iconColor: colorScheme.secondary,
                          iconBackground: colorScheme.secondaryContainer,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 34),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'My Subjects',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(
                                    color: colorScheme.onSurface,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'All your subjects in one place.',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: _openSubjectsScreen,
                        child: const Text('View All'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _buildSubjectsContent(context),
                  if (_activeSearchQuery.isEmpty &&
                      !_isLoading &&
                      _loadError == null) ...[
                    const SizedBox(height: 36),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Recent Notes',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  color: colorScheme.onSurface,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                        if (_notes.length > 3)
                          TextButton.icon(
                            onPressed: () {
                              setState(
                                () =>
                                    _showAllRecentNotes = !_showAllRecentNotes,
                              );
                            },
                            style: TextButton.styleFrom(
                              foregroundColor: colorScheme.primary,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                            ),
                            icon: Icon(
                              _showAllRecentNotes
                                  ? Icons.expand_less_rounded
                                  : Icons.arrow_forward_rounded,
                              size: 18,
                            ),
                            label: Text(
                              _showAllRecentNotes ? 'Show less' : 'View all',
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildRecentNotes(context),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum _SubjectAction { edit, delete }
