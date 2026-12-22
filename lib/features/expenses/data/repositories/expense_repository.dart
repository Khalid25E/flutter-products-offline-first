import 'package:get_storage/get_storage.dart';

import '../../../../core/config/api_config.dart';
import '../../../../core/network/api_error_handler.dart';
import '../../../../core/network/dio_client.dart';
import '../models/expense_model.dart';

class ExpenseMutationResult {
  const ExpenseMutationResult({
    required this.syncedWithServer,
    this.expense,
  });

  final bool syncedWithServer;
  final ExpenseModel? expense;
}

class ExpenseRepository {
  ExpenseRepository({
    required this._dioClient,
    GetStorage? storage,
    bool useMemoryStore = false,
  }) : _useMemoryStore = useMemoryStore,
       _storage = useMemoryStore ? null : (storage ?? GetStorage(boxName));

  static const String boxName = 'expenses_cache_box';
  static const String _cachedKey = 'cached_expenses';
  static const String _pendingKey = 'pending_expenses';

  final DioClient _dioClient;
  final bool _useMemoryStore;
  final GetStorage? _storage;
  final List<Map<String, dynamic>> _memCached = [];
  final List<Map<String, dynamic>> _memPending = [];

  static Future<void> initStorage() async {
    await GetStorage.init(boxName);
  }

  bool _isConnectivityOrServerError(ApiFailure failure) {
    final code = failure.statusCode;
    return code == null || code >= 500;
  }

  List<ExpenseModel> _readList(String key, List<Map<String, dynamic>> mem) {
    final raw = _useMemoryStore ? mem : _storage?.read<dynamic>(key);
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => ExpenseModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return [];
  }

  Future<void> _writeList(
    String key,
    List<ExpenseModel> items,
    List<Map<String, dynamic>> mem,
  ) async {
    final encoded = items.map((e) => e.toJson()).toList();
    if (_useMemoryStore) {
      mem
        ..clear()
        ..addAll(encoded);
    } else {
      await _storage?.write(key, encoded);
    }
  }

  List<ExpenseModel> getPendingLocalExpenses() =>
      _readList(_pendingKey, _memPending);

  List<ExpenseModel> getLocalExpenses({DateTime? from, DateTime? to}) {
    final pending = _readList(_pendingKey, _memPending);
    final cached = _readList(_cachedKey, _memCached);
    final combined = <ExpenseModel>[...pending, ...cached];
    final filtered = combined.where((e) {
      if (from != null && e.expenseDate.isBefore(from)) return false;
      if (to != null && e.expenseDate.isAfter(to)) return false;
      return true;
    }).toList();
    filtered.sort((a, b) => b.expenseDate.compareTo(a.expenseDate));
    return filtered;
  }

  Future<List<ExpenseModel>> getExpenses({
    DateTime? from,
    DateTime? to,
  }) async {
    try {
      final queryParams = <String, dynamic>{};
      if (from != null) queryParams['from'] = from.toIso8601String();
      if (to != null) queryParams['to'] = to.toIso8601String();

      final response = await _dioClient.dio.get(
        ApiConfig.expensesEndpoint,
        queryParameters: queryParams.isEmpty ? null : queryParams,
      );
      final data = response.data;
      final remote = data is List
          ? data
                .whereType<Map>()
                .map((e) => ExpenseModel.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : <ExpenseModel>[];

      if (from == null && to == null) {
        await _writeList(_cachedKey, remote, _memCached);
      }

      final pending = _readList(_pendingKey, _memPending).where((e) {
        if (from != null && e.expenseDate.isBefore(from)) return false;
        if (to != null && e.expenseDate.isAfter(to)) return false;
        return true;
      }).toList();

      final combined = <ExpenseModel>[...pending, ...remote];
      combined.sort((a, b) => b.expenseDate.compareTo(a.expenseDate));
      return combined;
    } catch (error) {
      final failure = ApiErrorHandler.handle(error);
      if (_isConnectivityOrServerError(failure)) {
        return getLocalExpenses(from: from, to: to);
      }
      throw failure;
    }
  }

  Future<ExpenseModel?> createExpense({
    required String title,
    String? category,
    required double amount,
    String? notes,
    DateTime? expenseDate,
  }) async {
    try {
      final resolvedCategory = (category != null && category.trim().isNotEmpty)
          ? category.trim()
          : 'عام';
      final cleanedNotes = (notes != null && notes.trim().isNotEmpty)
          ? notes.trim()
          : null;

      final response = await _dioClient.dio.post(
        ApiConfig.expensesEndpoint,
        data: {
          'title': title.trim(),
          'category': resolvedCategory,
          'amount': amount,
          'notes': ?cleanedNotes,
          'expenseDate': (expenseDate ?? DateTime.now()).toIso8601String(),
        },
      );
      final data = response.data;
      if (data is Map) {
        return ExpenseModel.fromJson(Map<String, dynamic>.from(data));
      }
      return null;
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<ExpenseMutationResult> createExpenseOfflineAware({
    required String title,
    String? category,
    required double amount,
    String? notes,
    required bool isOnline,
  }) async {
    final resolvedCategory = (category != null && category.trim().isNotEmpty)
        ? category.trim()
        : 'عام';
    final cleanedNotes = (notes != null && notes.trim().isNotEmpty)
        ? notes.trim()
        : null;

    if (isOnline) {
      try {
        final remote = await createExpense(
          title: title,
          category: resolvedCategory,
          amount: amount,
          notes: cleanedNotes,
        );
        if (remote != null) {
          final cached = _readList(_cachedKey, _memCached);
          cached.insert(0, remote);
          await _writeList(_cachedKey, cached, _memCached);
        }
        return ExpenseMutationResult(syncedWithServer: true, expense: remote);
      } on ApiFailure catch (failure) {
        if (!_isConnectivityOrServerError(failure)) rethrow;
      }
    }

    final offline = ExpenseModel.createOffline(
      title: title,
      category: resolvedCategory,
      amount: amount,
      notes: cleanedNotes,
    );
    final pending = _readList(_pendingKey, _memPending);
    pending.insert(0, offline);
    await _writeList(_pendingKey, pending, _memPending);

    return ExpenseMutationResult(syncedWithServer: false, expense: offline);
  }

  Future<int> syncPendingExpenses() async {
    final pending = _readList(_pendingKey, _memPending);
    if (pending.isEmpty) return 0;

    final remaining = <ExpenseModel>[];
    var pushed = 0;

    for (final item in pending) {
      try {
        await createExpense(
          title: item.title,
          category: item.category,
          amount: item.amount,
          notes: item.notes,
          expenseDate: item.expenseDate,
        );
        pushed += 1;
      } on ApiFailure catch (failure) {
        if (failure.statusCode == 401) rethrow;
        if (_isConnectivityOrServerError(failure)) {
          remaining.add(item);
        }
      }
    }

    await _writeList(_pendingKey, remaining, _memPending);
    if (pushed > 0) {
      try {
        await getExpenses();
      } catch (_) {
        // Ignore follow-up cache refresh errors.
      }
    }
    return pushed;
  }

  Future<void> deleteExpense(int id) async {
    try {
      await _dioClient.dio.delete(ApiConfig.expenseByIdEndpoint(id));
      final cached = _readList(_cachedKey, _memCached)
        ..removeWhere((e) => e.id == id);
      await _writeList(_cachedKey, cached, _memCached);
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<void> deleteExpenseOfflineAware(ExpenseModel expense) async {
    if (expense.isPendingSync) {
      final pending = _readList(_pendingKey, _memPending)
        ..removeWhere(
          (e) =>
              (expense.localId != null && e.localId == expense.localId) ||
              e.id == expense.id,
        );
      await _writeList(_pendingKey, pending, _memPending);
      return;
    }
    await deleteExpense(expense.id);
  }

  Future<void> clearLocalData() async {
    if (_useMemoryStore) {
      _memCached.clear();
      _memPending.clear();
    } else {
      await _storage?.remove(_cachedKey);
      await _storage?.remove(_pendingKey);
    }
  }
}
