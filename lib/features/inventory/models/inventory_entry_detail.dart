class InventoryEntryDetail {
  const InventoryEntryDetail({
    required this.id,
    required this.productId,
    required this.productName,
    required this.productBarcode,
    required this.quantity,
    required this.previousStock,
    required this.newStock,
    required this.createdAt,
  });

  final int id;
  final int productId;
  final String productName;
  final String productBarcode;
  final int quantity;
  final int previousStock;
  final int newStock;
  final DateTime createdAt;

  factory InventoryEntryDetail.fromMap(Map<String, Object?> map) {
    return InventoryEntryDetail(
      id: map['id'] as int,
      productId: map['product_id'] as int,
      productName: map['product_name'] as String,
      productBarcode: map['product_barcode'] as String,
      quantity: map['quantity'] as int,
      previousStock: map['previous_stock'] as int,
      newStock: map['new_stock'] as int,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
