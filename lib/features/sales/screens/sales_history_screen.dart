import 'package:flutter/material.dart';

import '../models/sale.dart';
import '../models/sale_detail.dart';
import '../services/sale_service.dart';

class SalesHistoryScreen extends StatefulWidget {
  const SalesHistoryScreen({super.key});

  @override
  State<SalesHistoryScreen> createState() => _SalesHistoryScreenState();
}

class _SalesHistoryScreenState extends State<SalesHistoryScreen> {
  final _saleService = SaleService();

  List<Sale> _sales = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSales();
  }

  Future<void> _loadSales() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final sales = await _saleService.getSalesHistory();

      if (!mounted) {
        return;
      }

      setState(() {
        _sales = sales;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo cargar el historial de ventas.'),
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

  Future<void> _showSaleDetail(Sale sale) async {
    final saleId = sale.id;

    if (saleId == null) {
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
              Text('Consultando venta...'),
            ],
          ),
        );
      },
    );

    try {
      final detail = await _saleService.getSaleDetail(saleId);

      if (!mounted) {
        return;
      }

      Navigator.pop(context);

      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return _SaleDetailDialog(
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
          content: Text('No se pudo consultar el detalle de la venta.'),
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
        title: const Text('Historial de ventas'),
        actions: [
          IconButton(
            onPressed: _isLoading ? null : _loadSales,
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _sales.isEmpty
            ? _EmptySalesHistory(onRefresh: _loadSales)
            : RefreshIndicator(
                onRefresh: _loadSales,
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _sales.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final sale = _sales[index];

                    return Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        leading: CircleAvatar(
                          child: Text(sale.id?.toString() ?? '-'),
                        ),
                        title: Text(
                          'Venta #${sale.id ?? '-'}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(_formatDateTime(sale.soldAt)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _formatMoney(sale.totalCents),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                        onTap: () => _showSaleDetail(sale),
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }
}

class _EmptySalesHistory extends StatelessWidget {
  const _EmptySalesHistory({required this.onRefresh});

  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.receipt_long_outlined, size: 72),
            const SizedBox(height: 16),
            Text(
              'No hay ventas registradas',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Las ventas realizadas aparecerán en este historial.',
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

class _SaleDetailDialog extends StatelessWidget {
  const _SaleDetailDialog({
    required this.detail,
    required this.formatMoney,
    required this.formatDateTime,
  });

  final SaleDetail detail;
  final String Function(int cents) formatMoney;
  final String Function(DateTime dateTime) formatDateTime;

  @override
  Widget build(BuildContext context) {
    final sale = detail.sale;

    return AlertDialog(
      title: Text('Venta #${sale.id ?? '-'}'),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DetailRow(label: 'Fecha', value: formatDateTime(sale.soldAt)),
              _DetailRow(label: 'Productos', value: '${detail.totalUnits}'),
              _DetailRow(
                label: 'Total',
                value: formatMoney(sale.totalCents),
                emphasize: true,
              ),
              _DetailRow(
                label: 'Efectivo recibido',
                value: formatMoney(sale.amountReceivedCents),
              ),
              _DetailRow(label: 'Cambio', value: formatMoney(sale.changeCents)),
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
                      '${formatMoney(item.unitPriceCents)}',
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
          Text(
            value,
            style: TextStyle(
              fontWeight: emphasize ? FontWeight.bold : FontWeight.normal,
              fontSize: emphasize ? 18 : null,
            ),
          ),
        ],
      ),
    );
  }
}
