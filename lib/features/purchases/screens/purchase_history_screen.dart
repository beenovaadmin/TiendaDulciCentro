import 'package:flutter/material.dart';

import '../models/purchase_detail.dart';
import '../services/purchase_service.dart';

class PurchaseHistoryScreen extends StatefulWidget {
  const PurchaseHistoryScreen({super.key});

  @override
  State<PurchaseHistoryScreen> createState() => _PurchaseHistoryScreenState();
}

class _PurchaseHistoryScreenState extends State<PurchaseHistoryScreen> {
  final _purchaseService = PurchaseService();

  List<PurchaseHistoryItem> _purchases = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPurchases();
  }

  Future<void> _loadPurchases() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final purchases = await _purchaseService.getPurchaseHistory();

      if (!mounted) {
        return;
      }

      setState(() {
        _purchases = purchases;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo cargar el historial de compras.'),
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

  Future<void> _showPurchaseDetail(PurchaseHistoryItem historyItem) async {
    final purchaseId = historyItem.purchase.id;

    if (purchaseId == null) {
      return;
    }

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return const AlertDialog(
          content: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 20),
              Text('Consultando compra...'),
            ],
          ),
        );
      },
    );

    try {
      final detail = await _purchaseService.getPurchaseDetail(purchaseId);

      if (!mounted) {
        return;
      }

      Navigator.pop(context);

      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return _PurchaseDetailDialog(
            detail: detail,
            formatMoney: _formatMoney,
            formatDateTime: _formatDateTime,
          );
        },
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo consultar el detalle de la compra.'),
        ),
      );
    }
  }

  String _formatMoney(int cents) {
    return '\$${(cents / 100).toStringAsFixed(2)}';
  }

  String _formatDateTime(DateTime dateTime) {
    final localDateTime = dateTime.toLocal();
    final day = localDateTime.day.toString().padLeft(2, '0');
    final month = localDateTime.month.toString().padLeft(2, '0');
    final year = localDateTime.year;
    final hour = localDateTime.hour.toString().padLeft(2, '0');
    final minute = localDateTime.minute.toString().padLeft(2, '0');

    return '$day/$month/$year $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historial de compras'),
        actions: [
          IconButton(
            onPressed: _isLoading ? null : _loadPurchases,
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _purchases.isEmpty
            ? _EmptyPurchaseHistory(onRefresh: _loadPurchases)
            : RefreshIndicator(
                onRefresh: _loadPurchases,
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _purchases.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final historyItem = _purchases[index];
                    final purchase = historyItem.purchase;

                    return Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        leading: CircleAvatar(
                          child: Text(purchase.id?.toString() ?? '-'),
                        ),
                        title: Text(
                          'Compra #${purchase.id ?? '-'}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '${historyItem.supplierName}\n'
                          '${_formatDateTime(purchase.purchasedAt)}',
                        ),
                        isThreeLine: true,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _formatMoney(purchase.totalCents),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                        onTap: () => _showPurchaseDetail(historyItem),
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }
}

class _EmptyPurchaseHistory extends StatelessWidget {
  const _EmptyPurchaseHistory({required this.onRefresh});

  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.inventory_2_outlined, size: 72),
            const SizedBox(height: 16),
            Text(
              'No hay compras registradas',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Las entradas de mercancía aparecerán en este historial.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh),
              label: const Text('Actualizar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PurchaseDetailDialog extends StatelessWidget {
  const _PurchaseDetailDialog({
    required this.detail,
    required this.formatMoney,
    required this.formatDateTime,
  });

  final PurchaseDetail detail;
  final String Function(int cents) formatMoney;
  final String Function(DateTime dateTime) formatDateTime;

  @override
  Widget build(BuildContext context) {
    final purchase = detail.purchase;

    return AlertDialog(
      title: Text('Compra #${purchase.id ?? '-'}'),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DetailRow(label: 'Proveedor', value: detail.supplierName),
              _DetailRow(
                label: 'Fecha',
                value: formatDateTime(purchase.purchasedAt),
              ),
              _DetailRow(
                label: 'Unidades recibidas',
                value: '${detail.totalUnits}',
              ),
              _DetailRow(
                label: 'Total',
                value: formatMoney(purchase.totalCents),
                emphasize: true,
              ),
              const Divider(height: 32),
              Text(
                'Detalle de productos',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...detail.items.map(
                (item) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text(
                      item.productName,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      'Código: ${item.productBarcode}\n'
                      '${item.quantity} × '
                      '${formatMoney(item.unitCostCents)}',
                    ),
                    isThreeLine: true,
                    trailing: Text(
                      formatMoney(item.subtotalCents),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cerrar'),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 16),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontWeight: emphasize ? FontWeight.bold : FontWeight.normal,
                fontSize: emphasize ? 18 : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
