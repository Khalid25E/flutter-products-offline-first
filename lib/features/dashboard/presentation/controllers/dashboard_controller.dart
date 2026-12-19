import 'package:get/get.dart';

import '../../../../core/network/api_error_handler.dart';
import '../../../../core/network/network_service.dart';
import '../../../../core/storage/token_storage_service.dart';
import '../../data/models/dashboard_summary_model.dart';
import '../../data/repositories/dashboard_repository.dart';

class DashboardController extends GetxController {
  DashboardController({
    required this._repository,
    required this._tokenStorage,
    required this._network,
  });

  final DashboardRepository _repository;
  final TokenStorageService _tokenStorage;
  final NetworkService _network;

  final summary = DashboardSummaryModel.empty().obs;
  final isLoading = false.obs;
  final isShowingCached = false.obs;
  final errorMessage = ''.obs;

  Worker? _networkWorker;

  String get storeName {
    final name = _tokenStorage.storeName;
    return (name != null && name.isNotEmpty) ? name : 'app_name'.tr;
  }

  String get displayRole =>
      _tokenStorage.isOwner ? 'role_owner'.tr : 'role_cashier'.tr;

  String get currency => _tokenStorage.currency;

  @override
  void onInit() {
    super.onInit();
    _networkWorker = ever(_network.isOnline, (bool online) {
      if (online && _tokenStorage.isOwner) {
        fetchSummary(showLoader: false);
      }
    });
    if (_tokenStorage.isOwner) {
      fetchSummary();
    }
  }

  @override
  void onClose() {
    _networkWorker?.dispose();
    super.onClose();
  }

  Future<void> fetchSummary({bool showLoader = true}) async {
    errorMessage.value = '';

    final cached = _repository.getCachedSummary();
    if (cached != null) {
      summary.value = cached;
      isShowingCached.value = !_network.isOnline.value;
    }

    if (!_network.isOnline.value || !_tokenStorage.hasValidSession) {
      isShowingCached.value = cached != null;
      return;
    }

    final shouldShow = showLoader && cached == null;
    if (shouldShow) isLoading.value = true;

    try {
      final remote = await _repository.fetchRemoteSummary();
      summary.value = remote;
      isShowingCached.value = false;
    } on ApiFailure catch (failure) {
      if (cached == null) {
        errorMessage.value = failure.message;
      } else {
        isShowingCached.value = true;
      }
    } catch (_) {
      if (cached == null) {
        errorMessage.value = 'err_unexpected'.tr;
      } else {
        isShowingCached.value = true;
      }
    } finally {
      if (shouldShow) isLoading.value = false;
    }
  }
}
