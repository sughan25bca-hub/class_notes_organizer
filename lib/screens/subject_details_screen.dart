import 'package:material_ui/material_ui.dart';

import '../models/note.dart';
import '../models/subject.dart';
import '../repositories/note_repository.dart';
import 'note_editor_screen.dart';

enum NoteSortOrder { newestFirst, oldestFirst }

class SubjectDetailsScreen extends StatefulWidget {
  const SubjectDetailsScreen({
    super.key,
    required this.subject,
    this.repository,
  });

  final Subject subject;
  final NoteRepository? repository;

  @override
  State<SubjectDetailsScreen> createState() => _SubjectDetailsScreenState();
}

class _SubjectDetailsScreenState extends State<SubjectDetailsScreen> {
  late final NoteRepository _repository;
  List<Note> _notes = const [];
  bool _isLoading = true;
  Object? _loadError;
  NoteSortOrder _sortOrder = NoteSortOrder.newestFirst;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? NoteRepository();
    _loadNotes();
  }

  Future<void> _loadNotes({bool showLoading = false}) async {
    final subjectId = widget.subject.id;
    if (subjectId == null) {
      setState(() {
        _loadError = StateError('This subject has no ID.');
        _isLoading = false;
      });
      return;
    }

    if (showLoading && mounted) {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
    }

    try {
      final notes = await _repository.getNotesBySubjectId(subjectId);
      if (!mounted) {
        return;
      }
      setState(() {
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

  Future<void> _openNoteEditor({Note? note}) async {
    final savedNote = await Navigator.of(context).push<Note>(
      MaterialPageRoute(
        builder: (context) => NoteEditorScreen(
          subject: widget.subject,
          note: note,
          repository: _repository,
        ),
      ),
    );

    if (!mounted || savedNote == null) {
      return;
    }
    await _loadNotes();
    if (!mounted) {
      return;
    }
    _showFeedback(
      note == null
          ? '${savedNote.title} created.'
          : '${savedNote.title} updated.',
    );
  }

  Future<void> _togglePinned(Note note) async {
    final id = note.id;
    if (id == null) {
      _showFeedback(
        'This note has no ID and cannot be updated.',
        isError: true,
      );
      return;
    }

    final updatedNote = Note(
      id: id,
      subjectId: note.subjectId,
      title: note.title,
      content: note.content,
      isPinned: !note.isPinned,
      createdAt: note.createdAt,
      updatedAt: DateTime.now(),
    );

    try {
      final updatedRows = await _repository.updateNote(updatedNote);
      if (!mounted) {
        return;
      }
      if (updatedRows == 0) {
        _showFeedback('The note no longer exists.', isError: true);
        await _loadNotes();
        return;
      }

      await _loadNotes();
      if (!mounted) {
        return;
      }
      _showFeedback(updatedNote.isPinned ? 'Note pinned.' : 'Note unpinned.');
    } catch (error) {
      if (!mounted) {
        return;
      }
      _showFeedback('Unable to update pin: $error', isError: true);
    }
  }

  Future<void> _confirmDelete(Note note) async {
    final id = note.id;
    if (id == null) {
      _showFeedback(
        'This note has no ID and cannot be deleted.',
        isError: true,
      );
      return;
    }

    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete note?'),
        content: Text('Delete "${note.title}"? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete Note'),
          ),
        ],
      ),
    );

    if (!mounted || shouldDelete != true) {
      return;
    }

    try {
      final deletedRows = await _repository.deleteNote(id);
      if (!mounted) {
        return;
      }
      await _loadNotes();
      if (!mounted) {
        return;
      }
      if (deletedRows == 0) {
        _showFeedback('The note was not found.', isError: true);
        return;
      }
      _showFeedback('${note.title} deleted.');
    } catch (error) {
      if (!mounted) {
        return;
      }
      _showFeedback('Unable to delete note: $error', isError: true);
    }
  }

  List<Note> get _sortedNotes {
    final notes = List<Note>.of(_notes);
    notes.sort((a, b) {
      if (a.isPinned != b.isPinned) {
        return a.isPinned ? -1 : 1;
      }
      return _sortOrder == NoteSortOrder.newestFirst
          ? b.createdAt.compareTo(a.createdAt)
          : a.createdAt.compareTo(b.createdAt);
    });
    return notes;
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

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9F7),
      appBar: AppBar(title: Text(widget.subject.name)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openNoteEditor(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Create Note'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Card(
                  color: colorScheme.surface,
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: colorScheme.primaryContainer,
                      child: Icon(
                        Icons.menu_book_rounded,
                        color: colorScheme.primary,
                      ),
                    ),
                    title: Text(
                      widget.subject.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    subtitle:
                        widget.subject.description?.trim().isNotEmpty == true
                        ? Text(widget.subject.description!.trim())
                        : const Text('No description'),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Notes (${_notes.length})',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    const Text('Sort: '),
                    DropdownButton<NoteSortOrder>(
                      value: _sortOrder,
                      underline: const SizedBox.shrink(),
                      items: const [
                        DropdownMenuItem(
                          value: NoteSortOrder.newestFirst,
                          child: Text('Newest'),
                        ),
                        DropdownMenuItem(
                          value: NoteSortOrder.oldestFirst,
                          child: Text('Oldest'),
                        ),
                      ],
                      onChanged: (order) {
                        if (order != null) {
                          setState(() => _sortOrder = order);
                        }
                      },
                    ),
                  ],
                ),
              ),
              Expanded(child: _buildNotesContent(context)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotesContent(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, size: 40),
              const SizedBox(height: 12),
              const Text('Unable to load notes.'),
              const SizedBox(height: 4),
              Text(
                _loadError.toString(),
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
              FilledButton.tonalIcon(
                onPressed: () => _loadNotes(showLoading: true),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }
    if (_notes.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.sticky_note_2_outlined,
                size: 52,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 14),
              Text(
                'No notes yet',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              const Text(
                'Create the first note for this subject to get started.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => _openNoteEditor(),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Create Note'),
              ),
            ],
          ),
        ),
      );
    }

    final notes = _sortedNotes;
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
      itemCount: notes.length,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final note = notes[index];
        return Card(
          color: Colors.white,
          child: ListTile(
            onTap: () => _openNoteEditor(note: note),
            leading: Icon(
              note.isPinned
                  ? Icons.push_pin_rounded
                  : Icons.description_outlined,
              color: note.isPinned
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    note.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (note.isPinned) ...[
                  const SizedBox(width: 8),
                  Semantics(
                    label: 'Pinned note',
                    child: Icon(
                      Icons.push_pin_rounded,
                      size: 16,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ],
              ],
            ),
            subtitle: Text(
              note.content,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: PopupMenuButton<_NoteAction>(
              tooltip: 'Actions for ${note.title}',
              onSelected: (action) {
                switch (action) {
                  case _NoteAction.edit:
                    _openNoteEditor(note: note);
                  case _NoteAction.togglePin:
                    _togglePinned(note);
                  case _NoteAction.delete:
                    _confirmDelete(note);
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: _NoteAction.edit,
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined),
                      SizedBox(width: 12),
                      Text('Edit'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: _NoteAction.togglePin,
                  child: Row(
                    children: [
                      const Icon(Icons.push_pin_outlined),
                      const SizedBox(width: 12),
                      Text(note.isPinned ? 'Unpin' : 'Pin'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: _NoteAction.delete,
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
        );
      },
    );
  }
}

enum _NoteAction { edit, togglePin, delete }
