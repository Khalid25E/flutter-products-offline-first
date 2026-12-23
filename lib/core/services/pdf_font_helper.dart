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

  // Static TTF fonts (non-variable) fully compatible with package:pdf Arabic shaping.
  static const String _regularAssetPath = 'assets/fonts/Tajawal-Regular.ttf';
  static const String _boldAssetPath = 'assets/fonts/Tajawal-Bold.ttf';

  static final RegExp _arabicRegex = RegExp(r'[\u0600-\u06FF]');

  static PdfCairoFonts? _cachedFonts;

  static bool containsArabic(String text) => _arabicRegex.hasMatch(text);

  static pw.TextDirection directionFor(String text) =>
      containsArabic(text) ? pw.TextDirection.rtl : pw.TextDirection.ltr;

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

  /// Loads static Arabic + Latin TTF fonts from bundled local assets and caches them in memory.
  /// Works 100% offline from the very first PDF export.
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
