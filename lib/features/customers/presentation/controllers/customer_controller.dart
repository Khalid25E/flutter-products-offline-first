import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/network/api_error_handler.dart';
import '../../../../core/network/network_service.dart';
import '../../../../core/storage/token_storage_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../dashboard/presentation/controllers/dashboard_controller.dart';
import '../../../invoices/presentation/controllers/invoice_controller.dart';
import '../../data/models/customer_model.dart';
import '../../data/repositories/customer_repository.dart';

class CustomerController extends GetxController {
  CustomerController({
    required this._repository,
    required this._tokenStorage,
    required this._network,
  });

  final CustomerRepository _repository;
  final TokenStorageService _tokenStorage;
  final NetworkService _network;

  final customers = <CustomerModel>[].obs;
  final isLoading = false.obs;
  final isSubmitting = false.obs;
  final searchQuery = ''.obs;
  final onlyWithDebt = false.obs;
  final errorMessage = ''.obs;

  final activeStatement = Rxn<CustomerStatementModel>();
  final isLoadingStatement = false.obs;
  final statementError = ''.obs;

  final searchController = TextEditingController();

  bool get isOwner => _tokenStorage.isOwner;
  bool get canSellOnCredit => _tokenStorage.canSellOnCredit;
  String get currency => _tokenStorage.currency;
  String get storeName => _tokenStorage.storeName ?? 'app_name'.tr;

  List<CustomerModel> get filteredCustomers {
    final query = searchQuery.value.trim().toLowerCase();
    return customers.where((customer) {
      if (onlyWithDebt.value && !customer.hasDebt) {
        return false;
      }
      if (query.isEmpty) return true;
      final nameMatch = customer.name.toLowerCase().contains(query);
      final phoneMatch = customer.phone?.toLowerCase().contains(query) ?? false;
      return nameMatch || phoneMatch;
    }).toList();
  }

  double get totalOutstandingDebt =>
      customers.fold<double>(0.0, (sum, c) => sum + c.remainingDebt);

  int get debtorsCount => customers.where((c) => c.hasDebt).length;

  @override
  void onInit() {
    super.onInit();
    fetchCustomers();
  }

  @override
  void onClose() {
    searchController.dispose();
    super.onClose();
  }

  void updateSearch(String value) {
    searchQuery.value = value;
  }

  void clearSearch() {
    searchController.clear();
    searchQuery.value = '';
  }

  void toggleOnlyWithDebt(bool value) {
    onlyWithDebt.value = value;
  }

  Future<void> fetchCustomers({bool showLoader = true}) async {
    if (customers.isEmpty) {
      final cached = _repository.getCachedCustomers();
      if (cached.isNotEmpty) {
        customers.assignAll(cached);
      }
    }

    if (!_network.isOnline.value) {
      if (customers.isEmpty) {
        errorMessage.value = 'customers_offline_notice'.tr;
      } else {
        errorMessage.value = '';
      }
      return;
    }

    if (showLoader && customers.isEmpty) {
      isLoading.value = true;
    }
    errorMessage.value = '';
    try {
      final list = await _repository.getCustomers();
      customers.assignAll(list);
    } on ApiFailure catch (failure) {
      if (customers.isEmpty) {
        errorMessage.value = failure.message;
      }
    } catch (_) {
      if (customers.isEmpty) {
        errorMessage.value = 'err_unexpected'.tr;
      }
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadStatement(
    int customerId, {
    bool showLoader = true,
  }) async {
    if (!_network.isOnline.value) {
      statementError.value = 'customers_offline_notice'.tr;
      return;
    }

    if (showLoader) isLoadingStatement.value = true;
    statementError.value = '';
    try {
      final statement = await _repository.getCustomerStatement(customerId);
      activeStatement.value = statement;
    } on ApiFailure catch (failure) {
      statementError.value = failure.message;
    } catch (_) {
      statementError.value = 'err_unexpected'.tr;
    } finally {
      isLoadingStatement.value = false;
    }
  }

  Future<CustomerModel?> addCustomer({
    required String name,
    String? phone,
    String? notes,
  }) async {
    if (isSubmitting.value) return null;
    if (!_network.isOnline.value) {
      _showError('customers_offline_notice'.tr);
      return null;
    }

    isSubmitting.value = true;
    try {
      final created = await _repository.createCustomer(
        name: name,
        phone: phone,
        notes: notes,
      );
      await fetchCustomers(showLoader: false);
      _showSuccess('customer_added_success'.tr);
      return created;
    } on ApiFailure catch (failure) {
      _showError(failure.message);
      return null;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> editCustomer({
    required int id,
    required String name,
    String? phone,
    String? notes,
  }) async {
    if (isSubmitting.value) return false;
    if (!_network.isOnline.value) {
      _showError('customers_offline_notice'.tr);
      return false;
    }

    isSubmitting.value = true;
    try {
      await _repository.updateCustomer(
        id: id,
        name: name,
        phone: phone,
        notes: notes,
      );
      await fetchCustomers(showLoader: false);
      if (activeStatement.value?.customer.id == id) {
        await loadStatement(id, showLoader: false);
      }
      _showSuccess('customer_updated_success'.tr);
      return true;
    } on ApiFailure catch (failure) {
      _showError(failure.message);
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> deleteCustomer(int id) async {
    if (!isOwner || isSubmitting.value) return false;
    if (!_network.isOnline.value) {
      _showError('customers_offline_notice'.tr);
      return false;
    }

    isSubmitting.value = true;
    try {
      await _repository.deleteCustomer(id);
      customers.removeWhere((c) => c.id == id);
      _showSuccess('customer_deleted_success'.tr);
      return true;
    } on ApiFailure catch (failure) {
      _showError(failure.message);
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> recordPayment({
    required int customerId,
    int? invoiceId,
    required double amount,
    required double maxRemainingDebt,
    String? notes,
  }) async {
    if (isSubmitting.value) return false;
    if (amount <= 0) {
      _showError('val_amount_invalid'.tr);
      return false;
    }
    if (amount > maxRemainingDebt + 0.001) {
      _showError('val_payment_exceeds_debt'.tr);
      return false;
    }
    if (!_network.isOnline.value) {
      _showError('customers_offline_notice'.tr);
      return false;
    }

    isSubmitting.value = true;
    try {
      await _repository.recordPayment(
        customerId: customerId,
        invoiceId: invoiceId,
        amount: amount,
        notes: notes,
      );
      await loadStatement(customerId, showLoader: false);
      await fetchCustomers(showLoader: false);
      if (Get.isRegistered<InvoiceController>()) {
        await Get.find<InvoiceController>().sync();
      }
      if (Get.isRegistered<DashboardController>()) {
        await Get.find<DashboardController>().fetchSummary(showLoader: false);
      }
      _showSuccess('payment_recorded_success'.tr);
      return true;
    } on ApiFailure catch (failure) {
      _showError(failure.message);
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  String buildWhatsAppMessage(CustomerModel customer) {
    final amountText = customer.remainingDebt == customer.remainingDebt.roundToDouble()
        ? customer.remainingDebt.toStringAsFixed(0)
        : customer.remainingDebt.toStringAsFixed(2);
    return 'whatsapp_reminder_message'.trParams({
      'customer': customer.name,
      'store': storeName,
      'amount': '$amountText $currency',
    });
  }

  Future<void> sendWhatsAppReminder(CustomerModel customer) async {
    final cleanedPhone = customer.cleanedWhatsAppPhone;
    if (cleanedPhone.isEmpty) {
      _showError('whatsapp_add_phone_first'.tr);
      return;
    }

    final message = buildWhatsAppMessage(customer);
    final uri = Uri.parse(
      'https://wa.me/$cleanedPhone?text=${Uri.encodeComponent(message)}',
    );
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        _showError('whatsapp_open_failed'.tr);
      }
    } catch (_) {
      _showError('whatsapp_open_failed'.tr);
    }
  }

  void _showSuccess(String message) {
    if (Get.testMode && Get.overlayContext == null) return;
    Get.snackbar(
      'success_title'.tr,
      message,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
      backgroundColor: AppTheme.successColor,
      colorText: Colors.white,
    );
  }

  void _showError(String message) {
    if (Get.testMode && Get.overlayContext == null) return;
    Get.snackbar(
      'warning_title'.tr,
      message,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
      backgroundColor: AppTheme.errorColor,
      colorText: Colors.white,
    );
  }
}
