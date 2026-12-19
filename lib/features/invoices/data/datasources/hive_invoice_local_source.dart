import 'package:hive_flutter/hive_flutter.dart';

import '../../../products/data/models/sync_status.dart';
import '../models/invoice_model.dart';
import 'invoice_local_source.dart';

class HiveInvoiceLocalSource implements InvoiceLocalSource {
  HiveInvoiceLocalSource({
    this._box,
    this._boxName = defaultBoxName,
  });

  static const String defaultBoxName = 'invoices_local_box';

  Box<Map>? _box;
  final String _boxName;

  Future<Box<Map>> _openBox() async {
    if (_box != null && _box!.isOpen) return _box!;
    _box = await Hive.openBox<Map>(_boxName);
    return _box!;
  }

  InvoiceModel _fromDynamicMap(Map<dynamic, dynamic> raw) {
    final safeMap = raw.map<String, dynamic>(
      (key, value) => MapEntry(key.toString(), value),
    );
    return InvoiceModel.fromLocalMap(safeMap);
  }

  @override
  Future<List<InvoiceModel>> getAllInvoices() async {
    final box = await _openBox();
    final items = box.values.map(_fromDynamicMap).toList();
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  @override
  Future<List<InvoiceModel>> getPendingInvoices() async {
    final box = await _openBox();
    final items = box.values
        .map(_fromDynamicMap)
        .where((e) => e.syncStatus != SyncStatus.synced)
        .toList();
    items.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return items;
  }

  @override
  Future<void> upsertInvoice(InvoiceModel invoice) async {
    final box = await _openBox();
    await box.put(invoice.localId, invoice.toLocalMap());
  }

  @override
  Future<void> upsertAll(List<InvoiceModel> invoices) async {
    if (invoices.isEmpty) return;
    final box = await _openBox();
    await box.putAll({
      for (final invoice in invoices) invoice.localId: invoice.toLocalMap(),
    });
  }

  @override
  Future<void> deleteByLocalId(String localId) async {
    final box = await _openBox();
    await box.delete(localId);
  }

  @override
  Future<void> clearSyncedNotInServerIds(Set<int> activeServerIds) async {
    final box = await _openBox();
    final keysToDelete = <dynamic>[];
    for (final key in box.keys) {
      final raw = box.get(key);
      if (raw == null) continue;
      final item = _fromDynamicMap(raw);
      if (item.syncStatus == SyncStatus.synced &&
          (item.serverId == null || !activeServerIds.contains(item.serverId))) {
        keysToDelete.add(key);
      }
    }
    if (keysToDelete.isNotEmpty) {
      await box.deleteAll(keysToDelete);
    }
  }

  @override
  Future<void> clearAll() async {
    final box = await _openBox();
    await box.clear();
  }
}
