import '../../products/models/product.dart';

class SaleCartItem {
  const SaleCartItem({required this.product, required this.quantity});

  final Product product;
  final int quantity;

  int get unitPriceCents => (product.salePrice * 100).round();

  int get subtotalCents => quantity * unitPriceCents;

  double get unitPrice => unitPriceCents / 100;

  double get subtotal => subtotalCents / 100;

  SaleCartItem copyWith({Product? product, int? quantity}) {
    return SaleCartItem(
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
    );
  }
}
