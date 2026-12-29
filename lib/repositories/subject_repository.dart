import '../database/database_helper.dart';
import '../models/subject.dart';

class SubjectRepository {
  static const String _tableName = 'subjects';

  Future<int> insertSubject(Subject subject) async {
    final database = await DatabaseHelper.instance.getDatabase();
    final values = subject.toMap()..remove('id');

    return database.insert(_tableName, values);
  }

  Future<List<Subject>> getAllSubjects() async {
    final database = await DatabaseHelper.instance.getDatabase();
    final rows = await database.query(_tableName, orderBy: 'createdAt DESC');

    return rows.map(Subject.fromMap).toList();
  }

  Future<Subject?> getSubjectById(int id) async {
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

    return Subject.fromMap(rows.first);
  }

  Future<int> updateSubject(Subject subject) async {
    final id = subject.id;
    if (id == null) {
      throw ArgumentError.value(
        subject.id,
        'subject.id',
        'An ID is required to update a subject.',
      );
    }

    final database = await DatabaseHelper.instance.getDatabase();
    final values = subject.toMap()
      ..remove('id')
      ..['updatedAt'] = DateTime.now().toIso8601String();

    return database.update(
      _tableName,
      values,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteSubject(int id) async {
    final database = await DatabaseHelper.instance.getDatabase();

    return database.delete(_tableName, where: 'id = ?', whereArgs: [id]);
  }
}
