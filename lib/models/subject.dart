/// Represents a class subject and its creation and update timestamps.
///
/// This model is independent of UI and persistence implementation details.
class Subject {
  const Subject({
    this.id,
    required this.name,
    this.description,
    required this.createdAt,
    required this.updatedAt,
  });

  /// SQLite primary key, assigned when the subject is stored.
  final int? id;

  /// Display name of the subject.
  final String name;

  /// Optional details about the subject.
  final String? description;

  /// Time the subject was created.
  final DateTime createdAt;

  /// Time the subject was most recently updated.
  final DateTime updatedAt;

  /// Creates a subject from a SQLite-style row.
  ///
  /// Timestamps are expected to be ISO 8601 strings.
  factory Subject.fromMap(Map<String, Object?> map) {
    return Subject(
      id: map['id'] as int?,
      name: map['name'] as String,
      description: map['description'] as String?,
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
    );
  }

  /// Converts this subject to a map with ISO 8601 timestamp values.
  Map<String, Object?> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}
