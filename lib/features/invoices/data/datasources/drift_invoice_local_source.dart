import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../products/data/models/sync_status.dart';
import '../models/invoice_model.dart';
import 'invoice_local_source.dart';

class DriftInvoiceLocalSource implements InvoiceLocalSource {
  DriftInvoiceLocalSource(this._database);

  final AppDatabase _database;

  @override
  Future<List<InvoiceModel>> getAllInvoices() async {
    final rows =
        await (_database.select(_database.localInvoicesTable)..orderBy([
              (tbl) => OrderingTerm.desc(tbl.createdAt),
              (tbl) => OrderingTerm.asc(tbl.localId),
            ]))
            .get();
    return rows.map(_toModel).toList();
  }

  @override
  Future<List<InvoiceModel>> getPendingInvoices() async {
    final rows =
        await (_database.select(_database.localInvoicesTable)
              ..where(
                (tbl) => tbl.syncStatus.isNotValue(SyncStatus.synced.name),
              )
              ..orderBy([(tbl) => OrderingTerm.asc(tbl.createdAt)]))
            .get();
    return rows.map(_toModel).toList();
  }

  @override
  Future<void> upsertInvoice(InvoiceModel invoice) async {
    await _database
        .into(_database.localInvoicesTable)
        .insertOnConflictUpdate(_toCompanion(invoice));
  }

  @override
  Future<void> upsertAll(List<InvoiceModel> invoices) async {
    if (invoices.isEmpty) return;
    await _database.batch((batch) {
      batch.insertAllOnConflictUpdate(
        _database.localInvoicesTable,
        invoices.map(_toCompanion).toList(),
      );
    });
  }

  @override
  Future<void> deleteByLocalId(String localId) async {
    await (_database.delete(
      _database.localInvoicesTable,
    )..where((tbl) => tbl.localId.equals(localId))).go();
  }

  @override
  Future<void> clearSyncedNotInServerIds(Set<int> activeServerIds) async {
    await (_database.delete(_database.localInvoicesTable)..where((tbl) {
          final isSynced = tbl.syncStatus.equals(SyncStatus.synced.name);
          if (activeServerIds.isEmpty) {
            return isSynced;
          }
          return isSynced &
              (tbl.serverId.isNull() | tbl.serverId.isNotIn(activeServerIds));
        }))
        .go();
  }

  @override
  Future<void> clearAll() async {
    await _database.delete(_database.localInvoicesTable).go();
  }

  InvoiceModel _toModel(LocalInvoiceRow row) {
    final meta = InvoiceModel.decodeMetaJson(row.itemsJson);
    return InvoiceModel(
      localId: row.localId,
      serverId: row.serverId,
      clientInvoiceId: row.clientInvoiceId,
      invoiceNumber: row.invoiceNumber,
      cashierName: row.cashierName,
      subtotal: row.subtotal,
      discount: row.discount,
      total: row.total,
      totalProfit: row.totalProfit,
      paymentMethod: row.paymentMethod,
      customerId: (meta['customerId'] as num?)?.toInt(),
      customerName: row.customerName,
      paidAmount: (meta['paidAmount'] as num?)?.toDouble(),
      returnedAmount: (meta['returnedAmount'] as num?)?.toDouble() ?? 0.0,
      remainingAmount: (meta['remainingAmount'] as num?)?.toDouble(),
      returnStatus: meta['returnStatus']?.toString(),
      isPaid: row.isPaid,
      paidAt: row.paidAt,
      items: InvoiceModel.decodeItemsJson(row.itemsJson),
      syncStatus: SyncStatus.fromName(row.syncStatus),
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }

  LocalInvoicesTableCompanion _toCompanion(InvoiceModel invoice) {
    return LocalInvoicesTableCompanion(
      localId: Value(invoice.localId),
      serverId: Value(invoice.serverId),
      clientInvoiceId: Value(invoice.clientInvoiceId),
      invoiceNumber: Value(invoice.invoiceNumber),
      cashierName: Value(invoice.cashierName),
      subtotal: Value(invoice.subtotal),
      discount: Value(invoice.discount),
      total: Value(invoice.total),
      totalProfit: Value(invoice.totalProfit),
      paymentMethod: Value(invoice.paymentMethod),
      customerName: Value(invoice.customerName),
      isPaid: Value(invoice.isPaid),
      paidAt: Value(invoice.paidAt),
      itemsJson: Value(invoice.itemsEncodedJson),
      syncStatus: Value(invoice.syncStatus.name),
      createdAt: Value(invoice.createdAt),
      updatedAt: Value(invoice.updatedAt),
    );
  }
}
