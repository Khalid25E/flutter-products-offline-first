import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

@DataClassName('ProductRow')
class ProductsTable extends Table {
  TextColumn get localId => text()();
  IntColumn get serverId => integer().nullable()();
  TextColumn get name => text()();
  RealColumn get price => real()();
  RealColumn get costPrice => real().withDefault(const Constant(0.0))();
  IntColumn get stockQuantity => integer().withDefault(const Constant(0))();
  IntColumn get minStockAlert => integer().withDefault(const Constant(5))();
  TextColumn get barcode => text().nullable()();
  DateTimeColumn get expiryDate => dateTime().nullable()();
  TextColumn get unitName => text().nullable()();
  TextColumn get secondaryUnitName => text().nullable()();
  IntColumn get secondaryUnitFactor => integer().nullable()();
  RealColumn get secondaryUnitPrice => real().nullable()();
  IntColumn get categoryId => integer().nullable()();
  TextColumn get categoryName => text().nullable()();
  TextColumn get syncStatus => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {localId};
}

@DataClassName('CategoryRow')
class CategoriesTable extends Table {
  TextColumn get localId => text()();
  IntColumn get serverId => integer().nullable()();
  TextColumn get name => text()();
  TextColumn get syncStatus => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {localId};
}

@DataClassName('LocalInvoiceRow')
class LocalInvoicesTable extends Table {
  TextColumn get localId => text()();
  IntColumn get serverId => integer().nullable()();
  TextColumn get clientInvoiceId => text()();
  TextColumn get invoiceNumber => text().nullable()();
  TextColumn get cashierName => text().nullable()();
  RealColumn get subtotal => real().withDefault(const Constant(0.0))();
  RealColumn get discount => real().withDefault(const Constant(0.0))();
  RealColumn get total => real().withDefault(const Constant(0.0))();
  RealColumn get totalProfit => real().nullable()();
  TextColumn get paymentMethod => text()();
  TextColumn get customerName => text().nullable()();
  BoolColumn get isPaid => boolean().withDefault(const Constant(true))();
  DateTimeColumn get paidAt => dateTime().nullable()();
  TextColumn get itemsJson => text()();
  TextColumn get syncStatus => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {localId};
}

@DriftDatabase(tables: [ProductsTable, CategoriesTable, LocalInvoicesTable])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
    },
    onUpgrade: (Migrator m, int from, int to) async {
      if (from < 2) {
        await m.addColumn(productsTable, productsTable.costPrice);
        await m.addColumn(productsTable, productsTable.stockQuantity);
        await m.addColumn(productsTable, productsTable.minStockAlert);
        await m.addColumn(productsTable, productsTable.barcode);
        await m.addColumn(productsTable, productsTable.categoryId);
        await m.addColumn(productsTable, productsTable.categoryName);
        await m.createTable(categoriesTable);
      }
      if (from < 3) {
        await m.createTable(localInvoicesTable);
      }
      if (from < 4) {
        await m.addColumn(productsTable, productsTable.expiryDate);
        await m.addColumn(productsTable, productsTable.unitName);
        await m.addColumn(productsTable, productsTable.secondaryUnitName);
        await m.addColumn(productsTable, productsTable.secondaryUnitFactor);
        await m.addColumn(productsTable, productsTable.secondaryUnitPrice);
      }
    },
  );

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'products_app_db');
  }
}
