import 'package:flutter/material.dart';

import '../models/cash_session.dart';
import '../models/cash_summary.dart';
import '../services/cash_service.dart';

class CashScreen extends StatefulWidget {
  const CashScreen({super.key});

  @override
  State<CashScreen> createState() => _CashScreenState();
}

class _CashScreenState extends State<CashScreen> {
  final _cashService = CashService();

  CashSession? _openSession;
  CashSummary? _cashSummary;

  bool _isLoading = true;
  bool _isOpening = false;
  bool _isClosing = false;

  @override
  void initState() {
    super.initState();
    _loadCashInformation();
  }

  Future<void> _loadCashInformation() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final session = await _cashService.getOpenSession();
      CashSummary? summary;

      if (session?.id != null) {
        summary = await _cashService.getCashSummary(session!.id!);
      }

      if (!mounted) {
        return;
      }

      setState(() {
        _openSession = session;
        _cashSummary = summary;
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

  Future<void> _showOpenCashDialog() async {
    final formKey = GlobalKey<FormState>();
    final amountController = TextEditingController(text: '0.00');

    final openingAmountCents = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Abrir caja'),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: amountController,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Efectivo inicial',
                hintText: 'Ejemplo: 500.00',
                prefixText: r'$ ',
                prefixIcon: Icon(Icons.payments_outlined),
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final normalizedValue = (value ?? '').trim().replaceAll(
                  ',',
                  '.',
                );

                final amount = double.tryParse(normalizedValue);

                if (amount == null || amount < 0) {
                  return 'Ingresa un monto válido.';
                }

                return null;
              },
              onFieldSubmitted: (_) {
                if (!(formKey.currentState?.validate() ?? false)) {
                  return;
                }

                final amount = double.parse(
                  amountController.text.trim().replaceAll(',', '.'),
                );

                Navigator.pop(dialogContext, (amount * 100).round());
              },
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

                final amount = double.parse(
                  amountController.text.trim().replaceAll(',', '.'),
                );

                Navigator.pop(dialogContext, (amount * 100).round());
              },
              child: const Text('Abrir caja'),
            ),
          ],
        );
      },
    );

    if (openingAmountCents == null || !mounted) {
      return;
    }

    await _openCash(openingAmountCents);
  }

  Future<void> _openCash(int openingAmountCents) async {
    setState(() {
      _isOpening = true;
    });

    try {
      await _cashService.openCashSession(
        openingAmountCents: openingAmountCents,
      );

      if (!mounted) {
        return;
      }

      await _loadCashInformation();

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Caja abierta correctamente.')),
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

      await _loadCashInformation();
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir la caja.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isOpening = false;
        });
      }
    }
  }

  Future<void> _showCloseCashDialog() async {
    final session = _openSession;
    final summary = _cashSummary;

    if (session?.id == null || summary == null) {
      return;
    }

    final formKey = GlobalKey<FormState>();
    final amountController = TextEditingController(
      text: (summary.expectedAmountCents / 100).toStringAsFixed(2),
    );

    final closingAmountCents = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final normalizedValue = amountController.text.trim().replaceAll(
              ',',
              '.',
            );

            final amount = double.tryParse(normalizedValue) ?? 0;
            final countedCents = (amount * 100).round();
            final differenceCents = countedCents - summary.expectedAmountCents;

            return AlertDialog(
              title: const Text('Cerrar caja'),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _SummaryRow(
                        label: 'Efectivo inicial',
                        value: _formatMoney(summary.openingAmountCents),
                      ),
                      _SummaryRow(
                        label: 'Total vendido',
                        value: _formatMoney(summary.totalSalesCents),
                      ),
                      _SummaryRow(
                        label: 'Efectivo esperado',
                        value: _formatMoney(summary.expectedAmountCents),
                        emphasize: true,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: amountController,
                        autofocus: true,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Efectivo contado',
                          hintText: 'Ejemplo: 850.00',
                          prefixText: r'$ ',
                          prefixIcon: Icon(Icons.calculate_outlined),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          final normalized = (value ?? '').trim().replaceAll(
                            ',',
                            '.',
                          );

                          final parsedAmount = double.tryParse(normalized);

                          if (parsedAmount == null || parsedAmount < 0) {
                            return 'Ingresa un monto válido.';
                          }

                          return null;
                        },
                        onChanged: (_) {
                          setDialogState(() {});
                        },
                      ),
                      const SizedBox(height: 16),
                      _DifferenceCard(
                        differenceCents: differenceCents,
                        formatMoney: _formatMoney,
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

                    final parsedAmount = double.parse(
                      amountController.text.trim().replaceAll(',', '.'),
                    );

                    Navigator.pop(dialogContext, (parsedAmount * 100).round());
                  },
                  icon: const Icon(Icons.lock_outline),
                  label: const Text('Cerrar caja'),
                ),
              ],
            );
          },
        );
      },
    );

    if (closingAmountCents == null || !mounted) {
      return;
    }

    await _closeCash(
      cashSessionId: session!.id!,
      closingAmountCents: closingAmountCents,
    );
  }

  Future<void> _closeCash({
    required int cashSessionId,
    required int closingAmountCents,
  }) async {
    setState(() {
      _isClosing = true;
    });

    try {
      final closedSession = await _cashService.closeCashSession(
        cashSessionId: cashSessionId,
        closingAmountCents: closingAmountCents,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _openSession = null;
        _cashSummary = null;
      });

      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          final differenceCents = closedSession.differenceCents ?? 0;

          return AlertDialog(
            icon: const Icon(Icons.check_circle_outline, size: 48),
            title: const Text('Caja cerrada'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _SummaryRow(
                  label: 'Efectivo esperado',
                  value: _formatMoney(closedSession.expectedAmountCents ?? 0),
                ),
                _SummaryRow(
                  label: 'Efectivo contado',
                  value: _formatMoney(closedSession.closingAmountCents ?? 0),
                ),
                const Divider(),
                _DifferenceCard(
                  differenceCents: differenceCents,
                  formatMoney: _formatMoney,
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

      await _loadCashInformation();
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo cerrar la caja.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isClosing = false;
        });
      }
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
    final isBusy = _isLoading || _isOpening || _isClosing;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Caja'),
        actions: [
          IconButton(
            onPressed: isBusy ? null : _loadCashInformation,
            tooltip: 'Actualizar',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_openSession == null)
                    _ClosedCashCard(
                      isOpening: _isOpening,
                      onOpen: _showOpenCashDialog,
                    )
                  else
                    _OpenCashCard(
                      session: _openSession!,
                      summary: _cashSummary,
                      isClosing: _isClosing,
                      formatMoney: _formatMoney,
                      formatDateTime: _formatDateTime,
                      onClose: _showCloseCashDialog,
                    ),
                ],
              ),
      ),
    );
  }
}

class _ClosedCashCard extends StatelessWidget {
  const _ClosedCashCard({required this.isOpening, required this.onOpen});

  final bool isOpening;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(Icons.point_of_sale_outlined, size: 64),
            const SizedBox(height: 16),
            Text(
              'La caja está cerrada',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Abre una caja antes de comenzar a registrar ventas.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: isOpening ? null : onOpen,
              icon: isOpening
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.lock_open_outlined),
              label: Text(isOpening ? 'Abriendo...' : 'Abrir caja'),
            ),
          ],
        ),
      ),
    );
  }
}

class _OpenCashCard extends StatelessWidget {
  const _OpenCashCard({
    required this.session,
    required this.summary,
    required this.isClosing,
    required this.formatMoney,
    required this.formatDateTime,
    required this.onClose,
  });

  final CashSession session;
  final CashSummary? summary;
  final bool isClosing;
  final String Function(int cents) formatMoney;
  final String Function(DateTime dateTime) formatDateTime;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: colorScheme.primaryContainer,
              child: Icon(
                Icons.point_of_sale,
                size: 34,
                color: colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Caja abierta',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            ListTile(
              leading: const Icon(Icons.payments_outlined),
              title: const Text('Efectivo inicial'),
              trailing: Text(
                formatMoney(session.openingAmountCents),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.receipt_long_outlined),
              title: const Text('Ventas realizadas'),
              trailing: Text(
                '${summary?.salesCount ?? 0}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.shopping_cart_checkout),
              title: const Text('Total vendido'),
              trailing: Text(
                formatMoney(summary?.totalSalesCents ?? 0),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.account_balance_wallet_outlined),
              title: const Text('Efectivo esperado'),
              trailing: Text(
                formatMoney(
                  summary?.expectedAmountCents ?? session.openingAmountCents,
                ),
                style: TextStyle(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.schedule),
              title: const Text('Fecha de apertura'),
              trailing: Text(formatDateTime(session.openedAt)),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: isClosing || summary == null ? null : onClose,
                icon: isClosing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.lock_outline),
                label: Text(isClosing ? 'Cerrando...' : 'Cerrar caja'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      trailing: Text(
        value,
        style: TextStyle(
          fontWeight: emphasize ? FontWeight.bold : FontWeight.normal,
          fontSize: emphasize ? 18 : null,
        ),
      ),
    );
  }
}

class _DifferenceCard extends StatelessWidget {
  const _DifferenceCard({
    required this.differenceCents,
    required this.formatMoney,
  });

  final int differenceCents;
  final String Function(int cents) formatMoney;

  @override
  Widget build(BuildContext context) {
    late final String title;
    late final Color color;
    late final IconData icon;

    if (differenceCents > 0) {
      title = 'Sobrante';
      color = Colors.green;
      icon = Icons.trending_up;
    } else if (differenceCents < 0) {
      title = 'Faltante';
      color = Colors.red;
      icon = Icons.trending_down;
    } else {
      title = 'Caja exacta';
      color = Colors.blue;
      icon = Icons.check_circle_outline;
    }

    return Card(
      color: color.withValues(alpha: 0.12),
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(title),
        trailing: Text(
          formatMoney(differenceCents.abs()),
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
    );
  }
}
