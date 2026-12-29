/// Represents a note associated with a subject.
///
/// This model is independent of UI and persistence implementation details.
class Note {
  const Note({
    this.id,
    required this.subjectId,
    required this.title,
    required this.content,
    this.isPinned = false,
    required this.createdAt,
    required this.updatedAt,
  });

  /// SQLite primary key, assigned when the note is stored.
  final int? id;

  /// ID of the subject this note belongs to.
  final int subjectId;

  /// Title of the note.
  final String title;

  /// Body of the note.
  final String content;

  /// Whether this note is pinned.
  final bool isPinned;

  /// Time the note was created.
  final DateTime createdAt;

  /// Time the note was most recently updated.
  final DateTime updatedAt;

  /// Creates a note from a SQLite-style row.
  ///
  /// Timestamps are expected to be ISO 8601 strings and [isPinned] an integer.
  factory Note.fromMap(Map<String, Object?> map) {
    return Note(
      id: map['id'] as int?,
      subjectId: map['subjectId'] as int,
      title: map['title'] as String,
      content: map['content'] as String,
      isPinned: (map['isPinned'] as int) == 1,
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
    );
  }

  /// Converts this note to a map with SQLite-compatible values.
  Map<String, Object?> toMap() {
    return {
      'id': id,
      'subjectId': subjectId,
      'title': title,
      'content': content,
      'isPinned': isPinned ? 1 : 0,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}
