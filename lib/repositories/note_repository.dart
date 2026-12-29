import '../database/database_helper.dart';
import '../models/note.dart';

class NoteRepository {
  static const String _tableName = 'notes';

  Future<int> insertNote(Note note) async {
    final database = await DatabaseHelper.instance.getDatabase();
    final values = note.toMap()..remove('id');

    return database.insert(_tableName, values);
  }

  Future<List<Note>> getAllNotes() async {
    final database = await DatabaseHelper.instance.getDatabase();
    final rows = await database.query(_tableName, orderBy: 'createdAt DESC');

    return rows.map(Note.fromMap).toList();
  }

  Future<List<Note>> getNotesBySubjectId(int subjectId) async {
    final database = await DatabaseHelper.instance.getDatabase();
    final rows = await database.query(
      _tableName,
      where: 'subjectId = ?',
      whereArgs: [subjectId],
      orderBy: 'createdAt DESC',
    );

    return rows.map(Note.fromMap).toList();
  }

  Future<Note?> getNoteById(int id) async {
    final database = await DatabaseHelper.instance.getDatabase();
    final rows = await database.query(
      _tableName,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (rows.isEmpty) {
      return null;
    }

    return Note.fromMap(rows.first);
  }

  Future<int> updateNote(Note note) async {
    final id = note.id;
    if (id == null) {
      throw ArgumentError.value(
        note.id,
        'note.id',
        'An ID is required to update a note.',
      );
    }

    final database = await DatabaseHelper.instance.getDatabase();
    final values = note.toMap()
      ..remove('id')
      ..['updatedAt'] = DateTime.now().toIso8601String();

    return database.update(
      _tableName,
      values,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteNote(int id) async {
    final database = await DatabaseHelper.instance.getDatabase();

    return database.delete(_tableName, where: 'id = ?', whereArgs: [id]);
  }
}
