import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/item.dart';
import '../models/price_record.dart';
import '../services/items_service.dart';

class PriceHistoryScreen extends StatefulWidget {
  final Item item;

  const PriceHistoryScreen({super.key, required this.item});

  @override
  State<PriceHistoryScreen> createState() => _PriceHistoryScreenState();
}

class _PriceHistoryScreenState extends State<PriceHistoryScreen> {
  late final Future<List<PriceRecord>> _future;
  final _dateFormat = DateFormat('dd.MM.yyyy HH:mm');

  @override
  void initState() {
    super.initState();
    _future = ItemsService.instance.getPriceHistory(widget.item.id!);
  }

  String _money(double value) => value.toStringAsFixed(2);

  Widget _buildSummary(List<PriceRecord> records) {
    final prices = records.map((r) => r.price).toList();
    final current = records.first.price;
    final first = records.last.price;
    final min = prices.reduce((a, b) => a < b ? a : b);
    final max = prices.reduce((a, b) => a > b ? a : b);

    String totalChange = 'без змін';
    if (records.length > 1 && first != 0) {
      final percent = (current - first) / first * 100;
      final sign = percent > 0 ? '+' : '';
      totalChange = '$sign${percent.toStringAsFixed(1)}% від першої ціни';
    }

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Поточна ціна: ${_money(current)} грн',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text('Мінімальна: ${_money(min)} грн'),
            Text('Максимальна: ${_money(max)} грн'),
            const SizedBox(height: 8),
            Text('Загальна зміна: $totalChange'),
          ],
        ),
      ),
    );
  }

  Widget _buildRecord(List<PriceRecord> records, int index) {
    final record = records[index];
    final hasPrevious = index + 1 < records.length;
    final diff = hasPrevious ? record.price - records[index + 1].price : null;

    Widget leading;
    String subtitle;
    if (diff == null) {
      leading = const Icon(Icons.fiber_new_outlined);
      subtitle = 'Початкова ціна';
    } else if (diff > 0) {
      leading = const Icon(Icons.arrow_upward, color: Colors.red);
      subtitle = 'Подорожчало на ${_money(diff)} грн';
    } else if (diff < 0) {
      leading = const Icon(Icons.arrow_downward, color: Colors.green);
      subtitle = 'Подешевшало на ${_money(-diff)} грн';
    } else {
      leading = const Icon(Icons.remove);
      subtitle = 'Без змін';
    }

    return ListTile(
      leading: leading,
      title: Text('${_money(record.price)} грн'),
      subtitle: Text(subtitle),
      trailing: Text(_dateFormat.format(record.changedAt)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Історія цін: ${widget.item.name}')),
      body: FutureBuilder<List<PriceRecord>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Помилка: ${snapshot.error}'));
          }
          final records = snapshot.data ?? [];
          if (records.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Історії цін поки немає.\nВкажи ціну в редагуванні товару.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView(
            children: [
              _buildSummary(records),
              for (var i = 0; i < records.length; i++) _buildRecord(records, i),
            ],
          );
        },
      ),
    );
  }
}
