import '../../../core/database/database_helper.dart';
import '../models/sale.dart';
import '../models/sale_cart_item.dart';
import '../models/sale_detail.dart';

class SaleService {
  SaleService({DatabaseHelper? databaseHelper})
    : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _databaseHelper;

  Future<Sale> registerSale({
    required int cashSessionId,
    required List<SaleCartItem> items,
    required int amountReceivedCents,
  }) async {
    if (items.isEmpty) {
      throw ArgumentError('Agrega al menos un producto a la venta.');
    }

    final totalCents = items.fold<int>(
      0,
      (total, item) => total + item.subtotalCents,
    );

    if (amountReceivedCents < totalCents) {
      throw ArgumentError('El efectivo recibido es insuficiente.');
    }

    final database = await _databaseHelper.database;

    return database.transaction((transaction) async {
      final sessions = await transaction.query(
        'cash_sessions',
        columns: ['id'],
        where: 'id = ? AND status = ?',
        whereArgs: [cashSessionId, 'open'],
        limit: 1,
      );

      if (sessions.isEmpty) {
        throw StateError('La caja ya no está abierta.');
      }

      for (final item in items) {
        final productId = item.product.id;

        if (productId == null) {
          throw StateError(
            'El producto ${item.product.name} no está guardado.',
          );
        }

        if (item.quantity <= 0) {
          throw ArgumentError(
            'La cantidad de ${item.product.name} no es válida.',
          );
        }

        final products = await transaction.query(
          'products',
          columns: ['stock', 'is_active'],
          where: 'id = ?',
          whereArgs: [productId],
          limit: 1,
        );

        if (products.isEmpty) {
          throw StateError('El producto ${item.product.name} ya no existe.');
        }

        final currentStock = products.first['stock'] as int;
        final isActive = products.first['is_active'] as int;

        if (isActive != 1) {
          throw StateError('El producto ${item.product.name} está inactivo.');
        }

        if (currentStock < item.quantity) {
          throw StateError(
            'Existencia insuficiente de ${item.product.name}. '
            'Disponible: $currentStock.',
          );
        }
      }

      final soldAt = DateTime.now();
      final changeCents = amountReceivedCents - totalCents;

      final sale = Sale(
        cashSessionId: cashSessionId,
        subtotalCents: totalCents,
        totalCents: totalCents,
        amountReceivedCents: amountReceivedCents,
        changeCents: changeCents,
        soldAt: soldAt,
      );

      final saleId = await transaction.insert('sales', sale.toMap());

      for (final item in items) {
        final productId = item.product.id!;

        await transaction.insert('sale_items', {
          'sale_id': saleId,
          'product_id': productId,
          'product_name': item.product.name,
          'quantity': item.quantity,
          'unit_price_cents': item.unitPriceCents,
          'subtotal_cents': item.subtotalCents,
        });

        final updatedRows = await transaction.rawUpdate(
          '''
          UPDATE products
          SET stock = stock - ?,
              updated_at = ?
          WHERE id = ?
            AND stock >= ?
            AND is_active = 1
          ''',
          [item.quantity, soldAt.toIso8601String(), productId, item.quantity],
        );

        if (updatedRows != 1) {
          throw StateError(
            'No se pudo actualizar la existencia de '
            '${item.product.name}.',
          );
        }
      }

      return sale.copyWith(id: saleId);
    });
  }

  Future<List<Sale>> getSalesHistory() async {
    final database = await _databaseHelper.database;

    final maps = await database.query(
      'sales',
      orderBy: 'sold_at DESC, id DESC',
    );

    return maps.map(Sale.fromMap).toList();
  }

  Future<SaleDetail> getSaleDetail(int saleId) async {
    final database = await _databaseHelper.database;

    final saleMaps = await database.query(
      'sales',
      where: 'id = ?',
      whereArgs: [saleId],
      limit: 1,
    );

    if (saleMaps.isEmpty) {
      throw StateError('No se encontró la venta.');
    }

    final itemMaps = await database.rawQuery(
      '''
      SELECT
        si.id,
        si.sale_id,
        si.product_id,
        si.product_name,
        COALESCE(p.barcode, 'Sin código') AS product_barcode,
        si.quantity,
        si.unit_price_cents,
        si.subtotal_cents
      FROM sale_items si
      LEFT JOIN products p
        ON p.id = si.product_id
      WHERE si.sale_id = ?
      ORDER BY si.id ASC
      ''',
      [saleId],
    );

    return SaleDetail(
      sale: Sale.fromMap(saleMaps.first),
      items: itemMaps.map(SaleDetailItem.fromMap).toList(),
    );
  }
}
