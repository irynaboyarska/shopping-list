class ShoppingList {
  final int? id;
  final int userId;
  final String title;
  final DateTime createdAt;

  ShoppingList({
    this.id,
    required this.userId,
    required this.title,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
    'id': id,
    'user_id': userId,
    'title': title,
    'created_at': createdAt.toIso8601String(),
  };

  factory ShoppingList.fromMap(Map<String, dynamic> map) => ShoppingList(
    id: map['id'] as int,
    userId: map['user_id'] as int,
    title: map['title'] as String,
    createdAt: DateTime.parse(map['created_at'] as String),
  );
}
