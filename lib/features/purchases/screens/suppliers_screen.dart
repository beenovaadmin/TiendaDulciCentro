import 'package:flutter/material.dart';

import '../models/supplier.dart';
import '../services/supplier_service.dart';

class SuppliersScreen extends StatefulWidget {
  const SuppliersScreen({super.key});

  @override
  State<SuppliersScreen> createState() => _SuppliersScreenState();
}

class _SuppliersScreenState extends State<SuppliersScreen> {
  final _supplierService = SupplierService();

  List<Supplier> _suppliers = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadSuppliers();
  }

  Future<void> _loadSuppliers() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final suppliers = await _supplierService.getSuppliers();

      if (!mounted) {
        return;
      }

      setState(() {
        _suppliers = suppliers;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _errorMessage = 'No se pudieron cargar los proveedores.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _showCreateSupplierDialog() async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    bool isSaving = false;

    final createdSupplier = await showDialog<Supplier>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> saveSupplier() async {
              if (!(formKey.currentState?.validate() ?? false) || isSaving) {
                return;
              }

              setDialogState(() {
                isSaving = true;
              });

              try {
                final supplier = await _supplierService.createSupplier(
                  nameController.text,
                );

                if (!dialogContext.mounted) {
                  return;
                }

                Navigator.pop(dialogContext, supplier);
              } catch (error) {
                if (!dialogContext.mounted) {
                  return;
                }

                setDialogState(() {
                  isSaving = false;
                });

                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'No se pudo registrar el proveedor. '
                      'Verifica que el nombre no esté repetido.',
                    ),
                  ),
                );
              }
            }

            return AlertDialog(
              title: const Text('Nuevo proveedor'),
              content: Form(
                key: formKey,
                child: TextFormField(
                  controller: nameController,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  enabled: !isSaving,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del proveedor',
                    hintText: 'Ejemplo: Distribuidora del Centro',
                    prefixIcon: Icon(Icons.local_shipping_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Ingresa el nombre del proveedor.';
                    }

                    return null;
                  },
                  onFieldSubmitted: (_) => saveSupplier(),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: isSaving ? null : saveSupplier,
                  child: isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );

    if (createdSupplier == null || !mounted) {
      return;
    }

    await _loadSuppliers();

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Proveedor "${createdSupplier.name}" registrado correctamente.',
        ),
      ),
    );
  }

  void _selectSupplier(Supplier supplier) {
    Navigator.pop(context, supplier);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Proveedores'),
        actions: [
          IconButton(
            onPressed: _isLoading ? null : _loadSuppliers,
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreateSupplierDialog,
        icon: const Icon(Icons.add),
        label: const Text('Nuevo proveedor'),
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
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
              const Icon(Icons.error_outline, size: 56),
              const SizedBox(height: 12),
              Text(_errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _loadSuppliers,
                icon: const Icon(Icons.refresh),
                label: const Text('Intentar nuevamente'),
              ),
            ],
          ),
        ),
      );
    }

    if (_suppliers.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadSuppliers,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          children: [
            SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.55,
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.local_shipping_outlined, size: 64),
                  SizedBox(height: 12),
                  Text(
                    'Todavía no hay proveedores registrados.',
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Presiona “Nuevo proveedor” para agregar el primero.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadSuppliers,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
        itemCount: _suppliers.length,
        separatorBuilder: (context, index) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final supplier = _suppliers[index];

          return Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              leading: const CircleAvatar(
                child: Icon(Icons.local_shipping_outlined),
              ),
              title: Text(
                supplier.name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: const Text('Presiona para seleccionar'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _selectSupplier(supplier),
            ),
          );
        },
      ),
    );
  }
}
