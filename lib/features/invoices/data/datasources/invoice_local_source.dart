import '../models/invoice_model.dart';

abstract class InvoiceLocalSource {
  Future<List<InvoiceModel>> getAllInvoices();

  Future<List<InvoiceModel>> getPendingInvoices();

  Future<void> upsertInvoice(InvoiceModel invoice);

  Future<void> upsertAll(List<InvoiceModel> invoices);

  Future<void> deleteByLocalId(String localId);

  Future<void> clearSyncedNotInServerIds(Set<int> activeServerIds);

  Future<void> clearAll();
}
