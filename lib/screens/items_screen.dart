import 'package:flutter/material.dart';

import '../models/item.dart';
import '../models/shopping_list.dart';
import '../services/items_service.dart';
import 'item_form_screen.dart';
import 'price_history_screen.dart';

class ItemsScreen extends StatefulWidget {
  final ShoppingList list;

  const ItemsScreen({super.key, required this.list});

  @override
  State<ItemsScreen> createState() => _ItemsScreenState();
}

class _ItemsScreenState extends State<ItemsScreen> {
  List<Item> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final items = await ItemsService.instance.getItems(widget.list.id!);
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _openForm([Item? item]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ItemFormScreen(listId: widget.list.id!, item: item),
      ),
    );
    if (saved == true) await _load();
  }

  Future<void> _toggle(Item item, bool value) async {
    await ItemsService.instance.setBought(item, value);
    await _load();
  }

  Future<void> _delete(Item item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Видалити товар?'),
        content: Text('Товар "${item.name}" буде видалено.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Скасувати'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Видалити'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ItemsService.instance.deleteItem(item.id!);
    await _load();
  }

  void _openHistory(Item item) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => PriceHistoryScreen(item: item)));
  }

  String _money(double value) => value.toStringAsFixed(2);

  Widget _buildSummary() {
    final total = _items.length;
    final bought = _items.where((i) => i.isBought).length;
    final progress = total == 0 ? 0.0 : bought / total;

    double planSum = 0;
    double factSum = 0;
    for (final i in _items) {
      if (i.price != null) {
        planSum += i.price! * i.plannedQty;
        factSum += i.price! * i.boughtQty;
      }
    }

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Куплено $bought з $total'),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: progress),
            if (planSum > 0) ...[
              const SizedBox(height: 12),
              Text('Сума за планом: ${_money(planSum)} грн'),
              Text('Сума фактично: ${_money(factSum)} грн'),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildItem(Item item) {
    final partial = item.boughtQty > 0 && !item.isBought;
    final lines = <String>[
      'План: ${item.plannedQty}  ·  Факт: ${item.boughtQty}'
          '${partial ? ' (не все)' : ''}',
      if (item.price != null) 'Ціна: ${_money(item.price!)} грн',
    ];

    return ListTile(
      leading: Checkbox(
        value: item.isBought,
        onChanged: (value) => _toggle(item, value ?? false),
      ),
      title: Text(
        item.name,
        style: item.isBought
            ? const TextStyle(decoration: TextDecoration.lineThrough)
            : null,
      ),
      subtitle: Text(lines.join('\n')),
      isThreeLine: lines.length > 1,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (item.price != null)
            IconButton(
              icon: const Icon(Icons.show_chart),
              tooltip: 'Історія цін',
              onPressed: () => _openHistory(item),
            ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Видалити',
            onPressed: () => _delete(item),
          ),
        ],
      ),
      onTap: () => _openForm(item),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.list.title)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Додати товар'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(child: Text('Помилка: $_error'))
          : ListView(
              padding: const EdgeInsets.only(bottom: 88),
              children: [
                _buildSummary(),
                if (_items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(
                      child: Text(
                        'Товарів поки немає.\nНатисни "Додати товар".',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else
                  ..._items.map(_buildItem),
              ],
            ),
    );
  }
}
