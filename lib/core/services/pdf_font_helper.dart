import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:pdf/widgets.dart' as pw;

class PdfCairoFonts {
  const PdfCairoFonts({
    required this.regular,
    required this.bold,
  });

  final pw.Font regular;
  final pw.Font bold;
}

class PdfFontHelper {
  PdfFontHelper._();

  // Static TTF fonts (non-variable) bundled locally for 100% offline PDF export.
  static const String _regularAssetPath = 'assets/fonts/Tajawal-Regular.ttf';
  static const String _boldAssetPath = 'assets/fonts/Tajawal-Bold.ttf';

  static final RegExp _arabicRegex = RegExp(r'[\u0600-\u06FF]');

  static PdfCairoFonts? _cachedFonts;
  static String? _cachedEmbeddedFontCss;

  static bool containsArabic(String text) => _arabicRegex.hasMatch(text);

  static pw.TextDirection directionFor(String text) =>
      containsArabic(text) ? pw.TextDirection.rtl : pw.TextDirection.ltr;

  /// Escapes dynamic text safely for HTML/WebView PDF rendering.
  static String escapeHtml(String input) {
    return input
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&#39;');
  }

  /// Formats store currency cleanly for PDF output across all 12 supported currencies.
  /// - English (!isArabic): international ISO codes (YER, SAR, AED, ...).
  /// - Arabic (isArabic): clear Arabic names without overlapping dots (ريال يمني, ريال سعودي, درهم, ...).
  static String formatPdfCurrency(String currency, bool isArabic) {
    final trimmed = currency.trim();
    if (!isArabic) {
      return switch (trimmed) {
        'ر.ي' || 'YER' => 'YER',
        'ر.س' || 'SAR' => 'SAR',
        'د.إ' || 'AED' => 'AED',
        'ر.ق' || 'QAR' => 'QAR',
        'د.ك' || 'KWD' => 'KWD',
        'د.ب' || 'BHD' => 'BHD',
        'ر.ع' || 'OMR' => 'OMR',
        'ج.م' || 'EGP' => 'EGP',
        'د.أ' || 'JOD' => 'JOD',
        'د.ع' || 'IQD' => 'IQD',
        r'$' || 'USD' => 'USD',
        '€' || 'EUR' => 'EUR',
        _ => trimmed,
      };
    }

    return switch (trimmed) {
      'ر.ي' || 'YER' => 'ريال يمني',
      'ر.س' || 'SAR' => 'ريال سعودي',
      'د.إ' || 'AED' => 'درهم',
      'ر.ق' || 'QAR' => 'ريال قطري',
      'د.ك' || 'KWD' => 'دينار',
      'د.ب' || 'BHD' => 'دينار',
      'ر.ع' || 'OMR' => 'ريال عماني',
      'ج.م' || 'EGP' => 'جنيه',
      'د.أ' || 'JOD' => 'دينار',
      'د.ع' || 'IQD' => 'دينار',
      r'$' || 'USD' => r'$',
      '€' || 'EUR' => '€',
      _ => trimmed,
    };
  }

  /// Loads Tajawal Regular & Bold as Base64 `@font-face` CSS for 100% offline
  /// native WebView/HarfBuzz HTML-to-PDF rendering without any network dependency.
  static Future<String> loadEmbeddedFontCss() async {
    final existing = _cachedEmbeddedFontCss;
    if (existing != null) return existing;

    try {
      final regularData = await rootBundle.load(_regularAssetPath);
      final boldData = await rootBundle.load(_boldAssetPath);

      final regularB64 = base64Encode(
        regularData.buffer.asUint8List(
          regularData.offsetInBytes,
          regularData.lengthInBytes,
        ),
      );
      final boldB64 = base64Encode(
        boldData.buffer.asUint8List(
          boldData.offsetInBytes,
          boldData.lengthInBytes,
        ),
      );

      final css = '''
@font-face {
  font-family: 'CashierakArabic';
  src: url('data:font/ttf;base64,$regularB64') format('truetype');
  font-weight: 400;
  font-style: normal;
}
@font-face {
  font-family: 'CashierakArabic';
  src: url('data:font/ttf;base64,$boldB64') format('truetype');
  font-weight: 700;
  font-style: normal;
}
''';
      _cachedEmbeddedFontCss = css;
      return css;
    } catch (_) {
      // Fallback to native system Arabic font if asset loading is unavailable.
      return '';
    }
  }

  /// Loads static Arabic + Latin TTF fonts for fallback `package:pdf` rendering
  /// (used in headless unit tests and non-mobile environments).
  static Future<PdfCairoFonts> loadCairoFonts() async {
    final existing = _cachedFonts;
    if (existing != null) return existing;

    final regularData = await rootBundle.load(_regularAssetPath);
    final boldData = await rootBundle.load(_boldAssetPath);

    final fonts = PdfCairoFonts(
      regular: pw.Font.ttf(regularData),
      bold: pw.Font.ttf(boldData),
    );
    _cachedFonts = fonts;
    return fonts;
  }

  static pw.Widget smartText(
    String text, {
    pw.TextStyle? style,
    pw.TextAlign? textAlign,
    int? maxLines,
  }) {
    final dir = directionFor(text);
    return pw.Directionality(
      textDirection: dir,
      child: pw.Text(
        text,
        textDirection: dir,
        textAlign: textAlign,
        maxLines: maxLines,
        style: style,
      ),
    );
  }
}
