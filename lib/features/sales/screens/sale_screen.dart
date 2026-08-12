import 'package:flutter/material.dart';

import '../../cash/models/cash_session.dart';
import '../../cash/screens/cash_screen.dart';
import '../../cash/services/cash_service.dart';
import '../../products/models/product.dart';
import '../../products/services/product_service.dart';
import '../models/sale_cart_item.dart';
import '../services/sale_service.dart';

class SaleScreen extends StatefulWidget {
  const SaleScreen({super.key});

  @override
  State<SaleScreen> createState() => _SaleScreenState();
}

class _SaleScreenState extends State<SaleScreen> {
  final _cashService = CashService();
  final _productService = ProductService();
  final _saleService = SaleService();

  final _barcodeController = TextEditingController();
  final _barcodeFocusNode = FocusNode();

  final List<SaleCartItem> _items = [];

  CashSession? _openSession;

  bool _isLoading = true;
  bool _isSearchingProduct = false;
  bool _isSaving = false;

  int get _totalCents {
    return _items.fold<int>(0, (total, item) => total + item.subtotalCents);
  }

  @override
  void initState() {
    super.initState();
    _loadOpenSession();
  }

  @override
  void dispose() {
    _barcodeController.dispose();
    _barcodeFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadOpenSession() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final session = await _cashService.getOpenSession();

      if (!mounted) {
        return;
      }

      setState(() {
        _openSession = session;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo consultar el estado de la caja.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _openCashScreen() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const CashScreen()),
    );

    if (!mounted) {
      return;
    }

    await _loadOpenSession();
    _barcodeFocusNode.requestFocus();
  }

  Future<void> _searchProduct() async {
    final barcode = _barcodeController.text.trim();

    if (barcode.isEmpty ||
        _isSearchingProduct ||
        _isSaving ||
        _openSession == null) {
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

      if (product.stock <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${product.name} no tiene existencias.')),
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

    final existingIndex = _items.indexWhere(
      (item) => item.product.id == product.id,
    );

    final quantityAlreadyAdded = existingIndex == -1
        ? 0
        : _items[existingIndex].quantity;

    final availableQuantity = product.stock - quantityAlreadyAdded;

    if (availableQuantity <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Ya agregaste toda la existencia disponible de ${product.name}.',
          ),
        ),
      );
      return;
    }

    final quantity = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(product.name),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Código: ${product.barcode}'),
                  const SizedBox(height: 4),
                  Text('Precio: ${_formatMoney(product.salePrice)}'),
                  const SizedBox(height: 4),
                  Text('Disponible para agregar: $availableQuantity'),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: quantityController,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Cantidad',
                      prefixIcon: Icon(Icons.numbers),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final parsedQuantity = int.tryParse(value?.trim() ?? '');

                      if (parsedQuantity == null || parsedQuantity <= 0) {
                        return 'Ingresa una cantidad mayor que cero.';
                      }

                      if (parsedQuantity > availableQuantity) {
                        return 'Solo hay $availableQuantity disponibles.';
                      }

                      return null;
                    },
                    onFieldSubmitted: (_) {
                      if (!(formKey.currentState?.validate() ?? false)) {
                        return;
                      }

                      Navigator.pop(
                        dialogContext,
                        int.parse(quantityController.text.trim()),
                      );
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

                Navigator.pop(
                  dialogContext,
                  int.parse(quantityController.text.trim()),
                );
              },
              child: const Text('Agregar'),
            ),
          ],
        );
      },
    );

    if (quantity == null || !mounted) {
      return;
    }

    _addOrUpdateItem(SaleCartItem(product: product, quantity: quantity));
  }

  void _addOrUpdateItem(SaleCartItem newItem) {
    final existingIndex = _items.indexWhere(
      (item) => item.product.id == newItem.product.id,
    );

    setState(() {
      if (existingIndex == -1) {
        _items.add(newItem);
      } else {
        final existingItem = _items[existingIndex];

        _items[existingIndex] = existingItem.copyWith(
          quantity: existingItem.quantity + newItem.quantity,
        );
      }
    });
  }

  void _removeItem(int index) {
    setState(() {
      _items.removeAt(index);
    });

    _barcodeFocusNode.requestFocus();
  }

  Future<void> _startPayment() async {
    final session = _openSession;

    if (session?.id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Abre una caja antes de registrar ventas.'),
        ),
      );
      return;
    }

    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Agrega al menos un producto.')),
      );
      return;
    }

    final amountReceivedCents = await _showPaymentDialog();

    if (amountReceivedCents == null || !mounted) {
      return;
    }

    await _registerSale(
      cashSessionId: session!.id!,
      amountReceivedCents: amountReceivedCents,
    );
  }

  Future<int?> _showPaymentDialog() async {
    final formKey = GlobalKey<FormState>();
    final amountController = TextEditingController(
      text: (_totalCents / 100).toStringAsFixed(2),
    );

    return showDialog<int>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final normalizedValue = amountController.text.trim().replaceAll(
              ',',
              '.',
            );

            final amountReceived = double.tryParse(normalizedValue) ?? 0;
            final amountReceivedCents = (amountReceived * 100).round();
            final changeCents = amountReceivedCents - _totalCents;

            return AlertDialog(
              title: const Text('Cobrar venta'),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Total'),
                        trailing: Text(
                          _formatMoneyFromCents(_totalCents),
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: amountController,
                        autofocus: true,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Efectivo recibido',
                          hintText: 'Ejemplo: 200.00',
                          prefixText: r'$ ',
                          prefixIcon: Icon(Icons.payments_outlined),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          final normalized = (value ?? '').trim().replaceAll(
                            ',',
                            '.',
                          );

                          final amount = double.tryParse(normalized);

                          if (amount == null || amount < 0) {
                            return 'Ingresa un monto válido.';
                          }

                          final cents = (amount * 100).round();

                          if (cents < _totalCents) {
                            return 'El efectivo recibido es insuficiente.';
                          }

                          return null;
                        },
                        onChanged: (_) {
                          setDialogState(() {});
                        },
                      ),
                      const SizedBox(height: 16),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.currency_exchange),
                        title: const Text('Cambio'),
                        trailing: Text(
                          _formatMoneyFromCents(
                            changeCents < 0 ? 0 : changeCents,
                          ),
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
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
                FilledButton.icon(
                  onPressed: () {
                    if (!(formKey.currentState?.validate() ?? false)) {
                      return;
                    }

                    final amount = double.parse(
                      amountController.text.trim().replaceAll(',', '.'),
                    );

                    Navigator.pop(dialogContext, (amount * 100).round());
                  },
                  icon: const Icon(Icons.check),
                  label: const Text('Confirmar venta'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _registerSale({
    required int cashSessionId,
    required int amountReceivedCents,
  }) async {
    setState(() {
      _isSaving = true;
    });

    try {
      final sale = await _saleService.registerSale(
        cashSessionId: cashSessionId,
        items: List.unmodifiable(_items),
        amountReceivedCents: amountReceivedCents,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _items.clear();
      });

      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            icon: const Icon(Icons.check_circle_outline, size: 48),
            title: const Text('Venta registrada'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Total: ${_formatMoneyFromCents(sale.totalCents)}'),
                const SizedBox(height: 8),
                Text(
                  'Recibido: '
                  '${_formatMoneyFromCents(sale.amountReceivedCents)}',
                ),
                const SizedBox(height: 8),
                Text(
                  'Cambio: ${_formatMoneyFromCents(sale.changeCents)}',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Aceptar'),
              ),
            ],
          );
        },
      );
    } on ArgumentError catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message.toString())));
    } on StateError catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message.toString())));

      await _loadOpenSession();
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo registrar la venta.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });

        _barcodeController.clear();
        _barcodeFocusNode.requestFocus();
      }
    }
  }

  String _formatMoney(double amount) {
    return '\$${amount.toStringAsFixed(2)}';
  }

  String _formatMoneyFromCents(int cents) {
    return '\$${(cents / 100).toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nueva venta'),
        actions: [
          IconButton(
            onPressed: _isLoading || _isSaving ? null : _loadOpenSession,
            tooltip: 'Actualizar caja',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _openSession == null
            ? _buildClosedCashView()
            : _buildSaleView(),
      ),
    );
  }

  Widget _buildClosedCashView() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.point_of_sale_outlined, size: 64),
                const SizedBox(height: 16),
                Text(
                  'La caja está cerrada',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Debes abrir la caja antes de registrar una venta.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _openCashScreen,
                  icon: const Icon(Icons.lock_open_outlined),
                  label: const Text('Ir a Caja'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSaleView() {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.point_of_sale)),
                  title: const Text('Caja abierta'),
                  subtitle: Text(
                    'Efectivo inicial: '
                    '${_formatMoneyFromCents(_openSession!.openingAmountCents)}',
                  ),
                  trailing: const Icon(Icons.check_circle, color: Colors.green),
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
                            child: CircularProgressIndicator(strokeWidth: 2),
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
                        '${_formatMoneyFromCents(item.unitPriceCents)}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _formatMoneyFromCents(item.subtotalCents),
                            style: const TextStyle(fontWeight: FontWeight.bold),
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
                    const Text('Total de la venta'),
                    Text(
                      _formatMoneyFromCents(_totalCents),
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: _isSaving ? null : _startPayment,
                icon: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.payments_outlined),
                label: Text(_isSaving ? 'Cobrando...' : 'Cobrar'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
