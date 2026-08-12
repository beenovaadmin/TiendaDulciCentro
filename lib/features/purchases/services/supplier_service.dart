import '../../../core/database/database_helper.dart';
import '../models/supplier.dart';

class SupplierService {
  SupplierService({DatabaseHelper? databaseHelper})
    : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _databaseHelper;

  Future<Supplier> createSupplier(String name) async {
    final normalizedName = name.trim();

    if (normalizedName.isEmpty) {
      throw ArgumentError('El nombre del proveedor es obligatorio.');
    }

    final database = await _databaseHelper.database;
    final createdAt = DateTime.now();

    final supplier = Supplier(name: normalizedName, createdAt: createdAt);

    final id = await database.insert('suppliers', supplier.toMap());

    return supplier.copyWith(id: id);
  }

  Future<List<Supplier>> getSuppliers() async {
    final database = await _databaseHelper.database;

    final maps = await database.query(
      'suppliers',
      orderBy: 'name COLLATE NOCASE ASC',
    );

    return maps.map(Supplier.fromMap).toList();
  }

  Future<Supplier?> getSupplierById(int id) async {
    final database = await _databaseHelper.database;

    final maps = await database.query(
      'suppliers',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (maps.isEmpty) {
      return null;
    }

    return Supplier.fromMap(maps.first);
  }
}
