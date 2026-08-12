import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'inventory_entry_history_screen.dart';
import '../../products/models/product.dart';
import '../../products/services/product_service.dart';
import '../services/inventory_service.dart';

class InventoryEntryScreen extends StatefulWidget {
  const InventoryEntryScreen({super.key});

  @override
  State<InventoryEntryScreen> createState() => _InventoryEntryScreenState();
}

class _InventoryEntryScreenState extends State<InventoryEntryScreen> {
  final _productService = ProductService();
  final _inventoryService = InventoryService();

  final _scannerController = TextEditingController();
  final _quantityController = TextEditingController(text: '1');

  final _scannerFocusNode = FocusNode();
  final _quantityFocusNode = FocusNode();

  Product? _selectedProduct;
  bool _isSearching = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _scannerController.dispose();
    _quantityController.dispose();
    _scannerFocusNode.dispose();
    _quantityFocusNode.dispose();
    super.dispose();
  }

  Future<void> _searchProduct(String value) async {
    final barcode = value.trim();

    _scannerController.clear();

    if (barcode.isEmpty || _isSearching || _isSaving) {
      return;
    }

    setState(() {
      _isSearching = true;
      _selectedProduct = null;
    });

    try {
      final product = await _productService.getProductByBarcode(barcode);

      if (!mounted) {
        return;
      }

      if (product == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'No existe un producto activo con el código $barcode.',
            ),
          ),
        );

        _scannerFocusNode.requestFocus();
        return;
      }

      setState(() {
        _selectedProduct = product;
        _quantityController.text = '1';
      });

      _quantityFocusNode.requestFocus();
      _quantityController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _quantityController.text.length,
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo buscar el producto.')),
      );

      _scannerFocusNode.requestFocus();
    } finally {
      if (mounted) {
        setState(() {
          _isSearching = false;
        });
      }
    }
  }

  Future<void> _registerEntry() async {
    final product = _selectedProduct;
    final productId = product?.id;
    final quantity = int.tryParse(_quantityController.text.trim());

    if (product == null || productId == null || _isSaving) {
      return;
    }

    if (quantity == null || quantity <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ingresa una cantidad mayor que cero.')),
      );
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isSaving = true;
    });

    try {
      final entry = await _inventoryService.registerEntry(
        productId: productId,
        quantity: quantity,
      );

      final updatedProduct = await _productService.getProductById(productId);

      if (!mounted) {
        return;
      }

      setState(() {
        _selectedProduct = updatedProduct;
        _quantityController.text = '1';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Entrada registrada: +${entry.quantity} unidades. '
            'Nueva existencia: ${entry.newStock}.',
          ),
        ),
      );

      _scannerFocusNode.requestFocus();
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo registrar la entrada de mercancía.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  void _clearProduct() {
    setState(() {
      _selectedProduct = null;
      _quantityController.text = '1';
    });

    _scannerFocusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final product = _selectedProduct;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Entrada de mercancía'),
        actions: [
          IconButton(
            tooltip: 'Historial de entradas',
            icon: const Icon(Icons.history),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const InventoryEntryHistoryScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Escanea el producto',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            const Text(
              'Utiliza el lector de códigos de barras para localizar '
              'el producto que estás recibiendo.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _scannerController,
              focusNode: _scannerFocusNode,
              autofocus: true,
              keyboardType: TextInputType.none,
              textInputAction: TextInputAction.done,
              enabled: !_isSearching && !_isSaving,
              decoration: InputDecoration(
                labelText: 'Código de barras',
                hintText: 'Escanea un producto',
                prefixIcon: const Icon(Icons.barcode_reader),
                suffixIcon: _isSearching
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : null,
                border: const OutlineInputBorder(),
              ),
              onSubmitted: _searchProduct,
            ),
            const SizedBox(height: 24),
            if (product == null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(
                        Icons.inventory_2_outlined,
                        size: 56,
                        color: Theme.of(context).colorScheme.outline,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Escanea un producto para registrar su entrada.',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const CircleAvatar(
                            child: Icon(Icons.inventory_2_outlined),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  product.name,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 4),
                                Text('Código: ${product.barcode}'),
                                Text('Existencia actual: ${product.stock}'),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Quitar producto',
                            onPressed: _isSaving ? null : _clearProduct,
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: _quantityController,
                        focusNode: _quantityFocusNode,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        enabled: !_isSaving,
                        decoration: const InputDecoration(
                          labelText: 'Cantidad recibida',
                          hintText: '1',
                          prefixIcon: Icon(Icons.add_box_outlined),
                          border: OutlineInputBorder(),
                        ),
                        onFieldSubmitted: (_) => _registerEntry(),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _isSaving ? null : _registerEntry,
                          icon: _isSaving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.save),
                          label: Text(
                            _isSaving ? 'Registrando...' : 'Registrar entrada',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
