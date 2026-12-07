import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:get/get.dart';

import '../config/api_config.dart';

class NetworkService extends GetxService {
  NetworkService({
    Connectivity? connectivity,
    Dio? probeDio,
    this._autoStart = true,
  }) : _connectivity = connectivity ?? Connectivity(),
       _probeDio =
           probeDio ??
           Dio(
             BaseOptions(
               connectTimeout: const Duration(seconds: 5),
               receiveTimeout: const Duration(seconds: 5),
               sendTimeout: const Duration(seconds: 5),
               validateStatus: (status) => status != null && status < 500,
             ),
           );

  final Connectivity _connectivity;
  final Dio _probeDio;
  final bool _autoStart;

  final RxBool isOnline = true.obs;
  final RxBool justReconnected = false.obs;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  Timer? _reconnectedTimer;

  @override
  void onInit() {
    super.onInit();
    if (!_autoStart) return;

    _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
      _handleConnectivityChange,
    );
    unawaited(refreshConnectionStatus());
  }

  Future<bool> refreshConnectionStatus() async {
    try {
      final results = await _connectivity.checkConnectivity();
      return _handleConnectivityChange(results);
    } catch (_) {
      final reachable = await _hasRealServerAccess();
      _updateStatus(reachable);
      return reachable;
    }
  }

  Future<bool> _handleConnectivityChange(
    List<ConnectivityResult> results,
  ) async {
    final hasTransport = results.any(
      (result) => result != ConnectivityResult.none,
    );

    if (!hasTransport) {
      _updateStatus(false);
      return false;
    }

    final reachable = await _hasRealServerAccess();
    _updateStatus(reachable);
    return reachable;
  }

  Future<bool> _hasRealServerAccess() async {
    try {
      final response = await _probeDio.head(ApiConfig.baseUrl);
      final statusCode = response.statusCode;
      return statusCode != null && statusCode < 500;
    } on DioException {
      return false;
    } catch (_) {
      return false;
    }
  }

  void _updateStatus(bool nextOnline) {
    final wasOnline = isOnline.value;
    if (wasOnline == nextOnline) return;

    isOnline.value = nextOnline;

    if (!wasOnline && nextOnline) {
      justReconnected.value = true;
      _reconnectedTimer?.cancel();
      _reconnectedTimer = Timer(const Duration(seconds: 3), () {
        justReconnected.value = false;
      });
    } else if (!nextOnline) {
      _reconnectedTimer?.cancel();
      justReconnected.value = false;
    }
  }

  @override
  void onClose() {
    _connectivitySubscription?.cancel();
    _reconnectedTimer?.cancel();
    super.onClose();
  }
}
