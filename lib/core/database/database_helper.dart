import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();

  static const String _databaseName = 'tienda_dulci_centro.db';
  static const int _databaseVersion = 2;

  Database? _database;

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await _initializeDatabase();
    return _database!;
  }

  Future<Database> _initializeDatabase() async {
    final databaseDirectory = await getDatabasesPath();
    final databasePath = join(databaseDirectory, _databaseName);

    return openDatabase(
      databasePath,
      version: _databaseVersion,
      onConfigure: (database) async {
        await database.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createDatabase,
      onUpgrade: _upgradeDatabase,
    );
  }

  Future<void> _createDatabase(Database database, int version) async {
    await database.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        barcode TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        sale_price_cents INTEGER NOT NULL,
        stock INTEGER NOT NULL DEFAULT 0,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE suppliers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        created_at TEXT NOT NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE purchases (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        supplier_id INTEGER NOT NULL,
        total_cents INTEGER NOT NULL,
        purchased_at TEXT NOT NULL,
        FOREIGN KEY (supplier_id)
          REFERENCES suppliers (id)
      )
    ''');

    await database.execute('''
      CREATE TABLE purchase_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        purchase_id INTEGER NOT NULL,
        product_id INTEGER NOT NULL,
        quantity INTEGER NOT NULL,
        unit_cost_cents INTEGER NOT NULL,
        subtotal_cents INTEGER NOT NULL,
        FOREIGN KEY (purchase_id)
          REFERENCES purchases (id)
          ON DELETE CASCADE,
        FOREIGN KEY (product_id)
          REFERENCES products (id)
      )
    ''');

    await database.execute('''
      CREATE TABLE cash_sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        opening_amount_cents INTEGER NOT NULL,
        opened_at TEXT NOT NULL,
        closing_amount_cents INTEGER,
        expected_amount_cents INTEGER,
        difference_cents INTEGER,
        closed_at TEXT,
        status TEXT NOT NULL DEFAULT 'open'
      )
    ''');

    await database.execute('''
      CREATE TABLE sales (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        cash_session_id INTEGER NOT NULL,
        subtotal_cents INTEGER NOT NULL,
        total_cents INTEGER NOT NULL,
        amount_received_cents INTEGER NOT NULL,
        change_cents INTEGER NOT NULL,
        status TEXT NOT NULL DEFAULT 'completed',
        sold_at TEXT NOT NULL,
        cancelled_at TEXT,
        cancellation_reason TEXT,
        FOREIGN KEY (cash_session_id)
          REFERENCES cash_sessions (id)
      )
    ''');

    await database.execute('''
      CREATE TABLE sale_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sale_id INTEGER NOT NULL,
        product_id INTEGER NOT NULL,
        product_name TEXT NOT NULL,
        quantity INTEGER NOT NULL,
        unit_price_cents INTEGER NOT NULL,
        subtotal_cents INTEGER NOT NULL,
        FOREIGN KEY (sale_id)
          REFERENCES sales (id)
          ON DELETE CASCADE,
        FOREIGN KEY (product_id)
          REFERENCES products (id)
      )
    ''');

    await database.execute('''
      CREATE TABLE sale_returns (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sale_id INTEGER NOT NULL,
        reason TEXT NOT NULL,
        total_refunded_cents INTEGER NOT NULL,
        returned_at TEXT NOT NULL,
        FOREIGN KEY (sale_id)
          REFERENCES sales (id)
      )
    ''');

    await database.execute('''
      CREATE TABLE return_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        return_id INTEGER NOT NULL,
        sale_item_id INTEGER NOT NULL,
        quantity INTEGER NOT NULL,
        amount_refunded_cents INTEGER NOT NULL,
        returned_to_stock INTEGER NOT NULL,
        FOREIGN KEY (return_id)
          REFERENCES sale_returns (id)
          ON DELETE CASCADE,
        FOREIGN KEY (sale_item_id)
          REFERENCES sale_items (id)
      )
    ''');
    await _createInventoryEntriesTable(database);
  }

  Future<void> _createInventoryEntriesTable(Database database) async {
    await database.execute('''
    CREATE TABLE inventory_entries (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      product_id INTEGER NOT NULL,
      quantity INTEGER NOT NULL CHECK (quantity > 0),
      previous_stock INTEGER NOT NULL,
      new_stock INTEGER NOT NULL,
      created_at TEXT NOT NULL,
      FOREIGN KEY (product_id)
        REFERENCES products (id)
    )
  ''');

    await database.execute('''
    CREATE INDEX idx_inventory_entries_product_id
    ON inventory_entries (product_id)
  ''');
  }

  Future<void> _upgradeDatabase(
    Database database,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await _createInventoryEntriesTable(database);
    }
  }

  Future<void> close() async {
    final database = _database;

    if (database != null) {
      await database.close();
      _database = null;
    }
  }
}
