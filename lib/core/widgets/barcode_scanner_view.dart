import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../theme/app_theme.dart';

class ContinuousScanResult {
  const ContinuousScanResult({
    required this.added,
    required this.message,
    required this.cartCount,
  });

  final bool added;
  final String message;
  final int cartCount;
}

class BarcodeScannerView extends StatefulWidget {
  const BarcodeScannerView({
    super.key,
    this.enableContinuousMode = false,
    this.initialContinuousMode = false,
    this.initialCartCount = 0,
    this.onContinuousScan,
    this.debugBarcodeStream,
  });

  final bool enableContinuousMode;
  final bool initialContinuousMode;
  final int initialCartCount;
  final FutureOr<ContinuousScanResult> Function(String barcode)?
      onContinuousScan;
  final Stream<String>? debugBarcodeStream;

  @override
  State<BarcodeScannerView> createState() => _BarcodeScannerViewState();
}

class _BarcodeScannerViewState extends State<BarcodeScannerView> {
  MobileScannerController? _scannerController;
  StreamSubscription<String>? _debugSub;

  bool _hasPopped = false;
  bool _torchEnabled = false;
  late bool _isContinuousMode;
  late int _cartCount;
  ContinuousScanResult? _lastResult;

  static const MethodChannel _beepChannel = MethodChannel(
    'com.cashierak/scanner_beep',
  );
  static String? _lastScannedCode;
  static DateTime? _lastScannedAt;
  static const Duration _debounceWindow = Duration(milliseconds: 900);

  static Future<void> _playScannerBeep() async {
    try {
      await _beepChannel.invokeMethod<void>('playBeep');
    } catch (_) {
      try {
        await SystemSound.play(SystemSoundType.click);
      } catch (_) {
        // Ignore sound failures in headless test environments.
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _isContinuousMode =
        widget.enableContinuousMode && widget.initialContinuousMode;
    _cartCount = widget.initialCartCount;

    if (widget.debugBarcodeStream != null) {
      _debugSub = widget.debugBarcodeStream!.listen(_processBarcodeValue);
    } else {
      _scannerController = MobileScannerController(
        detectionSpeed: DetectionSpeed.normal,
      );
    }
  }

  @override
  void dispose() {
    _debugSub?.cancel();
    _scannerController?.dispose();
    super.dispose();
  }

  void _handleDetection(BarcodeCapture capture) {
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue?.trim();
      if (value != null && value.isNotEmpty) {
        _processBarcodeValue(value);
        return;
      }
    }
  }

  Future<void> _processBarcodeValue(String rawValue) async {
    final value = rawValue.trim();
    if (value.isEmpty || _hasPopped) return;

    final now = DateTime.now();
    if (_lastScannedCode == value &&
        _lastScannedAt != null &&
        now.difference(_lastScannedAt!) < _debounceWindow) {
      return;
    }
    _lastScannedCode = value;
    _lastScannedAt = now;

    HapticFeedback.mediumImpact();
    unawaited(_playScannerBeep());

    if (_isContinuousMode && widget.onContinuousScan != null) {
      final result = await widget.onContinuousScan!(value);
      if (!mounted) return;
      setState(() {
        _lastResult = result;
        _cartCount = result.cartCount;
      });
      return;
    }

    _hasPopped = true;
    if (mounted) {
      Navigator.of(context).pop(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('barcode_scanner_title'.tr),
        actions: [
          if (_scannerController != null) ...[
            IconButton(
              tooltip: 'toggle_flash'.tr,
              onPressed: () async {
                await _scannerController!.toggleTorch();
                if (mounted) {
                  setState(() => _torchEnabled = !_torchEnabled);
                }
              },
              icon: Icon(
                _torchEnabled
                    ? Icons.flash_on_rounded
                    : Icons.flash_off_outlined,
              ),
            ),
            IconButton(
              tooltip: 'switch_camera'.tr,
              onPressed: _scannerController!.switchCamera,
              icon: const Icon(Icons.cameraswitch_outlined),
            ),
          ],
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_scannerController != null)
            MobileScanner(
              controller: _scannerController!,
              onDetect: _handleDetection,
            )
          else
            const ColoredBox(color: Colors.black87),
          IgnorePointer(
            child: Center(
              child: Container(
                width: 260,
                height: 170,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _lastResult == null
                        ? colorScheme.primary
                        : (_lastResult!.added
                              ? AppTheme.successColor
                              : AppTheme.errorColor),
                    width: 3,
                  ),
                ),
              ),
            ),
          ),
          if (widget.enableContinuousMode)
            Positioned(
              top: 14,
              left: 16,
              right: 16,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _isContinuousMode
                          ? AppTheme.successColor
                          : Colors.white24,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.repeat_rounded,
                        size: 18,
                        color: _isContinuousMode
                            ? AppTheme.successColor
                            : Colors.white70,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'continuous_scan_label'.tr,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Switch(
                        key: const Key('continuous_scan_switch'),
                        value: _isContinuousMode,
                        activeTrackColor: AppTheme.successColor,
                        onChanged: (value) {
                          setState(() => _isContinuousMode = value);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (_isContinuousMode)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                decoration: BoxDecoration(
                  color: colorScheme.surface.withValues(alpha: 0.96),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 16,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(
                              _lastResult == null
                                  ? Icons.qr_code_scanner_rounded
                                  : (_lastResult!.added
                                        ? Icons.check_circle_rounded
                                        : Icons.error_outline_rounded),
                              color: _lastResult == null
                                  ? colorScheme.primary
                                  : (_lastResult!.added
                                        ? AppTheme.successColor
                                        : colorScheme.error),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _lastResult == null
                                    ? 'continuous_scan_ready_hint'.tr
                                    : (_lastResult!.added
                                          ? 'continuous_scan_added_prefix'
                                                .trParams({
                                                  'name': _lastResult!.message,
                                                })
                                          : _lastResult!.message),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: _lastResult == null
                                      ? colorScheme.onSurface
                                      : (_lastResult!.added
                                            ? AppTheme.successColor
                                            : colorScheme.error),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.primary.withValues(
                                  alpha: 0.12,
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'continuous_scan_cart_badge'.trParams({
                                  'count': '$_cartCount',
                                }),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: colorScheme.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          key: const Key('continuous_scan_done_btn'),
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.check_rounded),
                          label: Text('done_button'.tr),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )
          else
            Positioned(
              left: 24,
              right: 24,
              bottom: 36,
              child: SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    'barcode_scanner_hint'.tr,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
