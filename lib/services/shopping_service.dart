import '../database/database_helper.dart';
import '../models/shopping_list.dart';

class ListSummary {
  final ShoppingList list;
  final int totalItems;
  final int boughtItems;

  ListSummary({
    required this.list,
    required this.totalItems,
    required this.boughtItems,
  });
}

class ShoppingService {
  ShoppingService._();
  static final ShoppingService instance = ShoppingService._();

  Future<List<ListSummary>> getLists(int userId) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.rawQuery(
      '''
      SELECT l.id, l.user_id, l.title, l.created_at,
             COUNT(i.id) AS total_items,
             COALESCE(SUM(i.is_bought), 0) AS bought_items
      FROM shopping_lists l
      LEFT JOIN items i ON i.list_id = l.id
      WHERE l.user_id = ?
      GROUP BY l.id
      ORDER BY l.created_at DESC
    ''',
      [userId],
    );

    return rows
        .map(
          (r) => ListSummary(
            list: ShoppingList.fromMap(r),
            totalItems: (r['total_items'] as num).toInt(),
            boughtItems: (r['bought_items'] as num).toInt(),
          ),
        )
        .toList();
  }

  Future<void> createList(int userId, String title) async {
    final db = await DatabaseHelper.instance.database;
    final list = ShoppingList(userId: userId, title: title.trim());
    await db.insert('shopping_lists', list.toMap()..remove('id'));
  }

  Future<void> renameList(int listId, String title) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'shopping_lists',
      {'title': title.trim()},
      where: 'id = ?',
      whereArgs: [listId],
    );
  }

  Future<void> deleteList(int listId) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete('shopping_lists', where: 'id = ?', whereArgs: [listId]);
  }
}
