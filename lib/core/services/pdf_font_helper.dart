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

  static const String _regularAssetPath = 'assets/fonts/Cairo-Regular.ttf';
  static const String _boldAssetPath = 'assets/fonts/Cairo-Bold.ttf';

  static final RegExp _arabicRegex = RegExp(r'[\u0600-\u06FF]');

  static PdfCairoFonts? _cachedFonts;

  static bool containsArabic(String text) => _arabicRegex.hasMatch(text);

  static pw.TextDirection directionFor(String text) =>
      containsArabic(text) ? pw.TextDirection.rtl : pw.TextDirection.ltr;

  /// Loads Cairo Regular & Bold from bundled local assets and caches them in memory.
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
  }) {
    final dir = directionFor(text);
    return pw.Directionality(
      textDirection: dir,
      child: pw.Text(
        text,
        textDirection: dir,
        textAlign: textAlign,
        style: style,
      ),
    );
  }
}
