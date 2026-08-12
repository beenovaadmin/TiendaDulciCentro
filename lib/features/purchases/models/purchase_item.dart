class PurchaseItem {
  const PurchaseItem({
    this.id,
    required this.purchaseId,
    required this.productId,
    required this.quantity,
    required this.unitCostCents,
    required this.subtotalCents,
  });

  final int? id;
  final int purchaseId;
  final int productId;
  final int quantity;
  final int unitCostCents;
  final int subtotalCents;

  double get unitCost => unitCostCents / 100;
  double get subtotal => subtotalCents / 100;

  factory PurchaseItem.fromMap(Map<String, Object?> map) {
    return PurchaseItem(
      id: map['id'] as int?,
      purchaseId: map['purchase_id'] as int,
      productId: map['product_id'] as int,
      quantity: map['quantity'] as int,
      unitCostCents: map['unit_cost_cents'] as int,
      subtotalCents: map['subtotal_cents'] as int,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'purchase_id': purchaseId,
      'product_id': productId,
      'quantity': quantity,
      'unit_cost_cents': unitCostCents,
      'subtotal_cents': subtotalCents,
    };
  }

  PurchaseItem copyWith({
    int? id,
    int? purchaseId,
    int? productId,
    int? quantity,
    int? unitCostCents,
    int? subtotalCents,
  }) {
    return PurchaseItem(
      id: id ?? this.id,
      purchaseId: purchaseId ?? this.purchaseId,
      productId: productId ?? this.productId,
      quantity: quantity ?? this.quantity,
      unitCostCents: unitCostCents ?? this.unitCostCents,
      subtotalCents: subtotalCents ?? this.subtotalCents,
    );
  }
}
