import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'product_detail_screen.dart';
import '../models/product.dart';
import '../services/product_service.dart';
import 'product_form_screen.dart';
import '../../inventory/screens/inventory_entry_screen.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _productService = ProductService();
  final _searchController = TextEditingController();
  final _scannerController = TextEditingController();
  final _scannerFocusNode = FocusNode();

  String _searchQuery = '';
  final _currencyFormat = NumberFormat.currency(locale: 'es_MX', symbol: r'$');

  List<Product> _products = [];
  bool _isLoading = true;
  String? _errorMessage;
  List<Product> get _filteredProducts {
    final query = _searchQuery.trim().toLowerCase();

    if (query.isEmpty) {
      return _products;
    }

    return _products.where((product) {
      final name = product.name.toLowerCase();
      final barcode = product.barcode.toLowerCase();

      return name.contains(query) || barcode.contains(query);
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scannerController.dispose();
    _scannerFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final products = await _productService.getProducts();

      if (!mounted) {
        return;
      }

      setState(() {
        _products = products;
      });
    } catch (error, stackTrace) {
      debugPrint('ERROR AL CARGAR PRODUCTOS: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) {
        return;
      }

      setState(() {
        _errorMessage = 'No se pudieron cargar los productos.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _openProductForm({String? initialBarcode}) async {
    final productCreated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ProductFormScreen(initialBarcode: initialBarcode),
      ),
    );

    if (productCreated == true) {
      await _loadProducts();

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Producto registrado correctamente.')),
      );
    }

    if (mounted) {
      _scannerFocusNode.requestFocus();
    }
  }

  Future<void> _openProductDetail(Product product) async {
    final productDeactivated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ProductDetailScreen(product: product)),
    );

    if (productDeactivated == true) {
      await _loadProducts();

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Producto desactivado correctamente.')),
      );
    }
  }

  Future<void> _processScannedBarcode(String value) async {
    final barcode = value.trim();

    _scannerController.clear();

    if (barcode.isEmpty) {
      return;
    }

    Product? foundProduct;

    for (final product in _products) {
      if (product.barcode == barcode) {
        foundProduct = product;
        break;
      }
    }

    if (foundProduct != null) {
      await _openProductDetail(foundProduct);
    } else {
      if (!mounted) {
        return;
      }

      final shouldRegister = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Producto no registrado'),
            content: Text(
              'No existe un producto con el código:\n\n'
              '$barcode\n\n'
              '¿Deseas registrarlo?',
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
                child: const Text('Registrar'),
              ),
            ],
          );
        },
      );

      if (shouldRegister == true && mounted) {
        await _openProductForm(initialBarcode: barcode);
      }
    }

    if (mounted) {
      _scannerFocusNode.requestFocus();
    }
  }

  Future<void> _openInventoryEntry() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const InventoryEntryScreen()),
    );

    if (!mounted) {
      return;
    }

    await _loadProducts();
    _scannerFocusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Productos'),
        actions: [
          IconButton(
            onPressed: _openInventoryEntry,
            tooltip: 'Entrada de mercancía',
            icon: const Icon(Icons.move_to_inbox_outlined),
          ),
          IconButton(
            onPressed: _loadProducts,
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openProductForm,
        icon: const Icon(Icons.add),
        label: const Text('Nuevo producto'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
              child: TextField(
                controller: _scannerController,
                focusNode: _scannerFocusNode,
                autofocus: true,
                keyboardType: TextInputType.none,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Lector de código de barras',
                  hintText: 'Escanea un producto',
                  prefixIcon: Icon(Icons.barcode_reader),
                  border: OutlineInputBorder(),
                ),
                onSubmitted: _processScannedBarcode,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
              child: TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  labelText: 'Buscar producto',
                  hintText: 'Nombre o código de barras',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchQuery.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Limpiar búsqueda',
                          onPressed: () {
                            _searchController.clear();

                            setState(() {
                              _searchQuery = '';
                            });
                          },
                          icon: const Icon(Icons.close),
                        ),
                  border: const OutlineInputBorder(),
                ),
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
              ),
            ),
            Expanded(child: _buildContent()),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48),
              const SizedBox(height: 12),
              Text(_errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _loadProducts,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    if (_products.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.inventory_2_outlined, size: 64),
              const SizedBox(height: 16),
              Text(
                'Todavía no hay productos',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              const Text(
                'Registra el primer producto para comenzar a controlar el inventario.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _openProductForm,
                icon: const Icon(Icons.add),
                label: const Text('Registrar producto'),
              ),
            ],
          ),
        ),
      );
    }
    final filteredProducts = _filteredProducts;

    if (filteredProducts.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.search_off, size: 64),
              const SizedBox(height: 16),
              Text(
                'No se encontraron productos',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              const Text(
                'Intenta buscar con otro nombre o código de barras.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadProducts,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
        itemCount: filteredProducts.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final product = filteredProducts[index];

          return Card(
            child: ListTile(
              onTap: () => _openProductDetail(product),
              leading: const CircleAvatar(
                child: Icon(Icons.inventory_2_outlined),
              ),
              title: Text(product.name),
              subtitle: Text(
                'Código: ${product.barcode}\n'
                'Existencia: ${product.stock}',
              ),
              isThreeLine: true,
              trailing: Text(
                _currencyFormat.format(product.salePrice),
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
          );
        },
      ),
    );
  }
}
