class InventoryEntry {
  const InventoryEntry({
    this.id,
    required this.productId,
    required this.quantity,
    required this.previousStock,
    required this.newStock,
    required this.createdAt,
  });

  final int? id;
  final int productId;
  final int quantity;
  final int previousStock;
  final int newStock;
  final DateTime createdAt;

  factory InventoryEntry.fromMap(Map<String, Object?> map) {
    return InventoryEntry(
      id: map['id'] as int?,
      productId: map['product_id'] as int,
      quantity: map['quantity'] as int,
      previousStock: map['previous_stock'] as int,
      newStock: map['new_stock'] as int,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'product_id': productId,
      'quantity': quantity,
      'previous_stock': previousStock,
      'new_stock': newStock,
      'created_at': createdAt.toIso8601String(),
    };
  }

  InventoryEntry copyWith({
    int? id,
    int? productId,
    int? quantity,
    int? previousStock,
    int? newStock,
    DateTime? createdAt,
  }) {
    return InventoryEntry(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      quantity: quantity ?? this.quantity,
      previousStock: previousStock ?? this.previousStock,
      newStock: newStock ?? this.newStock,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
