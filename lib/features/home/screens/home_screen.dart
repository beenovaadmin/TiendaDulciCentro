import 'package:flutter/material.dart';

import '../../cash/screens/cash_screen.dart';
import '../../products/screens/products_screen.dart';
import '../../purchases/screens/purchase_form_screen.dart';
import '../../sales/screens/sale_screen.dart';
import '../../sales/screens/sales_history_screen.dart';
import '../../purchases/screens/purchase_history_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _openScreen(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tienda Dulci Centro'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Menú principal',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              'Selecciona la operación que deseas realizar.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),
            _MenuCard(
              icon: Icons.inventory_2_outlined,
              title: 'Productos',
              description: 'Registrar, consultar y administrar productos.',
              onTap: () => _openScreen(context, const ProductsScreen()),
            ),
            const SizedBox(height: 12),
            _MenuCard(
              icon: Icons.local_shipping_outlined,
              title: 'Nueva compra',
              description: 'Recibir mercancía y aumentar las existencias.',
              onTap: () => _openScreen(context, const PurchaseFormScreen()),
            ),
            const SizedBox(height: 12),
            _MenuCard(
              icon: Icons.history_outlined,
              title: 'Historial de compras',
              description: 'Consultar entradas de mercancía y sus proveedores.',
              onTap: () => _openScreen(context, const PurchaseHistoryScreen()),
            ),
            const SizedBox(height: 12),
            _MenuCard(
              icon: Icons.shopping_cart_checkout,
              title: 'Nueva venta',
              description: 'Escanear productos, cobrar y calcular el cambio.',
              onTap: () => _openScreen(context, const SaleScreen()),
            ),
            const SizedBox(height: 12),
            _MenuCard(
              icon: Icons.receipt_long_outlined,
              title: 'Historial de ventas',
              description: 'Consultar ventas y los productos vendidos.',
              onTap: () => _openScreen(context, const SalesHistoryScreen()),
            ),
            const SizedBox(height: 12),
            _MenuCard(
              icon: Icons.point_of_sale_outlined,
              title: 'Caja',
              description: 'Abrir, consultar y cerrar la caja.',
              onTap: () => _openScreen(context, const CashScreen()),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  icon,
                  color: colorScheme.onPrimaryContainer,
                  size: 30,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(description),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
