class SaleItem {
  const SaleItem({
    this.id,
    required this.saleId,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPriceCents,
    required this.subtotalCents,
  });

  final int? id;
  final int saleId;
  final int productId;
  final String productName;
  final int quantity;
  final int unitPriceCents;
  final int subtotalCents;

  double get unitPrice => unitPriceCents / 100;
  double get subtotal => subtotalCents / 100;

  factory SaleItem.fromMap(Map<String, Object?> map) {
    return SaleItem(
      id: map['id'] as int?,
      saleId: map['sale_id'] as int,
      productId: map['product_id'] as int,
      productName: map['product_name'] as String,
      quantity: map['quantity'] as int,
      unitPriceCents: map['unit_price_cents'] as int,
      subtotalCents: map['subtotal_cents'] as int,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'sale_id': saleId,
      'product_id': productId,
      'product_name': productName,
      'quantity': quantity,
      'unit_price_cents': unitPriceCents,
      'subtotal_cents': subtotalCents,
    };
  }
}
