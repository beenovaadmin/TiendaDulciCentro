import 'sale.dart';

class SaleDetailItem {
  const SaleDetailItem({
    required this.id,
    required this.saleId,
    required this.productId,
    required this.productName,
    required this.productBarcode,
    required this.quantity,
    required this.unitPriceCents,
    required this.subtotalCents,
  });

  final int id;
  final int saleId;
  final int productId;
  final String productName;
  final String productBarcode;
  final int quantity;
  final int unitPriceCents;
  final int subtotalCents;

  double get unitPrice => unitPriceCents / 100;
  double get subtotal => subtotalCents / 100;

  factory SaleDetailItem.fromMap(Map<String, Object?> map) {
    return SaleDetailItem(
      id: map['id'] as int,
      saleId: map['sale_id'] as int,
      productId: map['product_id'] as int,
      productName: map['product_name'] as String,
      productBarcode: map['product_barcode'] as String,
      quantity: map['quantity'] as int,
      unitPriceCents: map['unit_price_cents'] as int,
      subtotalCents: map['subtotal_cents'] as int,
    );
  }
}

class SaleDetail {
  const SaleDetail({required this.sale, required this.items});

  final Sale sale;
  final List<SaleDetailItem> items;

  int get totalUnits {
    return items.fold<int>(0, (total, item) => total + item.quantity);
  }
}
