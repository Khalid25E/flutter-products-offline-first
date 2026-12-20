import 'dart:io';
import 'dart:typed_data';

import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:permission_handler/permission_handler.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:printing/printing.dart';

import '../../../../core/services/app_settings_service.dart';
import '../../../../core/services/pdf_font_helper.dart';
import '../../../invoices/data/models/invoice_model.dart';

enum ThermalPaperWidth {
  mm58(58, 384),
  mm80(80, 576);

  const ThermalPaperWidth(this.millimeters, this.dotWidth);

  final int millimeters;
  final int dotWidth;

  static ThermalPaperWidth fromMm(int? mm) =>
      mm == 80 ? ThermalPaperWidth.mm80 : ThermalPaperWidth.mm58;
}

class ThermalPrinterDevice {
  const ThermalPrinterDevice({
    required this.name,
    required this.macAddress,
  });

  final String name;
  final String macAddress;
}

enum ThermalPrintStatus {
  success,
  noPrinterConfigured,
  permissionDenied,
  bluetoothDisabled,
  connectionFailed,
  printFailed,
}

class ThermalPrinterService extends GetxService {
  ThermalPrinterService({
    GetStorage? storage,
    bool useMemoryStore = false,
  }) : _useMemoryStore = useMemoryStore,
       _storage = useMemoryStore
           ? null
           : (storage ?? GetStorage(AppSettingsService.boxName));

  static const String _paperMmKey = 'thermal_printer_paper_mm';
  static const String _printerNameKey = 'thermal_printer_name';
  static const String _printerMacKey = 'thermal_printer_mac';

  final bool _useMemoryStore;
  final GetStorage? _storage;
  final Map<String, dynamic> _mem = {};

  T? _read<T>(String key) {
    final val = _useMemoryStore ? _mem[key] : _storage?.read<dynamic>(key);
    return val is T ? val : null;
  }

  Future<void> _write(String key, dynamic value) async {
    if (_useMemoryStore) {
      if (value == null) {
        _mem.remove(key);
      } else {
        _mem[key] = value;
      }
      return;
    }
    if (value == null) {
      await _storage?.remove(key);
    } else {
      await _storage?.write(key, value);
    }
  }

  ThermalPaperWidth get paperWidth =>
      ThermalPaperWidth.fromMm(_read<int>(_paperMmKey));

  String? get savedPrinterName => _read<String>(_printerNameKey);

  String? get savedPrinterMac => _read<String>(_printerMacKey);

  bool get hasSavedPrinter {
    final mac = savedPrinterMac;
    return mac != null && mac.trim().isNotEmpty;
  }

  Future<void> savePaperWidth(ThermalPaperWidth width) =>
      _write(_paperMmKey, width.millimeters);

  Future<void> saveDefaultPrinter(ThermalPrinterDevice device) async {
    await _write(_printerNameKey, device.name.trim());
    await _write(_printerMacKey, device.macAddress.trim());
  }

  Future<void> clearDefaultPrinter() async {
    await _write(_printerNameKey, null);
    await _write(_printerMacKey, null);
  }

  Future<bool> ensureBluetoothPermissions() async {
    try {
      if (Platform.isAndroid) {
        final statuses = await [
          Permission.bluetoothConnect,
          Permission.bluetoothScan,
        ].request();
        final connectOk =
            statuses[Permission.bluetoothConnect]?.isGranted ?? true;
        final scanOk = statuses[Permission.bluetoothScan]?.isGranted ?? true;
        if (connectOk && scanOk) return true;
      }
      return await PrintBluetoothThermal.isPermissionBluetoothGranted;
    } catch (_) {
      return false;
    }
  }

  Future<bool> isBluetoothEnabled() async {
    try {
      return await PrintBluetoothThermal.bluetoothEnabled;
    } catch (_) {
      return false;
    }
  }

  Future<List<ThermalPrinterDevice>> getPairedPrinters() async {
    try {
      final devices = await PrintBluetoothThermal.pairedBluetooths;
      return devices
          .map(
            (d) => ThermalPrinterDevice(
              name: d.name.trim().isNotEmpty ? d.name.trim() : d.macAdress,
              macAddress: d.macAdress,
            ),
          )
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static String _fmt(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);

  static String _fmtDate(DateTime date) {
    final h = date.hour.toString().padLeft(2, '0');
    final m = date.minute.toString().padLeft(2, '0');
    return '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')} $h:$m';
  }

  /// Generates a narrow thermal-roll PDF (58mm or 80mm) using bundled local Cairo fonts
  /// so Arabic text is shaped & connected 100% accurately before rasterization.
  Future<Uint8List> buildThermalReceiptPdf({
    required InvoiceModel invoice,
    required String storeName,
    required String currency,
    required ThermalPaperWidth width,
  }) async {
    final fonts = await PdfFontHelper.loadCairoFonts();
    final isArabicLocale = Get.locale?.languageCode != 'en';
    final pageDirection = isArabicLocale
        ? pw.TextDirection.rtl
        : pw.TextDirection.ltr;

    final is58 = width == ThermalPaperWidth.mm58;
    final pageWidth = width.millimeters * PdfPageFormat.mm;
    final baseFontSize = is58 ? 8.5 : 10.0;
    final titleFontSize = is58 ? 13.0 : 15.5;

    final baseStyle = pw.TextStyle(
      font: fonts.regular,
      fontBold: fonts.bold,
      fontSize: baseFontSize,
      color: PdfColors.black,
    );
    final boldStyle = pw.TextStyle(
      font: fonts.bold,
      fontBold: fonts.bold,
      fontWeight: pw.FontWeight.bold,
      fontSize: baseFontSize,
      color: PdfColors.black,
    );

    final pdf = pw.Document(
      theme: pw.ThemeData.withFont(base: fonts.regular, bold: fonts.bold),
    );

    final paymentLabel = invoice.isCredit
        ? 'payment_credit'.tr
        : 'payment_cash'.tr;

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(
          pageWidth,
          double.infinity,
          marginAll: is58 ? 2.5 * PdfPageFormat.mm : 3.5 * PdfPageFormat.mm,
        ),
        textDirection: pageDirection,
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          mainAxisSize: pw.MainAxisSize.min,
          children: [
            pw.Center(
              child: PdfFontHelper.smartText(
                storeName,
                style: boldStyle.copyWith(fontSize: titleFontSize),
                textAlign: pw.TextAlign.center,
              ),
            ),
            pw.SizedBox(height: 2),
            pw.Center(
              child: PdfFontHelper.smartText(
                '${'invoice_label'.tr} ${invoice.displayNumber}',
                style: boldStyle.copyWith(fontSize: baseFontSize + 0.5),
                textAlign: pw.TextAlign.center,
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Divider(thickness: 0.8, color: PdfColors.black),
            _thermalRow(
              'date_label'.tr,
              _fmtDate(invoice.createdAt),
              baseStyle,
              boldStyle,
            ),
            _thermalRow(
              'payment_method_label'.tr,
              paymentLabel,
              baseStyle,
              boldStyle,
            ),
            if (invoice.customerName != null &&
                invoice.customerName!.isNotEmpty)
              _thermalRow(
                'customer_name_label'.tr,
                invoice.customerName!,
                baseStyle,
                boldStyle,
              ),
            pw.Divider(thickness: 0.8, color: PdfColors.black),
            ...invoice.items.map(
              (item) => pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 2),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Expanded(
                      child: PdfFontHelper.smartText(
                        '${item.productName} × ${item.quantity}',
                        style: boldStyle,
                      ),
                    ),
                    pw.SizedBox(width: 4),
                    PdfFontHelper.smartText(
                      '${_fmt(item.lineTotal)} $currency',
                      style: boldStyle,
                    ),
                  ],
                ),
              ),
            ),
            pw.Divider(thickness: 0.8, color: PdfColors.black),
            _thermalRow(
              'subtotal_label'.tr,
              '${_fmt(invoice.subtotal)} $currency',
              baseStyle,
              boldStyle,
            ),
            if (invoice.discount > 0)
              _thermalRow(
                'discount_label'.tr,
                '- ${_fmt(invoice.discount)} $currency',
                baseStyle,
                boldStyle,
              ),
            pw.SizedBox(height: 2),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                PdfFontHelper.smartText(
                  'final_total_label'.tr,
                  style: boldStyle.copyWith(fontSize: baseFontSize + 2),
                ),
                PdfFontHelper.smartText(
                  '${_fmt(invoice.total)} $currency',
                  style: boldStyle.copyWith(fontSize: baseFontSize + 2.5),
                ),
              ],
            ),
            pw.SizedBox(height: 8),
            pw.Center(
              child: PdfFontHelper.smartText(
                'receipt_thank_you'.tr,
                style: baseStyle,
                textAlign: pw.TextAlign.center,
              ),
            ),
            pw.SizedBox(height: 6),
          ],
        ),
      ),
    );

    return pdf.save();
  }

  pw.Widget _thermalRow(
    String label,
    String value,
    pw.TextStyle baseStyle,
    pw.TextStyle boldStyle,
  ) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          PdfFontHelper.smartText(label, style: baseStyle),
          pw.SizedBox(width: 4),
          pw.Flexible(
            child: PdfFontHelper.smartText(value, style: boldStyle),
          ),
        ],
      ),
    );
  }

  Future<List<int>> rasterizePdfToEscPos({
    required Uint8List pdfBytes,
    required ThermalPaperWidth width,
  }) async {
    final profile = await CapabilityProfile.load();
    final paperSize = width == ThermalPaperWidth.mm80
        ? PaperSize.mm80
        : PaperSize.mm58;
    final generator = Generator(paperSize, profile);
    final bytes = <int>[];
    bytes.addAll(generator.reset());

    await for (final page in Printing.raster(pdfBytes, dpi: 203)) {
      final pngBytes = await page.toPng();
      final decoded = img.decodePng(pngBytes);
      if (decoded == null) continue;

      final resized = img.copyResize(
        decoded,
        width: width.dotWidth,
        interpolation: img.Interpolation.average,
      );

      // Slice tall receipts into 350px chunks so Bluetooth printer buffers stay stable.
      const chunkHeight = 350;
      for (var y = 0; y < resized.height; y += chunkHeight) {
        final h = (y + chunkHeight > resized.height)
            ? (resized.height - y)
            : chunkHeight;
        final chunk = img.copyCrop(
          resized,
          x: 0,
          y: y,
          width: resized.width,
          height: h,
        );
        bytes.addAll(generator.imageRaster(chunk, align: PosAlign.center));
      }
    }

    bytes.addAll(generator.feed(2));
    bytes.addAll(generator.cut());
    return bytes;
  }

  Future<ThermalPrintStatus> printInvoice({
    required InvoiceModel invoice,
    required String storeName,
    required String currency,
  }) async {
    final mac = savedPrinterMac;
    if (mac == null || mac.trim().isEmpty) {
      return ThermalPrintStatus.noPrinterConfigured;
    }

    final permitted = await ensureBluetoothPermissions();
    if (!permitted) return ThermalPrintStatus.permissionDenied;

    final enabled = await isBluetoothEnabled();
    if (!enabled) return ThermalPrintStatus.bluetoothDisabled;

    try {
      final alreadyConnected = await PrintBluetoothThermal.connectionStatus;
      if (alreadyConnected) {
        await PrintBluetoothThermal.disconnect;
      }
      final connected = await PrintBluetoothThermal.connect(
        macPrinterAddress: mac,
      );
      if (!connected) {
        return ThermalPrintStatus.connectionFailed;
      }

      final pdfBytes = await buildThermalReceiptPdf(
        invoice: invoice,
        storeName: storeName,
        currency: currency,
        width: paperWidth,
      );
      final escPosBytes = await rasterizePdfToEscPos(
        pdfBytes: pdfBytes,
        width: paperWidth,
      );

      final printed = await PrintBluetoothThermal.writeBytes(escPosBytes);
      return printed
          ? ThermalPrintStatus.success
          : ThermalPrintStatus.printFailed;
    } catch (_) {
      return ThermalPrintStatus.printFailed;
    }
  }

  Future<ThermalPrintStatus> printTestReceipt({
    required String storeName,
    required String currency,
  }) {
    final sampleInvoice = InvoiceModel(
      localId: 'test_receipt',
      clientInvoiceId: 'TEST-001',
      invoiceNumber: 'TEST-001',
      subtotal: 150,
      discount: 0,
      total: 150,
      paymentMethod: 'Cash',
      isPaid: true,
      items: [
        InvoiceItemModel(
          productName: 'printer_test_sample_item'.tr,
          quantity: 1,
          unitPrice: 150,
          lineTotal: 150,
        ),
      ],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    return printInvoice(
      invoice: sampleInvoice,
      storeName: storeName,
      currency: currency,
    );
  }
}
