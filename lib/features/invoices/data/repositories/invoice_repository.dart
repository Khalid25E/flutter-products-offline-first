import '../../../../core/config/api_config.dart';
import '../../../../core/network/api_error_handler.dart';
import '../../../../core/network/dio_client.dart';
import '../../../products/data/models/sync_status.dart';
import '../datasources/invoice_local_source.dart';
import '../models/invoice_model.dart';

class InvoiceCreateResult {
  const InvoiceCreateResult({
    required this.invoice,
    required this.syncedWithServer,
  });

  final InvoiceModel invoice;
  final bool syncedWithServer;
}

class InvoiceSyncResult {
  const InvoiceSyncResult({
    required this.invoices,
    required this.pushedCount,
  });

  final List<InvoiceModel> invoices;
  final int pushedCount;
}

class InvoiceRepository {
  InvoiceRepository({
    required this._dioClient,
    required this._localSource,
  });

  final DioClient _dioClient;
  final InvoiceLocalSource _localSource;

  bool _isConnectivityOrServerError(ApiFailure failure) {
    final code = failure.statusCode;
    return code == null || code >= 500;
  }

  bool _isClientRollbackError(ApiFailure failure) {
    final code = failure.statusCode;
    return code != null && code >= 400 && code < 500 && code != 401;
  }

  Future<List<InvoiceModel>> getLocalInvoices() =>
      _localSource.getAllInvoices();

  Future<List<InvoiceModel>> getPendingLocalInvoices() =>
      _localSource.getPendingInvoices();

  Future<void> clearLocalData() => _localSource.clearAll();

  Future<List<InvoiceModel>> fetchRemoteInvoices({
    DateTime? from,
    DateTime? to,
  }) async {
    try {
      final queryParams = <String, dynamic>{};
      if (from != null) queryParams['from'] = from.toIso8601String();
      if (to != null) queryParams['to'] = to.toIso8601String();

      final response = await _dioClient.dio.get(
        ApiConfig.invoicesEndpoint,
        queryParameters: queryParams.isEmpty ? null : queryParams,
      );
      final data = response.data;
      if (data is List) {
        return data
            .whereType<Map>()
            .map(
              (e) => InvoiceModel.fromServerJson(Map<String, dynamic>.from(e)),
            )
            .toList();
      }
      return [];
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<InvoiceModel?> _postRemoteInvoice(InvoiceModel invoice) async {
    try {
      final response = await _dioClient.dio.post(
        ApiConfig.invoicesEndpoint,
        data: invoice.toServerCreateJson(),
      );
      final data = response.data;
      if (data is Map) {
        return InvoiceModel.fromServerJson(Map<String, dynamic>.from(data));
      }
      return null;
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<InvoiceCreateResult> createInvoice({
    required InvoiceModel offlineInvoice,
    required bool isOnline,
  }) async {
    await _localSource.upsertInvoice(offlineInvoice);

    if (!isOnline) {
      return InvoiceCreateResult(
        invoice: offlineInvoice,
        syncedWithServer: false,
      );
    }

    try {
      final remote = await _postRemoteInvoice(offlineInvoice);
      if (remote != null && remote.serverId != null) {
        await _localSource.deleteByLocalId(offlineInvoice.localId);
        await _localSource.upsertInvoice(remote);
        return InvoiceCreateResult(
          invoice: remote,
          syncedWithServer: true,
        );
      }
      return InvoiceCreateResult(
        invoice: offlineInvoice,
        syncedWithServer: false,
      );
    } on ApiFailure catch (failure) {
      if (_isClientRollbackError(failure)) {
        await _localSource.deleteByLocalId(offlineInvoice.localId);
        rethrow;
      }
      if (_isConnectivityOrServerError(failure)) {
        return InvoiceCreateResult(
          invoice: offlineInvoice,
          syncedWithServer: false,
        );
      }
      rethrow;
    }
  }

  Future<InvoiceModel> markInvoiceAsPaid(InvoiceModel invoice) async {
    final serverId = invoice.serverId;
    if (serverId == null) {
      final updated = invoice.copyWith(
        isPaid: true,
        paidAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await _localSource.upsertInvoice(updated);
      return updated;
    }

    try {
      await _dioClient.dio.patch(ApiConfig.invoiceMarkPaidEndpoint(serverId));
      final updated = invoice.copyWith(
        isPaid: true,
        paidAmount: (invoice.total - invoice.returnedAmount).clamp(
          0.0,
          double.infinity,
        ),
        remainingAmount: 0.0,
        paidAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await _localSource.upsertInvoice(updated);
      return updated;
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<InvoiceModel?> returnInvoiceItems({
    required int invoiceId,
    required List<Map<String, dynamic>> items,
    String? reason,
  }) async {
    try {
      final response = await _dioClient.dio.post(
        ApiConfig.invoiceReturnEndpoint(invoiceId),
        data: {
          'reason': (reason != null && reason.trim().isNotEmpty)
              ? reason.trim()
              : null,
          'items': items,
        },
      );
      final data = response.data;
      if (data is Map && data['invoice'] is Map) {
        final updated = InvoiceModel.fromServerJson(
          Map<String, dynamic>.from(data['invoice'] as Map),
        );
        await _localSource.upsertInvoice(updated);
        return updated;
      }
      return null;
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<InvoiceSyncResult> sync() async {
    final pending = await _localSource.getPendingInvoices();
    var pushedCount = 0;

    for (final invoice in pending) {
      if (invoice.syncStatus != SyncStatus.pendingCreate) continue;
      try {
        final remote = await _postRemoteInvoice(invoice);
        if (remote != null && remote.serverId != null) {
          await _localSource.deleteByLocalId(invoice.localId);
          await _localSource.upsertInvoice(remote);
          pushedCount += 1;
        }
      } on ApiFailure catch (failure) {
        if (failure.statusCode == 401) rethrow;
        if (_isClientRollbackError(failure)) {
          await _localSource.deleteByLocalId(invoice.localId);
          continue;
        }
        if (_isConnectivityOrServerError(failure)) {
          return InvoiceSyncResult(
            invoices: await _localSource.getAllInvoices(),
            pushedCount: pushedCount,
          );
        }
      }
    }

    final remoteInvoices = await fetchRemoteInvoices();
    final activeIds = <int>{};
    for (final remote in remoteInvoices) {
      if (remote.serverId != null) activeIds.add(remote.serverId!);
    }
    await _localSource.upsertAll(remoteInvoices);
    await _localSource.clearSyncedNotInServerIds(activeIds);

    return InvoiceSyncResult(
      invoices: await _localSource.getAllInvoices(),
      pushedCount: pushedCount,
    );
  }
}
