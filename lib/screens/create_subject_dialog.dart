import 'package:material_ui/material_ui.dart';

import '../models/subject.dart';
import '../repositories/subject_repository.dart';

class CreateSubjectDialog extends StatefulWidget {
  const CreateSubjectDialog({
    super.key,
    required this.repository,
    this.subject,
  });

  final SubjectRepository repository;
  final Subject? subject;

  @override
  State<CreateSubjectDialog> createState() => _CreateSubjectDialogState();
}

class _CreateSubjectDialogState extends State<CreateSubjectDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;

  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.subject?.name ?? '');
    _descriptionController = TextEditingController(
      text: widget.subject?.description ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _saveSubject() async {
    if (_isSaving || !_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final name = _nameController.text.trim();
    final description = _descriptionController.text.trim();
    final now = DateTime.now();
    final subject = Subject(
      id: widget.subject?.id,
      name: name,
      description: description.isEmpty ? null : description,
      createdAt: widget.subject?.createdAt ?? now,
      updatedAt: now,
    );

    try {
      late final Subject savedSubject;
      if (widget.subject == null) {
        final id = await widget.repository.insertSubject(subject);
        savedSubject = Subject(
          id: id,
          name: name,
          description: subject.description,
          createdAt: subject.createdAt,
          updatedAt: now,
        );
      } else {
        if (subject.id == null) {
          throw ArgumentError('An ID is required to update a subject.');
        }

        final updatedRows = await widget.repository.updateSubject(subject);
        if (updatedRows == 0) {
          throw StateError('The subject no longer exists.');
        }
        savedSubject = subject;
      }

      if (!mounted) {
        return;
      }

      Navigator.of(context).pop(savedSubject);
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isSaving = false;
        final action = widget.subject == null ? 'save' : 'update';
        _errorMessage = 'Unable to $action subject: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return PopScope<Subject>(
      canPop: !_isSaving,
      child: AlertDialog(
        title: Text(widget.subject == null ? 'Create Subject' : 'Edit Subject'),
        scrollable: true,
        content: SizedBox(
          width: 420,
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  key: const ValueKey('subject-name-field'),
                  controller: _nameController,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Subject Name',
                    hintText: 'e.g. Biology',
                    prefixIcon: Icon(Icons.menu_book_rounded),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Subject name is required.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const ValueKey('subject-description-field'),
                  controller: _descriptionController,
                  textCapitalization: TextCapitalization.sentences,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Description (optional)',
                    hintText: 'Add a few details about this subject',
                    alignLabelWithHint: true,
                  ),
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _errorMessage!,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: colorScheme.error),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            onPressed: _isSaving ? null : _saveSubject,
            icon: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check_rounded),
            label: Text(
              _isSaving
                  ? 'Saving...'
                  : widget.subject == null
                  ? 'Save Subject'
                  : 'Save Changes',
            ),
          ),
        ],
      ),
    );
  }
}
