class PriceRecord {
  final int? id;
  final int itemId;
  final double price;
  final DateTime changedAt;

  PriceRecord({
    this.id,
    required this.itemId,
    required this.price,
    DateTime? changedAt,
  }) : changedAt = changedAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
    'id': id,
    'item_id': itemId,
    'price': price,
    'changed_at': changedAt.toIso8601String(),
  };

  factory PriceRecord.fromMap(Map<String, dynamic> map) => PriceRecord(
    id: map['id'] as int,
    itemId: map['item_id'] as int,
    price: (map['price'] as num).toDouble(),
    changedAt: DateTime.parse(map['changed_at'] as String),
  );
}
