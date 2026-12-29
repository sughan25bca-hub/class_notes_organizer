import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

import '../database/database_helper.dart';

class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

class LocalUser {
  const LocalUser({
    required this.id,
    required this.fullName,
    required this.email,
  });

  final int id;
  final String fullName;
  final String email;

  factory LocalUser.fromMap(Map<String, Object?> row) {
    return LocalUser(
      id: row['id']! as int,
      fullName: row['fullName']! as String,
      email: row['email']! as String,
    );
  }
}

class AuthRepository {
  AuthRepository()
    : _passwordHasher = Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: 310000,
        bits: 256,
      );

  final Pbkdf2 _passwordHasher;

  Future<LocalUser> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final normalizedName = fullName.trim();
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedName.isEmpty) {
      throw const AuthException('Enter your full name.');
    }
    if (!_isValidEmail(normalizedEmail)) {
      throw const AuthException('Enter a valid email address.');
    }
    if (password.length < 8) {
      throw const AuthException('Use a password with at least 8 characters.');
    }

    final salt = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    final passwordHash = await _derivePasswordHash(password, salt);
    final database = await DatabaseHelper.instance.getDatabase();
    return database.transaction((transaction) async {
      final existing = await transaction.query(
        'local_users',
        columns: ['id'],
        where: 'email = ?',
        whereArgs: [normalizedEmail],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        throw const AuthException('An account already exists for this email.');
      }

      final userId = await transaction.insert('local_users', {
        'fullName': normalizedName,
        'email': normalizedEmail,
        'passwordSalt': base64Encode(salt),
        'passwordHash': base64Encode(passwordHash),
        'createdAt': DateTime.now().toUtc().toIso8601String(),
      });
      await transaction.delete('app_session');
      await transaction.insert('app_session', {'id': 1, 'userId': userId});
      return LocalUser(
        id: userId,
        fullName: normalizedName,
        email: normalizedEmail,
      );
    });
  }

  Future<LocalUser> login({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (!_isValidEmail(normalizedEmail) || password.isEmpty) {
      throw const AuthException('Email or password is incorrect.');
    }

    final database = await DatabaseHelper.instance.getDatabase();
    final rows = await database.query(
      'local_users',
      where: 'email = ?',
      whereArgs: [normalizedEmail],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const AuthException('Email or password is incorrect.');
    }

    final row = rows.first;
    final salt = base64Decode(row['passwordSalt']! as String);
    final expectedHash = base64Decode(row['passwordHash']! as String);
    final actualHash = await _derivePasswordHash(password, salt);
    if (!_constantTimeEquals(actualHash, expectedHash)) {
      throw const AuthException('Email or password is incorrect.');
    }

    final user = LocalUser.fromMap(row);
    await database.transaction((transaction) async {
      await transaction.delete('app_session');
      if (rememberMe) {
        await transaction.insert('app_session', {'id': 1, 'userId': user.id});
      }
    });
    return user;
  }

  Future<LocalUser?> getCurrentUser() async {
    final database = await DatabaseHelper.instance.getDatabase();
    final rows = await database.rawQuery('''
      SELECT local_users.id, local_users.fullName, local_users.email
      FROM app_session
      INNER JOIN local_users ON local_users.id = app_session.userId
      WHERE app_session.id = 1
      LIMIT 1
    ''');
    return rows.isEmpty ? null : LocalUser.fromMap(rows.first);
  }

  Future<void> logout() async {
    final database = await DatabaseHelper.instance.getDatabase();
    await database.delete('app_session');
  }

  Future<List<int>> _derivePasswordHash(String password, List<int> salt) async {
    final secretKey = await _passwordHasher.deriveKey(
      secretKey: SecretKey(utf8.encode(password)),
      nonce: salt,
    );
    return secretKey.extractBytes();
  }

  bool _constantTimeEquals(List<int> first, List<int> second) {
    if (first.length != second.length) {
      return false;
    }
    var difference = 0;
    for (var index = 0; index < first.length; index++) {
      difference |= first[index] ^ second[index];
    }
    return difference == 0;
  }

  bool _isValidEmail(String email) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
  }
}
