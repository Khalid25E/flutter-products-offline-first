import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../../core/network/api_error_handler.dart';
import '../../../../core/network/network_service.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/storage/token_storage_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../customers/data/models/customer_model.dart';
import '../../../customers/data/repositories/customer_repository.dart';
import '../../../dashboard/presentation/controllers/dashboard_controller.dart';
import '../../../invoices/data/models/invoice_model.dart';
import '../../../invoices/data/repositories/invoice_repository.dart';
import '../../../invoices/presentation/controllers/invoice_controller.dart';
import '../../../products/data/datasources/product_local_source.dart';
import '../../../products/data/models/product_model.dart';
import '../../../products/presentation/controllers/product_controller.dart';

class PosCartItem {
  const PosCartItem({
    required this.product,
    required this.quantity,
    this.useSecondaryUnit = false,
  });

  final ProductModel product;
  final int quantity;
  final bool useSecondaryUnit;

  bool get isSecondary => useSecondaryUnit && product.hasSecondaryUnit;

  String get cartKey => '${product.localId}_${isSecondary ? 'sec' : 'base'}';

  int get unitFactor => isSecondary ? product.secondaryUnitFactor! : 1;

  int get effectiveBaseQuantity => quantity * unitFactor;

  double get effectiveUnitPrice =>
      isSecondary ? product.secondaryUnitPrice! : product.price;

  double get lineTotal => effectiveUnitPrice * quantity;

  String get unitLabel => isSecondary
      ? product.secondaryUnitName!.trim()
      : (product.effectiveBaseUnitName.isNotEmpty
            ? product.effectiveBaseUnitName
            : 'unit_base_default'.tr);

  PosCartItem copyWith({int? quantity}) => PosCartItem(
    product: product,
    quantity: quantity ?? this.quantity,
    useSecondaryUnit: useSecondaryUnit,
  );
}

class PosController extends GetxController {
  PosController({
    required this._invoiceRepository,
    required this._productLocalSource,
    required this._tokenStorage,
    required this._network,
    this._customerRepository,
  });

  final InvoiceRepository _invoiceRepository;
  final ProductLocalSource _productLocalSource;
  final TokenStorageService _tokenStorage;
  final NetworkService _network;
  final CustomerRepository? _customerRepository;

  final cartItems = <PosCartItem>[].obs;
  final searchQuery = ''.obs;
  final paymentMethod = 'Cash'.obs;
  final discountAmount = 0.0.obs;
  final isCheckingOut = false.obs;
  final customers = <CustomerModel>[].obs;
  final isLoadingCustomers = false.obs;
  final isCreatingCustomer = false.obs;
  final selectedCustomer = Rxn<CustomerModel>();

  bool get isOnline => _network.isOnline.value;

  final searchController = TextEditingController();
  final discountController = TextEditingController();
  final customerNameController = TextEditingController();

  bool get canGiveDiscount => _tokenStorage.canGiveDiscount;

  bool get canSellOnCredit => _tokenStorage.canSellOnCredit;

  String get currency => _tokenStorage.currency;

  String get storeName => _tokenStorage.storeName ?? 'app_name'.tr;

  String get cashierName =>
      _tokenStorage.userFullName ?? _tokenStorage.userEmail ?? '';

  double get subtotal =>
      cartItems.fold<double>(0.0, (sum, item) => sum + item.lineTotal);

  double get effectiveDiscount {
    if (!canGiveDiscount) return 0.0;
    return discountAmount.value.clamp(0.0, subtotal);
  }

  double get finalTotal =>
      (subtotal - effectiveDiscount).clamp(0.0, double.infinity);

  int get totalItemsCount =>
      cartItems.fold<int>(0, (sum, item) => sum + item.quantity);

  List<ProductModel> get availableProducts {
    if (!Get.isRegistered<ProductController>()) return const [];
    final all = Get.find<ProductController>().products;
    final query = searchQuery.value.trim().toLowerCase();
    if (query.isEmpty) return all.toList();
    return all.where((p) {
      final nameMatch = p.name.toLowerCase().contains(query);
      final barcodeMatch = p.barcode?.toLowerCase().contains(query) ?? false;
      return nameMatch || barcodeMatch;
    }).toList();
  }

  @override
  void onClose() {
    searchController.dispose();
    discountController.dispose();
    customerNameController.dispose();
    super.onClose();
  }

  void updateSearch(String value) {
    searchQuery.value = value;
  }

  void clearSearch() {
    searchController.clear();
    searchQuery.value = '';
  }

  void updateDiscount(String raw) {
    const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
    var normalized = raw.trim().replaceAll(',', '.').replaceAll('٫', '.');
    for (var i = 0; i < arabicDigits.length; i++) {
      normalized = normalized.replaceAll(arabicDigits[i], i.toString());
    }
    discountAmount.value = double.tryParse(normalized) ?? 0.0;
  }

  void setPaymentMethod(String method) {
    if (method == 'Credit' && !canSellOnCredit) return;
    paymentMethod.value = method;
    if (method == 'Credit') {
      loadCustomersForPicker();
    } else {
      selectedCustomer.value = null;
    }
  }

  Future<void> loadCustomersForPicker() async {
    final repo = _customerRepository;
    if (repo == null || !_network.isOnline.value || isLoadingCustomers.value) {
      return;
    }
    isLoadingCustomers.value = true;
    try {
      final list = await repo.getCustomers();
      customers.assignAll(list);
    } catch (_) {
      // Silently allow free-text customer entry if ledger cannot be fetched.
    } finally {
      isLoadingCustomers.value = false;
    }
  }

  void selectCustomer(CustomerModel? customer) {
    selectedCustomer.value = customer;
    if (customer != null) {
      customerNameController.text = customer.name;
    }
  }

  void onCustomerNameTyped(String value) {
    final selected = selectedCustomer.value;
    if (selected != null && value.trim() != selected.name.trim()) {
      selectedCustomer.value = null;
    }
  }

  Future<bool> quickCreateCustomer({
    required String name,
    String? phone,
    String? notes,
  }) async {
    final repo = _customerRepository;
    if (repo == null || !_network.isOnline.value || isCreatingCustomer.value) {
      _showError('customers_offline_notice'.tr);
      return false;
    }
    isCreatingCustomer.value = true;
    try {
      final created = await repo.createCustomer(
        name: name,
        phone: phone,
        notes: notes,
      );
      if (created != null) {
        customers.insert(0, created);
        selectCustomer(created);
        return true;
      }
      return false;
    } on ApiFailure catch (failure) {
      _showError(failure.message);
      return false;
    } finally {
      isCreatingCustomer.value = false;
    }
  }

  int baseUnitsInCartFor(String productLocalId) {
    return cartItems
        .where((item) => item.product.localId == productLocalId)
        .fold<int>(0, (sum, item) => sum + item.effectiveBaseQuantity);
  }

  bool addToCart(ProductModel product, {bool useSecondaryUnit = false}) {
    if (product.stockQuantity <= 0) {
      _showError('out_of_stock_error'.tr);
      return false;
    }

    final effectiveSecondary = useSecondaryUnit && product.hasSecondaryUnit;
    final unitsNeeded = effectiveSecondary ? product.secondaryUnitFactor! : 1;
    final alreadyInCartBaseUnits = baseUnitsInCartFor(product.localId);

    if (alreadyInCartBaseUnits + unitsNeeded > product.stockQuantity) {
      _showError(
        'max_stock_reached_error'.trParams({
          'qty': '${product.stockQuantity}',
        }),
      );
      return false;
    }

    final targetKey =
        '${product.localId}_${effectiveSecondary ? 'sec' : 'base'}';
    final index = cartItems.indexWhere((item) => item.cartKey == targetKey);
    if (index != -1) {
      final currentQty = cartItems[index].quantity;
      cartItems[index] = cartItems[index].copyWith(quantity: currentQty + 1);
    } else {
      cartItems.add(
        PosCartItem(
          product: product,
          quantity: 1,
          useSecondaryUnit: effectiveSecondary,
        ),
      );
    }
    HapticFeedback.lightImpact();
    return true;
  }

  int _findCartIndex(String keyOrLocalId) {
    final byKey = cartItems.indexWhere((e) => e.cartKey == keyOrLocalId);
    if (byKey != -1) return byKey;
    return cartItems.indexWhere((e) => e.product.localId == keyOrLocalId);
  }

  bool incrementQuantity(String keyOrLocalId) {
    final index = _findCartIndex(keyOrLocalId);
    if (index == -1) return false;
    final current = cartItems[index];
    if (current.product.stockQuantity <= 0) {
      _showError('out_of_stock_error'.tr);
      return false;
    }
    final alreadyUsedBase = baseUnitsInCartFor(current.product.localId);
    if (alreadyUsedBase + current.unitFactor > current.product.stockQuantity) {
      _showError(
        'max_stock_reached_error'.trParams({
          'qty': '${current.product.stockQuantity}',
        }),
      );
      return false;
    }
    cartItems[index] = current.copyWith(quantity: current.quantity + 1);
    return true;
  }

  void decrementQuantity(String keyOrLocalId) {
    final index = _findCartIndex(keyOrLocalId);
    if (index == -1) return;
    final current = cartItems[index];
    if (current.quantity <= 1) {
      cartItems.removeAt(index);
    } else {
      cartItems[index] = current.copyWith(quantity: current.quantity - 1);
    }
  }

  void removeFromCart(String keyOrLocalId) {
    final index = _findCartIndex(keyOrLocalId);
    if (index != -1) {
      cartItems.removeAt(index);
    }
  }

  void clearCart() {
    cartItems.clear();
    discountAmount.value = 0.0;
    discountController.clear();
    customerNameController.clear();
    selectedCustomer.value = null;
    paymentMethod.value = 'Cash';
  }

  bool addByBarcode(String barcode) {
    final cleaned = barcode.trim().toLowerCase();
    if (cleaned.isEmpty || !Get.isRegistered<ProductController>()) {
      return false;
    }
    final products = Get.find<ProductController>().products;
    for (final product in products) {
      if (product.barcode?.trim().toLowerCase() == cleaned) {
        return addToCart(product);
      }
    }
    _showError('barcode_product_not_found'.tr);
    return false;
  }

  Future<InvoiceCreateResult?> checkout() async {
    if (cartItems.isEmpty || isCheckingOut.value) return null;

    final baseUsageByProduct = <String, int>{};
    for (final item in cartItems) {
      if (item.product.stockQuantity <= 0) {
        _showError('out_of_stock_error'.tr);
        return null;
      }
      final nextUsage =
          (baseUsageByProduct[item.product.localId] ?? 0) +
          item.effectiveBaseQuantity;
      baseUsageByProduct[item.product.localId] = nextUsage;
      if (nextUsage > item.product.stockQuantity) {
        _showError(
          'max_stock_reached_error'.trParams({
            'qty': '${item.product.stockQuantity}',
          }),
        );
        return null;
      }
    }

    final isCredit = paymentMethod.value == 'Credit' && canSellOnCredit;
    if (isCredit && customerNameController.text.trim().isEmpty) {
      _showError('val_customer_name_required'.tr);
      return null;
    }

    isCheckingOut.value = true;
    try {
      final invoiceItems = cartItems
          .map(
            (e) => InvoiceItemModel(
              productId: e.product.serverId,
              productName: e.isSecondary
                  ? '${e.product.name} (${e.product.secondaryUnitName})'
                  : e.product.name,
              quantity: e.effectiveBaseQuantity,
              unitPrice: e.lineTotal / e.effectiveBaseQuantity,
              unitCostPrice: e.product.costPrice,
              lineTotal: e.lineTotal,
            ),
          )
          .toList();

      final offlineInvoice = InvoiceModel.createOffline(
        items: invoiceItems,
        discount: effectiveDiscount,
        paymentMethod: isCredit ? 'Credit' : 'Cash',
        customerId: isCredit ? selectedCustomer.value?.id : null,
        customerName: isCredit ? customerNameController.text.trim() : null,
        cashierName: cashierName,
      );

      final result = await _invoiceRepository.createInvoice(
        offlineInvoice: offlineInvoice,
        isOnline: _network.isOnline.value,
      );

      // Deduct stock immediately locally and trigger low-stock alert if needed.
      final notif = Get.isRegistered<NotificationService>()
          ? Get.find<NotificationService>()
          : null;
      for (final entry in baseUsageByProduct.entries) {
        final stored = await _productLocalSource.getByLocalId(entry.key);
        if (stored != null) {
          final nextQty = (stored.stockQuantity - entry.value).clamp(
            0,
            2147483647,
          );
          await _productLocalSource.upsertProduct(
            stored.copyWith(
              stockQuantity: nextQty,
              updatedAt: DateTime.now(),
            ),
          );
          if (nextQty <= stored.minStockAlert) {
            await notif?.notifyLowStock(
              productName: stored.name,
              stockQuantity: nextQty,
            );
          }
        }
      }

      if (Get.isRegistered<ProductController>()) {
        await Get.find<ProductController>().fetchProducts(showLoader: false);
      }
      if (Get.isRegistered<InvoiceController>()) {
        await Get.find<InvoiceController>().refreshFromLocal();
      }
      if (Get.isRegistered<DashboardController>() && _network.isOnline.value) {
        await Get.find<DashboardController>().fetchSummary(showLoader: false);
      }

      clearCart();
      return result;
    } on ApiFailure catch (failure) {
      _showError(failure.message);
      return null;
    } catch (_) {
      _showError('invoice_issue_failed'.tr);
      return null;
    } finally {
      isCheckingOut.value = false;
    }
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
