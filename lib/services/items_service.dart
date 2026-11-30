import '../database/database_helper.dart';
import '../models/item.dart';
import '../models/price_record.dart';

class ItemsService {
  ItemsService._();
  static final ItemsService instance = ItemsService._();

  Future<List<Item>> getItems(int listId) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      'items',
      where: 'list_id = ?',
      whereArgs: [listId],
      orderBy: 'is_bought ASC, id DESC',
    );
    return rows.map(Item.fromMap).toList();
  }

  Future<void> addItem(Item item) async {
    final db = await DatabaseHelper.instance.database;
    await db.transaction((txn) async {
      final map = item.toMap()..remove('id');
      final id = await txn.insert('items', map);
      if (item.price != null) {
        final record = PriceRecord(itemId: id, price: item.price!);
        await txn.insert('price_history', record.toMap()..remove('id'));
      }
    });
  }

  Future<void> updateItem(Item item) async {
    final db = await DatabaseHelper.instance.database;
    await db.transaction((txn) async {
      final old = await txn.query(
        'items',
        columns: ['price'],
        where: 'id = ?',
        whereArgs: [item.id],
        limit: 1,
      );
      final oldPrice = old.isEmpty
          ? null
          : (old.first['price'] as num?)?.toDouble();

      await txn.update(
        'items',
        item.toMap()..remove('id'),
        where: 'id = ?',
        whereArgs: [item.id],
      );

      if (item.price != null && item.price != oldPrice) {
        final record = PriceRecord(itemId: item.id!, price: item.price!);
        await txn.insert('price_history', record.toMap()..remove('id'));
      }
    });
  }

  Future<void> setBought(Item item, bool bought) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'items',
      {'is_bought': bought ? 1 : 0, 'bought_qty': bought ? item.plannedQty : 0},
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  Future<List<PriceRecord>> getPriceHistory(int itemId) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      'price_history',
      where: 'item_id = ?',
      whereArgs: [itemId],
      orderBy: 'changed_at DESC, id DESC',
    );
    return rows.map(PriceRecord.fromMap).toList();
  }

  Future<void> deleteItem(int itemId) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete('items', where: 'id = ?', whereArgs: [itemId]);
  }
}
