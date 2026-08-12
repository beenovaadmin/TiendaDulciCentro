import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'product_form_screen.dart';
import '../models/product.dart';
import '../services/product_service.dart';

class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key, required this.product});

  final Product product;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final _productService = ProductService();

  final _currencyFormat = NumberFormat.currency(locale: 'es_MX', symbol: r'$');

  late Product _product;
  @override
  void initState() {
    super.initState();
    _product = widget.product;
  }

  bool _isDeactivating = false;
  Future<void> _editProduct() async {
    final productUpdated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ProductFormScreen(product: _product)),
    );

    if (productUpdated != true || !mounted) {
      return;
    }

    final productId = _product.id;

    if (productId == null) {
      return;
    }

    final updatedProduct = await _productService.getProductById(productId);

    if (updatedProduct == null || !mounted) {
      return;
    }

    setState(() {
      _product = updatedProduct;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Producto actualizado correctamente.')),
    );
  }

  Future<void> _deactivateProduct() async {
    final productId = _product.id;

    if (productId == null || _isDeactivating) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Desactivar producto'),
          content: Text(
            '¿Deseas desactivar "${_product.name}"?\n\n'
            'El producto dejará de aparecer en el inventario y no podrá '
            'usarse en nuevas ventas. Su historial no se eliminará.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Desactivar'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    setState(() {
      _isDeactivating = true;
    });

    try {
      final affectedRows = await _productService.deactivateProduct(productId);

      if (!mounted) {
        return;
      }

      if (affectedRows == 0) {
        throw Exception('No se encontró el producto.');
      }

      Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo desactivar el producto.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isDeactivating = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final product = _product;

    return Scaffold(
      appBar: AppBar(title: const Text('Detalle del producto')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const CircleAvatar(
                      radius: 36,
                      child: Icon(Icons.inventory_2_outlined, size: 36),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      product.name,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _currencyFormat.format(product.salePrice),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.qr_code),
                    title: const Text('Código de barras'),
                    subtitle: Text(product.barcode),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.numbers),
                    title: const Text('Existencia'),
                    subtitle: Text('${product.stock} piezas'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.sell_outlined),
                    title: const Text('Precio de venta'),
                    subtitle: Text(_currencyFormat.format(product.salePrice)),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.check_circle_outline),
                    title: const Text('Estado'),
                    subtitle: Text(
                      product.isActive
                          ? 'Producto activo'
                          : 'Producto inactivo',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _editProduct,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Editar producto'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _isDeactivating ? null : _deactivateProduct,
              icon: _isDeactivating
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.block),
              label: Text(
                _isDeactivating ? 'Desactivando...' : 'Desactivar producto',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
