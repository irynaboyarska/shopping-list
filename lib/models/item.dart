class Item {
  final int? id;
  final int listId;
  final String name;
  final int plannedQty;
  final int boughtQty;
  final bool isBought;
  final double? price;

  Item({
    this.id,
    required this.listId,
    required this.name,
    this.plannedQty = 1,
    this.boughtQty = 0,
    this.isBought = false,
    this.price,
  });

  Item copyWith({
    int? id,
    int? listId,
    String? name,
    int? plannedQty,
    int? boughtQty,
    bool? isBought,
    double? price,
  }) => Item(
    id: id ?? this.id,
    listId: listId ?? this.listId,
    name: name ?? this.name,
    plannedQty: plannedQty ?? this.plannedQty,
    boughtQty: boughtQty ?? this.boughtQty,
    isBought: isBought ?? this.isBought,
    price: price ?? this.price,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'list_id': listId,
    'name': name,
    'planned_qty': plannedQty,
    'bought_qty': boughtQty,
    'is_bought': isBought ? 1 : 0,
    'price': price,
  };

  factory Item.fromMap(Map<String, dynamic> map) => Item(
    id: map['id'] as int,
    listId: map['list_id'] as int,
    name: map['name'] as String,
    plannedQty: map['planned_qty'] as int,
    boughtQty: map['bought_qty'] as int,
    isBought: (map['is_bought'] as int) == 1,
    price: (map['price'] as num?)?.toDouble(),
  );
}
