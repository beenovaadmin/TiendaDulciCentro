import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/product.dart';
import '../services/product_service.dart';

class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key, this.product, this.initialBarcode});

  final Product? product;
  final String? initialBarcode;

  bool get isEditing => product != null;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _productService = ProductService();

  final _barcodeController = TextEditingController();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController();

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    final product = widget.product;

    if (product == null) {
      _barcodeController.text = widget.initialBarcode?.trim() ?? '';
      _stockController.text = '0';
      return;
    }

    _barcodeController.text = product.barcode;
    _nameController.text = product.name;
    _priceController.text = product.salePrice.toStringAsFixed(2);
    _stockController.text = product.stock.toString();
  }

  @override
  void dispose() {
    _barcodeController.dispose();
    _nameController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate() || _isSaving) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isSaving = true;
    });

    try {
      final price = double.parse(
        _priceController.text.trim().replaceAll(',', '.'),
      );

      final now = DateTime.now();
      final existingProduct = widget.product;

      if (existingProduct == null) {
        final product = Product(
          barcode: _barcodeController.text.trim(),
          name: _nameController.text.trim(),
          salePriceCents: (price * 100).round(),
          stock: int.parse(_stockController.text.trim()),
          createdAt: now,
          updatedAt: now,
        );

        await _productService.createProduct(product);
      } else {
        final updatedProduct = existingProduct.copyWith(
          name: _nameController.text.trim(),
          salePriceCents: (price * 100).round(),
          stock: int.parse(_stockController.text.trim()),
          updatedAt: now,
        );

        final affectedRows = await _productService.updateProduct(
          updatedProduct,
        );

        if (affectedRows == 0) {
          throw Exception('No se encontró el producto.');
        }
      }

      if (!mounted) {
        return;
      }

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) {
        return;
      }

      final message = error.toString().contains('UNIQUE constraint failed')
          ? 'Ya existe un producto con ese código.'
          : widget.isEditing
          ? 'No se pudo actualizar el producto.'
          : 'No se pudo guardar el producto. Inténtalo nuevamente.';

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEditing ? 'Editar producto' : 'Registrar producto',
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _barcodeController,
                autofocus: !widget.isEditing,
                readOnly: widget.isEditing,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: 'Código de barras',
                  hintText: 'Escanea o escribe el código',
                  prefixIcon: const Icon(Icons.qr_code_scanner),
                  suffixIcon: widget.isEditing
                      ? const Icon(Icons.lock_outline)
                      : null,
                  helperText: widget.isEditing
                      ? 'El código no puede modificarse.'
                      : null,
                  border: const OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Ingresa el código del producto.';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Nombre',
                  hintText: 'Ejemplo: Coca-Cola 600 ml',
                  prefixIcon: Icon(Icons.inventory_2_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Ingresa el nombre del producto.';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _priceController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(
                    RegExp(r'^\d*[.,]?\d{0,2}'),
                  ),
                ],
                decoration: const InputDecoration(
                  labelText: 'Precio de venta',
                  hintText: '0.00',
                  prefixText: r'$ ',
                  prefixIcon: Icon(Icons.attach_money),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final price = double.tryParse(
                    (value ?? '').trim().replaceAll(',', '.'),
                  );

                  if (price == null || price <= 0) {
                    return 'Ingresa un precio mayor que cero.';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _stockController,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Existencia',
                  hintText: '0',
                  prefixIcon: Icon(Icons.numbers),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final stock = int.tryParse((value ?? '').trim());

                  if (stock == null || stock < 0) {
                    return 'Ingresa una existencia válida.';
                  }

                  return null;
                },
                onFieldSubmitted: (_) => _saveProduct(),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _isSaving ? null : _saveProduct,
                icon: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save),
                label: Text(
                  _isSaving
                      ? 'Guardando...'
                      : widget.isEditing
                      ? 'Guardar cambios'
                      : 'Guardar producto',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
