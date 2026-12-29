import 'package:material_ui/material_ui.dart';

import '../models/note.dart';
import '../models/subject.dart';
import '../repositories/note_repository.dart';

class NoteEditorScreen extends StatefulWidget {
  const NoteEditorScreen({
    super.key,
    required this.subject,
    this.note,
    this.repository,
  });

  final Subject subject;
  final Note? note;
  final NoteRepository? repository;

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  late final NoteRepository _repository;

  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? NoteRepository();
    _titleController = TextEditingController(text: widget.note?.title ?? '');
    _contentController = TextEditingController(
      text: widget.note?.content ?? '',
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _saveNote() async {
    if (_isSaving || !_formKey.currentState!.validate()) {
      return;
    }

    final subjectId = widget.subject.id;
    if (subjectId == null) {
      setState(() {
        _errorMessage = 'This subject has no ID and cannot contain notes.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final now = DateTime.now();
    final note = Note(
      id: widget.note?.id,
      subjectId: subjectId,
      title: _titleController.text.trim(),
      content: _contentController.text.trim(),
      isPinned: widget.note?.isPinned ?? false,
      createdAt: widget.note?.createdAt ?? now,
      updatedAt: now,
    );

    try {
      late final Note savedNote;
      if (widget.note == null) {
        final id = await _repository.insertNote(note);
        savedNote = Note(
          id: id,
          subjectId: note.subjectId,
          title: note.title,
          content: note.content,
          isPinned: note.isPinned,
          createdAt: note.createdAt,
          updatedAt: note.updatedAt,
        );
      } else {
        final updatedRows = await _repository.updateNote(note);
        if (updatedRows == 0) {
          throw StateError('The note no longer exists.');
        }
        savedNote = note;
      }

      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(savedNote);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isSaving = false;
        final action = widget.note == null ? 'save' : 'update';
        _errorMessage = 'Unable to $action note: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isEditing = widget.note != null;

    return PopScope<Note>(
      canPop: !_isSaving,
      child: Scaffold(
        backgroundColor: const Color(0xFFF7F9F7),
        appBar: AppBar(title: Text(isEditing ? 'Edit Note' : 'Create Note')),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    Text(
                      widget.subject.name,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(color: colorScheme.primary),
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      key: const ValueKey('note-title-field'),
                      controller: _titleController,
                      autofocus: !isEditing,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Note Title',
                        hintText: 'Give this note a title',
                        prefixIcon: Icon(Icons.title_rounded),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Note title is required.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const ValueKey('note-content-field'),
                      controller: _contentController,
                      textCapitalization: TextCapitalization.sentences,
                      minLines: 10,
                      maxLines: null,
                      keyboardType: TextInputType.multiline,
                      textInputAction: TextInputAction.newline,
                      decoration: const InputDecoration(
                        labelText: 'Note Content',
                        hintText: 'Write your class notes here',
                        alignLabelWithHint: true,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Note content is required.';
                        }
                        return null;
                      },
                    ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        _errorMessage!,
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: colorScheme.error),
                      ),
                    ],
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: _isSaving ? null : _saveNote,
                      icon: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save_outlined),
                      label: Text(
                        _isSaving
                            ? 'Saving...'
                            : isEditing
                            ? 'Save Changes'
                            : 'Save Note',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
