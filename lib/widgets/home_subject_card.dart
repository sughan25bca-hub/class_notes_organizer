import 'package:material_ui/material_ui.dart';

class HomeSubjectCard extends StatelessWidget {
  const HomeSubjectCard({
    super.key,
    required this.name,
    required this.description,
    required this.noteCount,
    required this.accentIndex,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final String name;
  final String? description;
  final int noteCount;
  final int accentIndex;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final trimmedDescription = description?.trim();
    final accent = switch (accentIndex % 3) {
      0 => colorScheme.primary,
      1 => colorScheme.secondary,
      _ => colorScheme.tertiary,
    };
    final accentContainer = switch (accentIndex % 3) {
      0 => colorScheme.primaryContainer,
      1 => colorScheme.secondaryContainer,
      _ => colorScheme.tertiaryContainer,
    };
    final subjectIcon = switch (accentIndex % 4) {
      0 => Icons.auto_stories_rounded,
      1 => Icons.functions_rounded,
      2 => Icons.science_rounded,
      _ => Icons.language_rounded,
    };

    return Card(
      elevation: 1.5,
      color: Color.lerp(colorScheme.surface, accentContainer, 0.18),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: accent.withValues(alpha: 0.14)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: accentContainer,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(subjectIcon, color: accent),
                  ),
                  const Spacer(),
                  PopupMenuButton<_SubjectAction>(
                    tooltip: 'Actions for $name',
                    onSelected: (action) {
                      if (action == _SubjectAction.edit) {
                        onEdit();
                      } else {
                        onDelete();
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
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Icon(Icons.more_horiz_rounded, color: accent),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                ),
              ),
              if (trimmedDescription?.isNotEmpty == true) ...[
                const SizedBox(height: 4),
                Text(
                  trimmedDescription!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ],
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: colorScheme.surface.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.description_outlined, size: 14, color: accent),
                    const SizedBox(width: 5),
                    Text(
                      '$noteCount ${noteCount == 1 ? 'note' : 'notes'}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _SubjectAction { edit, delete }
