import 'package:flutter/material.dart';

import '../../products/models/product.dart';
import '../../products/services/product_service.dart';
import '../models/purchase_cart_item.dart';
import '../models/supplier.dart';
import '../services/purchase_service.dart';
import 'suppliers_screen.dart';

class PurchaseFormScreen extends StatefulWidget {
  const PurchaseFormScreen({super.key});

  @override
  State<PurchaseFormScreen> createState() => _PurchaseFormScreenState();
}

class _PurchaseFormScreenState extends State<PurchaseFormScreen> {
  final _productService = ProductService();
  final _purchaseService = PurchaseService();

  final _barcodeController = TextEditingController();
  final _barcodeFocusNode = FocusNode();

  Supplier? _selectedSupplier;
  final List<PurchaseCartItem> _items = [];

  bool _isSearchingProduct = false;
  bool _isSaving = false;

  double get _total {
    return _items.fold(0, (total, item) => total + item.subtotal);
  }

  @override
  void dispose() {
    _barcodeController.dispose();
    _barcodeFocusNode.dispose();
    super.dispose();
  }

  Future<void> _selectSupplier() async {
    final supplier = await Navigator.push<Supplier>(
      context,
      MaterialPageRoute(builder: (context) => const SuppliersScreen()),
    );

    if (supplier == null || !mounted) {
      return;
    }

    setState(() {
      _selectedSupplier = supplier;
    });

    _barcodeFocusNode.requestFocus();
  }

  Future<void> _searchProduct() async {
    final barcode = _barcodeController.text.trim();

    if (barcode.isEmpty || _isSearchingProduct || _isSaving) {
      return;
    }

    setState(() {
      _isSearchingProduct = true;
    });

    try {
      final product = await _productService.getProductByBarcode(barcode);

      if (!mounted) {
        return;
      }

      if (product == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se encontró un producto activo con ese código.'),
          ),
        );
        return;
      }

      await _showProductDialog(product);
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo buscar el producto.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSearchingProduct = false;
        });

        _barcodeController.clear();
        _barcodeFocusNode.requestFocus();
      }
    }
  }

  Future<void> _showProductDialog(Product product) async {
    final formKey = GlobalKey<FormState>();
    final quantityController = TextEditingController(text: '1');
    final unitCostController = TextEditingController();

    final item = await showDialog<PurchaseCartItem>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(product.name),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Código: ${product.barcode}'),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: quantityController,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Cantidad recibida',
                      prefixIcon: Icon(Icons.numbers),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final quantity = int.tryParse(value?.trim() ?? '');

                      if (quantity == null || quantity <= 0) {
                        return 'Ingresa una cantidad mayor que cero.';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: unitCostController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Costo unitario',
                      hintText: 'Ejemplo: 12.50',
                      prefixText: r'$ ',
                      prefixIcon: Icon(Icons.attach_money),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final normalizedValue = (value ?? '').trim().replaceAll(
                        ',',
                        '.',
                      );
                      final unitCost = double.tryParse(normalizedValue);

                      if (unitCost == null || unitCost < 0) {
                        return 'Ingresa un costo válido.';
                      }

                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                if (!(formKey.currentState?.validate() ?? false)) {
                  return;
                }

                final quantity = int.parse(quantityController.text.trim());
                final unitCost = double.parse(
                  unitCostController.text.trim().replaceAll(',', '.'),
                );

                Navigator.pop(
                  dialogContext,
                  PurchaseCartItem(
                    product: product,
                    quantity: quantity,
                    unitCost: unitCost,
                  ),
                );
              },
              child: const Text('Agregar'),
            ),
          ],
        );
      },
    );

    if (item == null || !mounted) {
      return;
    }

    _addOrUpdateItem(item);
  }

  void _addOrUpdateItem(PurchaseCartItem newItem) {
    final productId = newItem.product.id;
    final existingIndex = _items.indexWhere(
      (item) => item.product.id == productId,
    );

    setState(() {
      if (existingIndex == -1) {
        _items.add(newItem);
      } else {
        final existingItem = _items[existingIndex];

        _items[existingIndex] = existingItem.copyWith(
          quantity: existingItem.quantity + newItem.quantity,
          unitCost: newItem.unitCost,
        );
      }
    });
  }

  void _removeItem(int index) {
    setState(() {
      _items.removeAt(index);
    });
  }

  Future<void> _registerPurchase() async {
    final supplier = _selectedSupplier;

    if (supplier?.id == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Selecciona un proveedor.')));
      return;
    }

    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Agrega al menos un producto.')),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Registrar compra'),
          content: Text(
            'Se registrará la compra por ${_formatMoney(_total)} '
            'y se actualizarán las existencias.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Confirmar'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      await _purchaseService.registerPurchase(
        supplierId: supplier!.id!,
        items: List.unmodifiable(_items),
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _selectedSupplier = null;
        _items.clear();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Compra registrada y existencias actualizadas.'),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo registrar la compra.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });

        _barcodeFocusNode.requestFocus();
      }
    }
  }

  String _formatMoney(double amount) {
    return '\$${amount.toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nueva compra')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.local_shipping_outlined),
                      ),
                      title: Text(
                        _selectedSupplier?.name ?? 'Seleccionar proveedor',
                      ),
                      subtitle: Text(
                        _selectedSupplier == null
                            ? 'Elige o registra un proveedor'
                            : 'Proveedor seleccionado',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _isSaving ? null : _selectSupplier,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _barcodeController,
                    focusNode: _barcodeFocusNode,
                    autofocus: true,
                    enabled: !_isSaving,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      labelText: 'Código de barras',
                      hintText: 'Escanea o escribe el código',
                      prefixIcon: const Icon(Icons.qr_code_scanner),
                      border: const OutlineInputBorder(),
                      suffixIcon: _isSearchingProduct
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            )
                          : IconButton(
                              onPressed: _searchProduct,
                              tooltip: 'Buscar producto',
                              icon: const Icon(Icons.search),
                            ),
                    ),
                    onSubmitted: (_) => _searchProduct(),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Productos (${_items.length})',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  if (_items.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Icon(Icons.shopping_cart_outlined, size: 48),
                            SizedBox(height: 8),
                            Text(
                              'Todavía no has agregado productos.',
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ...List.generate(_items.length, (index) {
                      final item = _items[index];

                      return Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          title: Text(
                            item.product.name,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            '${item.quantity} × '
                            '${_formatMoney(item.unitCost)}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _formatMoney(item.subtotal),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              IconButton(
                                onPressed: _isSaving
                                    ? null
                                    : () => _removeItem(index),
                                tooltip: 'Quitar producto',
                                icon: const Icon(Icons.delete_outline),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                boxShadow: const [
                  BoxShadow(
                    blurRadius: 8,
                    color: Colors.black12,
                    offset: Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Total de la compra'),
                        Text(
                          _formatMoney(_total),
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: _isSaving ? null : _registerPurchase,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(_isSaving ? 'Guardando...' : 'Registrar'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
