import '../../../core/database/database_helper.dart';
import '../models/product.dart';

class ProductService {
  ProductService({DatabaseHelper? databaseHelper})
    : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _databaseHelper;

  Future<int> createProduct(Product product) async {
    final database = await _databaseHelper.database;

    return database.insert('products', product.toMap());
  }

  Future<List<Product>> getProducts({bool includeInactive = false}) async {
    final database = await _databaseHelper.database;

    final maps = await database.query(
      'products',
      where: includeInactive ? null : 'is_active = ?',
      whereArgs: includeInactive ? null : [1],
      orderBy: 'name COLLATE NOCASE ASC',
    );

    return maps.map(Product.fromMap).toList();
  }

  Future<Product?> getProductById(int id) async {
    final database = await _databaseHelper.database;

    final maps = await database.query(
      'products',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (maps.isEmpty) {
      return null;
    }

    return Product.fromMap(maps.first);
  }

  Future<Product?> getProductByBarcode(String barcode) async {
    final database = await _databaseHelper.database;

    final maps = await database.query(
      'products',
      where: 'barcode = ? AND is_active = ?',
      whereArgs: [barcode.trim(), 1],
      limit: 1,
    );

    if (maps.isEmpty) {
      return null;
    }

    return Product.fromMap(maps.first);
  }

  Future<int> updateProduct(Product product) async {
    if (product.id == null) {
      throw ArgumentError('El producto debe tener un ID para actualizarse.');
    }

    final database = await _databaseHelper.database;
    final values = product.toMap()..remove('id');

    return database.update(
      'products',
      values,
      where: 'id = ?',
      whereArgs: [product.id],
    );
  }

  Future<int> deactivateProduct(int id) async {
    final database = await _databaseHelper.database;

    return database.update(
      'products',
      {'is_active': 0, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> updateStock({
    required int productId,
    required int newStock,
  }) async {
    if (newStock < 0) {
      throw ArgumentError('La existencia no puede ser negativa.');
    }

    final database = await _databaseHelper.database;

    return database.update(
      'products',
      {'stock': newStock, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [productId],
    );
  }
}
