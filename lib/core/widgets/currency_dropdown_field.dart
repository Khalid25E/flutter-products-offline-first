import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CurrencyOption {
  const CurrencyOption({
    required this.flag,
    required this.nameAr,
    required this.nameEn,
    required this.symbol,
  });

  final String flag;
  final String nameAr;
  final String nameEn;
  final String symbol;

  String displayName(bool isArabic) => isArabic ? nameAr : nameEn;
}

class CurrencyDropdownField extends StatelessWidget {
  const CurrencyDropdownField({
    super.key,
    required this.selectedSymbol,
    required this.onChanged,
    this.labelText,
  });

  final String selectedSymbol;
  final ValueChanged<String> onChanged;
  final String? labelText;

  static const List<CurrencyOption> supportedCurrencies = [
    CurrencyOption(
      flag: '🇾🇪',
      nameAr: 'ريال يمني',
      nameEn: 'Yemeni Rial',
      symbol: 'ر.ي',
    ),
    CurrencyOption(
      flag: '🇸🇦',
      nameAr: 'ريال سعودي',
      nameEn: 'Saudi Riyal',
      symbol: 'ر.س',
    ),
    CurrencyOption(
      flag: '🇦🇪',
      nameAr: 'درهم إماراتي',
      nameEn: 'UAE Dirham',
      symbol: 'د.إ',
    ),
    CurrencyOption(
      flag: '🇶🇦',
      nameAr: 'ريال قطري',
      nameEn: 'Qatari Riyal',
      symbol: 'ر.ق',
    ),
    CurrencyOption(
      flag: '🇰🇼',
      nameAr: 'دينار كويتي',
      nameEn: 'Kuwaiti Dinar',
      symbol: 'د.ك',
    ),
    CurrencyOption(
      flag: '🇧🇭',
      nameAr: 'دينار بحريني',
      nameEn: 'Bahraini Dinar',
      symbol: 'د.ب',
    ),
    CurrencyOption(
      flag: '🇴🇲',
      nameAr: 'ريال عماني',
      nameEn: 'Omani Rial',
      symbol: 'ر.ع',
    ),
    CurrencyOption(
      flag: '🇪🇬',
      nameAr: 'جنيه مصري',
      nameEn: 'Egyptian Pound',
      symbol: 'ج.م',
    ),
    CurrencyOption(
      flag: '🇯🇴',
      nameAr: 'دينار أردني',
      nameEn: 'Jordanian Dinar',
      symbol: 'د.أ',
    ),
    CurrencyOption(
      flag: '🇮🇶',
      nameAr: 'دينار عراقي',
      nameEn: 'Iraqi Dinar',
      symbol: 'د.ع',
    ),
    CurrencyOption(
      flag: '🇺🇸',
      nameAr: 'دولار أمريكي',
      nameEn: 'US Dollar',
      symbol: r'$',
    ),
    CurrencyOption(
      flag: '🇪🇺',
      nameAr: 'يورو',
      nameEn: 'Euro',
      symbol: '€',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isArabic = Get.locale?.languageCode != 'en';
    final trimmed = selectedSymbol.trim();
    final hasMatch = supportedCurrencies.any((c) => c.symbol == trimmed);

    final options = <CurrencyOption>[
      ...supportedCurrencies,
      if (!hasMatch && trimmed.isNotEmpty)
        CurrencyOption(
          flag: '💱',
          nameAr: trimmed,
          nameEn: trimmed,
          symbol: trimmed,
        ),
    ];

    final effectiveValue = hasMatch || trimmed.isNotEmpty
        ? trimmed
        : supportedCurrencies.first.symbol;

    return DropdownButtonFormField<String>(
      initialValue: effectiveValue,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: labelText ?? 'currency_label'.tr,
        prefixIcon: const Icon(Icons.currency_exchange_rounded),
      ),
      items: options.map((currency) {
        return DropdownMenuItem<String>(
          value: currency.symbol,
          child: Row(
            children: [
              Text(currency.flag, style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  currency.displayName(isArabic),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '(${currency.symbol})',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ],
          ),
        );
      }).toList(),
      onChanged: (value) {
        if (value != null && value.isNotEmpty) {
          onChanged(value);
        }
      },
    );
  }
}
