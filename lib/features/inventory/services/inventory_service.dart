import 'package:sqflite/sqflite.dart';
import '../models/inventory_entry_detail.dart';
import '../../../core/database/database_helper.dart';
import '../models/inventory_entry.dart';

class InventoryService {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  Future<InventoryEntry> registerEntry({
    required int productId,
    required int quantity,
  }) async {
    if (quantity <= 0) {
      throw ArgumentError('La cantidad debe ser mayor que cero.');
    }

    final database = await _databaseHelper.database;

    return database.transaction((transaction) async {
      final productRows = await transaction.query(
        'products',
        columns: ['stock', 'is_active'],
        where: 'id = ?',
        whereArgs: [productId],
        limit: 1,
      );

      if (productRows.isEmpty) {
        throw StateError('No se encontró el producto.');
      }

      final productRow = productRows.first;
      final isActive = productRow['is_active'] as int;

      if (isActive != 1) {
        throw StateError('El producto está inactivo.');
      }

      final previousStock = productRow['stock'] as int;
      final newStock = previousStock + quantity;
      final createdAt = DateTime.now();

      final updatedRows = await transaction.update(
        'products',
        {'stock': newStock, 'updated_at': createdAt.toIso8601String()},
        where: 'id = ? AND is_active = 1',
        whereArgs: [productId],
      );

      if (updatedRows == 0) {
        throw StateError('No se pudo actualizar la existencia.');
      }

      final entry = InventoryEntry(
        productId: productId,
        quantity: quantity,
        previousStock: previousStock,
        newStock: newStock,
        createdAt: createdAt,
      );

      final entryId = await transaction.insert(
        'inventory_entries',
        entry.toMap(),
        conflictAlgorithm: ConflictAlgorithm.abort,
      );

      return entry.copyWith(id: entryId);
    });
  }

  Future<List<InventoryEntryDetail>> getEntryHistory() async {
    final database = await _databaseHelper.database;

    final maps = await database.rawQuery('''
    SELECT
      inventory_entries.id,
      inventory_entries.product_id,
      products.name AS product_name,
      products.barcode AS product_barcode,
      inventory_entries.quantity,
      inventory_entries.previous_stock,
      inventory_entries.new_stock,
      inventory_entries.created_at
    FROM inventory_entries
    INNER JOIN products
      ON products.id = inventory_entries.product_id
    ORDER BY inventory_entries.created_at DESC,
             inventory_entries.id DESC
  ''');

    return maps.map(InventoryEntryDetail.fromMap).toList();
  }
}
