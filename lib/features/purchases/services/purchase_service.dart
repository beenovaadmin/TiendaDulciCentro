import '../../../core/database/database_helper.dart';
import '../models/purchase.dart';
import '../models/purchase_cart_item.dart';
import '../models/purchase_detail.dart';
import '../models/purchase_item.dart';

class PurchaseService {
  PurchaseService({DatabaseHelper? databaseHelper})
    : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _databaseHelper;

  Future<Purchase> registerPurchase({
    required int supplierId,
    required List<PurchaseCartItem> items,
  }) async {
    if (items.isEmpty) {
      throw ArgumentError('La compra debe incluir al menos un producto.');
    }

    final database = await _databaseHelper.database;
    final purchasedAt = DateTime.now();

    return database.transaction((transaction) async {
      var totalCents = 0;

      for (final item in items) {
        final productId = item.product.id;

        if (productId == null) {
          throw StateError('Uno de los productos no está registrado.');
        }

        if (item.quantity <= 0) {
          throw ArgumentError(
            'La cantidad de cada producto debe ser mayor que cero.',
          );
        }

        if (item.unitCost < 0) {
          throw ArgumentError('El costo unitario no puede ser negativo.');
        }

        final unitCostCents = (item.unitCost * 100).round();
        totalCents += item.quantity * unitCostCents;
      }

      final purchase = Purchase(
        supplierId: supplierId,
        totalCents: totalCents,
        purchasedAt: purchasedAt,
      );

      final purchaseId = await transaction.insert(
        'purchases',
        purchase.toMap(),
      );

      for (final item in items) {
        final productId = item.product.id!;
        final unitCostCents = (item.unitCost * 100).round();
        final subtotalCents = item.quantity * unitCostCents;

        final purchaseItem = PurchaseItem(
          purchaseId: purchaseId,
          productId: productId,
          quantity: item.quantity,
          unitCostCents: unitCostCents,
          subtotalCents: subtotalCents,
        );

        await transaction.insert('purchase_items', purchaseItem.toMap());

        final updatedRows = await transaction.rawUpdate(
          '''
          UPDATE products
          SET stock = stock + ?,
              updated_at = ?
          WHERE id = ?
          ''',
          [item.quantity, purchasedAt.toIso8601String(), productId],
        );

        if (updatedRows != 1) {
          throw StateError(
            'No se pudo actualizar la existencia de un producto.',
          );
        }
      }

      return purchase.copyWith(id: purchaseId);
    });
  }

  Future<List<PurchaseHistoryItem>> getPurchaseHistory() async {
    final database = await _databaseHelper.database;

    final maps = await database.rawQuery('''
      SELECT
        p.id,
        p.supplier_id,
        p.total_cents,
        p.purchased_at,
        s.name AS supplier_name
      FROM purchases p
      INNER JOIN suppliers s
        ON s.id = p.supplier_id
      ORDER BY p.purchased_at DESC, p.id DESC
      ''');

    return maps.map(PurchaseHistoryItem.fromMap).toList();
  }

  Future<PurchaseDetail> getPurchaseDetail(int purchaseId) async {
    final database = await _databaseHelper.database;

    final purchaseMaps = await database.rawQuery(
      '''
      SELECT
        p.id,
        p.supplier_id,
        p.total_cents,
        p.purchased_at,
        s.name AS supplier_name
      FROM purchases p
      INNER JOIN suppliers s
        ON s.id = p.supplier_id
      WHERE p.id = ?
      LIMIT 1
      ''',
      [purchaseId],
    );

    if (purchaseMaps.isEmpty) {
      throw StateError('No se encontró la compra.');
    }

    final itemMaps = await database.rawQuery(
      '''
      SELECT
        pi.id,
        pi.purchase_id,
        pi.product_id,
        pr.name AS product_name,
        pr.barcode AS product_barcode,
        pi.quantity,
        pi.unit_cost_cents,
        pi.subtotal_cents
      FROM purchase_items pi
      INNER JOIN products pr
        ON pr.id = pi.product_id
      WHERE pi.purchase_id = ?
      ORDER BY pi.id ASC
      ''',
      [purchaseId],
    );

    final purchaseMap = purchaseMaps.first;

    return PurchaseDetail(
      purchase: Purchase.fromMap(purchaseMap),
      supplierName: purchaseMap['supplier_name'] as String,
      items: itemMaps.map(PurchaseDetailItem.fromMap).toList(),
    );
  }
}
