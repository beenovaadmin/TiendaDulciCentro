import 'purchase.dart';

class PurchaseHistoryItem {
  const PurchaseHistoryItem({
    required this.purchase,
    required this.supplierName,
  });

  final Purchase purchase;
  final String supplierName;

  factory PurchaseHistoryItem.fromMap(Map<String, Object?> map) {
    return PurchaseHistoryItem(
      purchase: Purchase.fromMap(map),
      supplierName: map['supplier_name'] as String,
    );
  }
}

class PurchaseDetailItem {
  const PurchaseDetailItem({
    required this.id,
    required this.purchaseId,
    required this.productId,
    required this.productName,
    required this.productBarcode,
    required this.quantity,
    required this.unitCostCents,
    required this.subtotalCents,
  });

  final int id;
  final int purchaseId;
  final int productId;
  final String productName;
  final String productBarcode;
  final int quantity;
  final int unitCostCents;
  final int subtotalCents;

  double get unitCost => unitCostCents / 100;
  double get subtotal => subtotalCents / 100;

  factory PurchaseDetailItem.fromMap(Map<String, Object?> map) {
    return PurchaseDetailItem(
      id: map['id'] as int,
      purchaseId: map['purchase_id'] as int,
      productId: map['product_id'] as int,
      productName: map['product_name'] as String,
      productBarcode: map['product_barcode'] as String,
      quantity: map['quantity'] as int,
      unitCostCents: map['unit_cost_cents'] as int,
      subtotalCents: map['subtotal_cents'] as int,
    );
  }
}

class PurchaseDetail {
  const PurchaseDetail({
    required this.purchase,
    required this.supplierName,
    required this.items,
  });

  final Purchase purchase;
  final String supplierName;
  final List<PurchaseDetailItem> items;

  int get totalUnits {
    return items.fold<int>(0, (total, item) => total + item.quantity);
  }
}
