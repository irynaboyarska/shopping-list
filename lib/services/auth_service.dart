import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/database_helper.dart';
import '../models/user.dart';

class AuthException implements Exception {
  final String message;
  AuthException(this.message);

  @override
  String toString() => message;
}

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  static const _sessionKey = 'current_user_id';

  String _hash(String email, String password) {
    final bytes = utf8.encode('${email.toLowerCase()}:$password');
    return sha256.convert(bytes).toString();
  }

  Future<User> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final db = await DatabaseHelper.instance.database;
    final normalized = email.trim().toLowerCase();

    final existing = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [normalized],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      throw AuthException('Користувач із таким email уже існує');
    }

    final user = User(
      name: name.trim(),
      email: normalized,
      passwordHash: _hash(normalized, password),
    );
    final id = await db.insert('users', user.toMap());
    await _saveSession(id);

    return User(
      id: id,
      name: user.name,
      email: user.email,
      passwordHash: user.passwordHash,
    );
  }

  Future<User> login({required String email, required String password}) async {
    final db = await DatabaseHelper.instance.database;
    final normalized = email.trim().toLowerCase();

    final rows = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [normalized],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw AuthException('Невірний email або пароль');
    }

    final user = User.fromMap(rows.first);
    if (user.passwordHash != _hash(normalized, password)) {
      throw AuthException('Невірний email або пароль');
    }

    await _saveSession(user.id!);
    return user;
  }

  Future<User?> currentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getInt(_sessionKey);
    if (id == null) return null;

    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) {
      await logout();
      return null;
    }
    return User.fromMap(rows.first);
  }

  Future<void> deleteAccount({
    required int userId,
    required String password,
  }) async {
    final db = await DatabaseHelper.instance.database;

    final rows = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw AuthException('Користувача не знайдено');
    }

    final user = User.fromMap(rows.first);
    if (user.passwordHash != _hash(user.email, password)) {
      throw AuthException('Невірний пароль');
    }

    await db.transaction((txn) async {
      await txn.rawDelete(
        '''
        DELETE FROM price_history WHERE item_id IN (
          SELECT i.id FROM items i
          JOIN shopping_lists l ON l.id = i.list_id
          WHERE l.user_id = ?
        )
      ''',
        [userId],
      );
      await txn.rawDelete(
        '''
        DELETE FROM items WHERE list_id IN (
          SELECT id FROM shopping_lists WHERE user_id = ?
        )
      ''',
        [userId],
      );
      await txn.delete(
        'shopping_lists',
        where: 'user_id = ?',
        whereArgs: [userId],
      );
      await txn.delete('users', where: 'id = ?', whereArgs: [userId]);
    });

    await logout();
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }

  Future<void> _saveSession(int userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_sessionKey, userId);
  }
}
