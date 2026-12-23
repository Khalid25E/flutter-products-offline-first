import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../../core/network/api_error_handler.dart';
import '../../../../core/network/network_service.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/storage/token_storage_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/barcode_scanner_view.dart';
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

  PosCartItem copyWith({ProductModel? product, int? quantity}) => PosCartItem(
    product: product ?? this.product,
    quantity: quantity ?? this.quantity,
    useSecondaryUnit: useSecondaryUnit,
  );
}

class HeldCartModel {
  const HeldCartModel({
    required this.id,
    required this.items,
    required this.discountAmount,
    this.selectedDiscountPercent,
    required this.paymentMethod,
    this.selectedCustomer,
    required this.customerName,
    required this.heldAt,
  });

  final String id;
  final List<PosCartItem> items;
  final double discountAmount;
  final int? selectedDiscountPercent;
  final String paymentMethod;
  final CustomerModel? selectedCustomer;
  final String customerName;
  final DateTime heldAt;

  int get totalItemsCount =>
      items.fold<int>(0, (sum, item) => sum + item.quantity);

  double get subtotal =>
      items.fold<double>(0.0, (sum, item) => sum + item.lineTotal);

  double get effectiveDiscount {
    if (selectedDiscountPercent != null) {
      return double.parse(
        (subtotal * selectedDiscountPercent! / 100.0).toStringAsFixed(2),
      ).clamp(0.0, subtotal);
    }
    return discountAmount.clamp(0.0, subtotal);
  }

  double get total =>
      (subtotal - effectiveDiscount).clamp(0.0, double.infinity);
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

  static const int pageSize = 40;

  final cartItems = <PosCartItem>[].obs;
  final heldCarts = <HeldCartModel>[].obs;
  final searchQuery = ''.obs;
  final hasSearchText = false.obs;
  final visibleLimit = pageSize.obs;
  final paymentMethod = 'Cash'.obs;
  final discountAmount = 0.0.obs;
  final selectedDiscountPercent = RxnInt();
  final tenderedAmount = RxnDouble();
  final cartResetVersion = 0.obs;
  final isCheckingOut = false.obs;
  final customers = <CustomerModel>[].obs;
  final isLoadingCustomers = false.obs;
  final isCreatingCustomer = false.obs;
  final selectedCustomer = Rxn<CustomerModel>();

  Worker? _sessionWorker;
  Timer? _searchDebounce;
  String? _lastBarcodeCode;
  DateTime? _lastBarcodeAt;
  static const Duration _barcodeDebounce = Duration(milliseconds: 900);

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
    final percent = selectedDiscountPercent.value;
    if (percent != null) {
      final calculated = double.parse(
        (subtotal * percent / 100.0).toStringAsFixed(2),
      );
      return calculated.clamp(0.0, subtotal);
    }
    return discountAmount.value.clamp(0.0, subtotal);
  }

  double get finalTotal =>
      (subtotal - effectiveDiscount).clamp(0.0, double.infinity);

  bool get hasTenderedInput => tenderedAmount.value != null;

  bool get isTenderedShort =>
      hasTenderedInput && (tenderedAmount.value! + 0.001) < finalTotal;

  bool get isTenderedSufficient => hasTenderedInput && !isTenderedShort;

  double get cashChangeDue {
    final received = tenderedAmount.value;
    if (received == null || received < finalTotal) return 0.0;
    return double.parse((received - finalTotal).toStringAsFixed(2));
  }

  double get cashShortageDue {
    final received = tenderedAmount.value;
    if (received == null || received >= finalTotal) return 0.0;
    return double.parse((finalTotal - received).toStringAsFixed(2));
  }

  List<double> suggestedCashDenominations() {
    final total = finalTotal;
    if (total <= 0) return const [];

    const standardBills = <double>[
      5,
      10,
      20,
      50,
      100,
      200,
      500,
      1000,
      2000,
      5000,
      10000,
      20000,
      50000,
      100000,
    ];
    final candidates = <double>{};

    double roundStep;
    if (total < 50) {
      roundStep = 10;
    } else if (total < 200) {
      roundStep = 50;
    } else if (total < 1000) {
      roundStep = 100;
    } else if (total < 5000) {
      roundStep = 500;
    } else if (total < 20000) {
      roundStep = 1000;
    } else {
      roundStep = 5000;
    }

    final nextRound = ((total / roundStep).ceil() * roundStep).toDouble();
    if (nextRound > total) {
      candidates.add(nextRound);
    }
    final secondRound = nextRound + roundStep;
    if (secondRound > total) {
      candidates.add(secondRound);
    }

    for (final bill in standardBills) {
      if (bill > total) {
        candidates.add(bill);
      }
    }

    final sorted = candidates.toList()..sort();
    return sorted.take(3).toList();
  }

  int get totalItemsCount =>
      cartItems.fold<int>(0, (sum, item) => sum + item.quantity);

  @override
  void onInit() {
    super.onInit();
    _sessionWorker = ever(_tokenStorage.sessionVersion, (_) {
      if (!_tokenStorage.hasValidSession) {
        heldCarts.clear();
        clearCart();
      }
    });
  }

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

  List<ProductModel> get visibleProducts {
    final all = availableProducts;
    final limit = visibleLimit.value;
    if (all.length <= limit) return all;
    return all.take(limit).toList();
  }

  bool get hasMoreProducts => availableProducts.length > visibleLimit.value;

  void loadMoreProducts() {
    if (!hasMoreProducts) return;
    visibleLimit.value += pageSize;
  }

  @override
  void onClose() {
    _searchDebounce?.cancel();
    _sessionWorker?.dispose();
    heldCarts.clear();
    searchController.dispose();
    discountController.dispose();
    customerNameController.dispose();
    super.onClose();
  }

  void updateSearch(String value) {
    hasSearchText.value = value.isNotEmpty;
    _searchDebounce?.cancel();
    if (value.trim().isEmpty) {
      searchQuery.value = '';
      visibleLimit.value = pageSize;
      return;
    }
    _searchDebounce = Timer(const Duration(milliseconds: 250), () {
      searchQuery.value = value;
      visibleLimit.value = pageSize;
    });
  }

  void clearSearch() {
    _searchDebounce?.cancel();
    searchController.clear();
    hasSearchText.value = false;
    searchQuery.value = '';
    visibleLimit.value = pageSize;
  }

  void updateDiscount(String raw) {
    selectedDiscountPercent.value = null;
    const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
    var normalized = raw.trim().replaceAll(',', '.').replaceAll('٫', '.');
    for (var i = 0; i < arabicDigits.length; i++) {
      normalized = normalized.replaceAll(arabicDigits[i], i.toString());
    }
    final parsed = double.tryParse(normalized) ?? 0.0;
    if (parsed < 0) {
      discountAmount.value = 0.0;
      return;
    }
    if (subtotal > 0 && parsed > subtotal) {
      discountAmount.value = subtotal;
      _showError('discount_exceeds_subtotal_error'.tr);
      return;
    }
    discountAmount.value = parsed;
  }

  void applyDiscountPercent(int percent) {
    if (!canGiveDiscount || percent <= 0 || percent > 100) return;
    if (selectedDiscountPercent.value == percent) {
      clearDiscount();
      return;
    }
    selectedDiscountPercent.value = percent;
    final calculated = double.parse(
      (subtotal * percent / 100.0).toStringAsFixed(2),
    ).clamp(0.0, subtotal);
    discountAmount.value = calculated;
    discountController.text = calculated == calculated.roundToDouble()
        ? calculated.toStringAsFixed(0)
        : calculated.toStringAsFixed(2);
  }

  void clearDiscount() {
    selectedDiscountPercent.value = null;
    discountAmount.value = 0.0;
    discountController.clear();
  }

  void updateTenderedAmount(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      tenderedAmount.value = null;
      return;
    }
    const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
    var normalized = trimmed.replaceAll(',', '.').replaceAll('٫', '.');
    for (var i = 0; i < arabicDigits.length; i++) {
      normalized = normalized.replaceAll(arabicDigits[i], i.toString());
    }
    final parsed = double.tryParse(normalized);
    if (parsed == null || parsed < 0) {
      tenderedAmount.value = null;
      return;
    }
    tenderedAmount.value = parsed;
  }

  void setTenderedAmountValue(double? value) {
    tenderedAmount.value = value;
  }

  void setPaymentMethod(String method) {
    if (method == 'Credit' && !canSellOnCredit) return;
    paymentMethod.value = method;
    if (method == 'Credit') {
      tenderedAmount.value = null;
      cartResetVersion.value++;
      loadCustomersForPicker();
    } else {
      selectedCustomer.value = null;
    }
  }

  Future<void> loadCustomersForPicker() async {
    final repo = _customerRepository;
    if (repo == null) return;

    final cached = repo.getCachedCustomers();
    if (cached.isNotEmpty) {
      customers.assignAll(cached);
    }

    if (!_network.isOnline.value || isLoadingCustomers.value) {
      return;
    }
    isLoadingCustomers.value = true;
    try {
      final list = await repo.getCustomers();
      customers.assignAll(list);
    } catch (_) {
      // Keep cached customers or free-text customer entry if ledger cannot be fetched.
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

  int maxSelectableQuantityFor(PosCartItem item) {
    final otherBaseUsed =
        baseUnitsInCartFor(item.product.localId) - item.effectiveBaseQuantity;
    final availableBase = (item.product.stockQuantity - otherBaseUsed).clamp(
      0,
      item.product.stockQuantity,
    );
    return availableBase ~/ item.unitFactor;
  }

  bool setQuantity(String keyOrLocalId, int newQuantity) {
    final index = _findCartIndex(keyOrLocalId);
    if (index == -1) return false;
    final current = cartItems[index];
    if (newQuantity <= 0) {
      cartItems.removeAt(index);
      return true;
    }
    final maxAllowed = maxSelectableQuantityFor(current);
    if (newQuantity > maxAllowed) {
      _showError(
        'max_stock_reached_error'.trParams({
          'qty': '${current.product.stockQuantity}',
        }),
      );
      return false;
    }
    cartItems[index] = current.copyWith(quantity: newQuantity);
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
    selectedDiscountPercent.value = null;
    discountAmount.value = 0.0;
    discountController.clear();
    tenderedAmount.value = null;
    customerNameController.clear();
    selectedCustomer.value = null;
    paymentMethod.value = 'Cash';
    cartResetVersion.value++;
  }

  bool holdCurrentCart({bool silent = false}) {
    if (cartItems.isEmpty) return false;
    final held = HeldCartModel(
      id: 'held_${DateTime.now().microsecondsSinceEpoch}',
      items: cartItems.map((item) => item.copyWith()).toList(),
      discountAmount: discountAmount.value,
      selectedDiscountPercent: selectedDiscountPercent.value,
      paymentMethod: paymentMethod.value,
      selectedCustomer: selectedCustomer.value,
      customerName: customerNameController.text.trim(),
      heldAt: DateTime.now(),
    );
    heldCarts.insert(0, held);
    clearCart();
    if (!silent) {
      _showInfo('cart_held_success'.tr);
    }
    return true;
  }

  Future<bool> restoreHeldCart(String heldId) async {
    final idx = heldCarts.indexWhere((c) => c.id == heldId);
    if (idx == -1) return false;
    final target = heldCarts.removeAt(idx);

    // Safe swap: if current cart has items, park it automatically instead of discarding.
    if (cartItems.isNotEmpty) {
      holdCurrentCart(silent: true);
    } else {
      clearCart();
    }

    var stockAdjusted = false;
    final usedBaseByProduct = <String, int>{};
    final restoredItems = <PosCartItem>[];

    for (final item in target.items) {
      final latest =
          await _productLocalSource.getByLocalId(item.product.localId) ??
          item.product;
      final alreadyUsed = usedBaseByProduct[latest.localId] ?? 0;
      final remainingBase = (latest.stockQuantity - alreadyUsed).clamp(
        0,
        latest.stockQuantity,
      );
      final maxQtyForLine = remainingBase ~/ item.unitFactor;

      if (maxQtyForLine <= 0) {
        stockAdjusted = true;
        continue;
      }

      final clampedQty = item.quantity > maxQtyForLine
          ? maxQtyForLine
          : item.quantity;
      if (clampedQty != item.quantity) {
        stockAdjusted = true;
      }

      final restoredLine = PosCartItem(
        product: latest,
        quantity: clampedQty,
        useSecondaryUnit: item.isSecondary,
      );
      usedBaseByProduct[latest.localId] =
          alreadyUsed + restoredLine.effectiveBaseQuantity;
      restoredItems.add(restoredLine);
    }

    cartItems.assignAll(restoredItems);
    paymentMethod.value =
        (target.paymentMethod == 'Credit' && canSellOnCredit)
        ? 'Credit'
        : 'Cash';
    selectedCustomer.value = target.selectedCustomer;
    customerNameController.text = target.customerName;

    if (canGiveDiscount) {
      selectedDiscountPercent.value = target.selectedDiscountPercent;
      final clampedDiscount = target.discountAmount.clamp(0.0, subtotal);
      discountAmount.value = clampedDiscount;
      if (clampedDiscount > 0) {
        discountController.text =
            clampedDiscount == clampedDiscount.roundToDouble()
            ? clampedDiscount.toStringAsFixed(0)
            : clampedDiscount.toStringAsFixed(2);
      }
    }
    cartResetVersion.value++;

    if (stockAdjusted) {
      _showInfo('held_cart_stock_adjusted'.tr);
    } else {
      _showInfo('held_cart_restored_success'.tr);
    }
    return true;
  }

  void deleteHeldCart(String heldId) {
    heldCarts.removeWhere((c) => c.id == heldId);
  }

  ContinuousScanResult scanBarcodeContinuous(String barcode) {
    final cleaned = barcode.trim().toLowerCase();
    if (cleaned.isEmpty || !Get.isRegistered<ProductController>()) {
      return ContinuousScanResult(
        added: false,
        message: 'barcode_product_not_found'.tr,
        cartCount: totalItemsCount,
      );
    }

    final products = Get.find<ProductController>().products;
    ProductModel? matched;
    for (final product in products) {
      if (product.barcode?.trim().toLowerCase() == cleaned) {
        matched = product;
        break;
      }
    }

    if (matched == null) {
      return ContinuousScanResult(
        added: false,
        message: 'barcode_product_not_found'.tr,
        cartCount: totalItemsCount,
      );
    }

    if (matched.stockQuantity <= 0) {
      return ContinuousScanResult(
        added: false,
        message: 'out_of_stock_error'.tr,
        cartCount: totalItemsCount,
      );
    }

    final alreadyInCart = baseUnitsInCartFor(matched.localId);
    if (alreadyInCart + 1 > matched.stockQuantity) {
      return ContinuousScanResult(
        added: false,
        message: 'max_stock_reached_error'.trParams({
          'qty': '${matched.stockQuantity}',
        }),
        cartCount: totalItemsCount,
      );
    }

    final targetKey = '${matched.localId}_base';
    final index = cartItems.indexWhere((item) => item.cartKey == targetKey);
    if (index != -1) {
      cartItems[index] = cartItems[index].copyWith(
        quantity: cartItems[index].quantity + 1,
      );
    } else {
      cartItems.add(PosCartItem(product: matched, quantity: 1));
    }

    return ContinuousScanResult(
      added: true,
      message: matched.name,
      cartCount: totalItemsCount,
    );
  }

  bool addByBarcode(String barcode) {
    final cleaned = barcode.trim().toLowerCase();
    if (cleaned.isEmpty || !Get.isRegistered<ProductController>()) {
      return false;
    }
    final now = DateTime.now();
    if (_lastBarcodeCode == cleaned &&
        _lastBarcodeAt != null &&
        now.difference(_lastBarcodeAt!) < _barcodeDebounce) {
      return false;
    }
    final products = Get.find<ProductController>().products;
    for (final product in products) {
      if (product.barcode?.trim().toLowerCase() == cleaned) {
        final added = addToCart(product);
        if (added) {
          _lastBarcodeCode = cleaned;
          _lastBarcodeAt = now;
          HapticFeedback.mediumImpact();
          SystemSound.play(SystemSoundType.click);
        }
        return added;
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
              productKey: stored.localId,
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

  void _showInfo(String message) {
    if (Get.testMode && Get.overlayContext == null) return;
    Get.snackbar(
      'success_title'.tr,
      message,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
      backgroundColor: AppTheme.primaryColor,
      colorText: Colors.white,
      duration: const Duration(seconds: 2),
    );
  }
}
