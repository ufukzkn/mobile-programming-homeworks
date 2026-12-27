import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'product.dart';

class DuplicateBarcode implements Exception {}

class ProductRepository {
  ProductRepository() : _databasePath = null;
  ProductRepository.atPath(String this._databasePath);

  static const _table = 'ProductTable';
  final String? _databasePath;
  Future<Database>? _openDatabase;

  Future<Database> _db() async {
    try {
      return await (_openDatabase ??= _open());
    } catch (_) {
      _openDatabase = null;
      rethrow;
    }
  }

  Future<Database> _open() async {
    final path =
        _databasePath ?? p.join(await getDatabasesPath(), 'shelf_stock.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, _) => db.execute('''
        CREATE TABLE ProductTable (
          BarcodeNo TEXT NOT NULL PRIMARY KEY,
          ProductName TEXT NOT NULL,
          Category TEXT NOT NULL,
          UnitPrice REAL NOT NULL CHECK (UnitPrice >= 0),
          TaxRate INTEGER NOT NULL CHECK (TaxRate BETWEEN 0 AND 100),
          Price REAL NOT NULL CHECK (Price >= 0),
          StockInfo INTEGER CHECK (StockInfo >= 0)
        )
      '''),
    );
  }

  Future<List<Product>> list() async {
    final rows = await (await _db()).query(
      _table,
      orderBy: 'ProductName COLLATE NOCASE, BarcodeNo',
    );
    return rows.map(Product.fromRow).toList();
  }

  Future<Product?> find(String barcode) async {
    final rows = await (await _db()).query(
      _table,
      where: 'BarcodeNo = ?',
      whereArgs: [barcode],
      limit: 1,
    );
    return rows.isEmpty ? null : Product.fromRow(rows.single);
  }

  Future<void> save(Product product, {String? originalBarcode}) async {
    final db = await _db();
    try {
      if (originalBarcode == null) {
        await db.insert(_table, product.toRow());
      } else {
        final changed = await db.update(
          _table,
          product.toRow(),
          where: 'BarcodeNo = ?',
          whereArgs: [originalBarcode],
        );
        if (changed == 0) throw StateError('Product no longer exists.');
      }
    } on DatabaseException catch (error) {
      if (error.isUniqueConstraintError()) throw DuplicateBarcode();
      rethrow;
    }
  }

  Future<void> delete(String barcode) async {
    await (await _db()).delete(
      _table,
      where: 'BarcodeNo = ?',
      whereArgs: [barcode],
    );
  }

  Future<void> close() async {
    final opening = _openDatabase;
    _openDatabase = null;
    if (opening != null) await (await opening).close();
  }
}
