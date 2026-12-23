import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CountryDialOption {
  const CountryDialOption({
    required this.flag,
    required this.dialCode,
    required this.nameAr,
    required this.nameEn,
    required this.currencySymbol,
    required this.phonePattern,
    required this.exampleHint,
    required this.errorKey,
  });

  final String flag;
  final String dialCode;
  final String nameAr;
  final String nameEn;
  final String currencySymbol;
  final String phonePattern;
  final String exampleHint;
  final String errorKey;

  String localizedName(bool isArabic) => isArabic ? nameAr : nameEn;
}

class CountryDialCodes {
  CountryDialCodes._();

  /// Unified country list aligned 1-to-1 with CurrencyDropdownField currencies
  /// (with international Euro € remaining available in CurrencyDropdownField).
  static const List<CountryDialOption> supported = [
    CountryDialOption(
      flag: '🇾🇪',
      dialCode: '+967',
      nameAr: 'اليمن',
      nameEn: 'Yemen',
      currencySymbol: 'ر.ي',
      phonePattern: r'^7[01378]\d{7}$',
      exampleHint: '77XXXXXXX',
      errorKey: 'val_yemen_phone_invalid',
    ),
    CountryDialOption(
      flag: '🇸🇦',
      dialCode: '+966',
      nameAr: 'السعودية',
      nameEn: 'Saudi Arabia',
      currencySymbol: 'ر.س',
      phonePattern: r'^5[03456789]\d{7}$',
      exampleHint: '5XXXXXXXX',
      errorKey: 'val_saudi_phone_invalid',
    ),
    CountryDialOption(
      flag: '🇦🇪',
      dialCode: '+971',
      nameAr: 'الإمارات',
      nameEn: 'UAE',
      currencySymbol: 'د.إ',
      phonePattern: r'^5[024568]\d{7}$',
      exampleHint: '50XXXXXXX',
      errorKey: 'val_uae_phone_invalid',
    ),
    CountryDialOption(
      flag: '🇶🇦',
      dialCode: '+974',
      nameAr: 'قطر',
      nameEn: 'Qatar',
      currencySymbol: 'ر.ق',
      phonePattern: r'^[3567]\d{7}$',
      exampleHint: '5XXXXXXX',
      errorKey: 'val_qatar_phone_invalid',
    ),
    CountryDialOption(
      flag: '🇰🇼',
      dialCode: '+965',
      nameAr: 'الكويت',
      nameEn: 'Kuwait',
      currencySymbol: 'د.ك',
      phonePattern: r'^[4569]\d{7}$',
      exampleHint: '5XXXXXXX',
      errorKey: 'val_kuwait_phone_invalid',
    ),
    CountryDialOption(
      flag: '🇧🇭',
      dialCode: '+973',
      nameAr: 'البحرين',
      nameEn: 'Bahrain',
      currencySymbol: 'د.ب',
      phonePattern: r'^(3\d|66)\d{6}$',
      exampleHint: '3XXXXXXX',
      errorKey: 'val_bahrain_phone_invalid',
    ),
    CountryDialOption(
      flag: '🇴🇲',
      dialCode: '+968',
      nameAr: 'عُمان',
      nameEn: 'Oman',
      currencySymbol: 'ر.ع',
      phonePattern: r'^[79]\d{7}$',
      exampleHint: '9XXXXXXX',
      errorKey: 'val_oman_phone_invalid',
    ),
    CountryDialOption(
      flag: '🇪🇬',
      dialCode: '+20',
      nameAr: 'مصر',
      nameEn: 'Egypt',
      currencySymbol: 'ج.م',
      phonePattern: r'^1[0125]\d{8}$',
      exampleHint: '10XXXXXXXX',
      errorKey: 'val_egypt_phone_invalid',
    ),
    CountryDialOption(
      flag: '🇯🇴',
      dialCode: '+962',
      nameAr: 'الأردن',
      nameEn: 'Jordan',
      currencySymbol: 'د.أ',
      phonePattern: r'^7[789]\d{7}$',
      exampleHint: '79XXXXXXX',
      errorKey: 'val_jordan_phone_invalid',
    ),
    CountryDialOption(
      flag: '🇮🇶',
      dialCode: '+964',
      nameAr: 'العراق',
      nameEn: 'Iraq',
      currencySymbol: 'د.ع',
      phonePattern: r'^7[5789]\d{8}$',
      exampleHint: '77XXXXXXXX',
      errorKey: 'val_iraq_phone_invalid',
    ),
    CountryDialOption(
      flag: '🇺🇸',
      dialCode: '+1',
      nameAr: 'أمريكا / كندا',
      nameEn: 'US / Canada',
      currencySymbol: r'$',
      phonePattern: r'^[2-9]\d{9}$',
      exampleHint: '202XXXXXXX',
      errorKey: 'val_us_phone_invalid',
    ),
  ];

  static CountryDialOption? tryFindByCode(String code) {
    final cleaned = code.trim();
    for (final item in supported) {
      if (item.dialCode == cleaned) return item;
    }
    return null;
  }

  static CountryDialOption findByCode(String code) {
    return tryFindByCode(code) ?? supported.first;
  }
}

class CountryCodePickerButton extends StatelessWidget {
  const CountryCodePickerButton({
    super.key,
    required this.selectedCode,
    required this.onChanged,
  });

  final String selectedCode;
  final ValueChanged<String> onChanged;

  Future<void> _openPicker(BuildContext context) async {
    final isArabic = Get.locale?.languageCode != 'en';
    final colorScheme = Theme.of(context).colorScheme;

    final picked = await showModalBottomSheet<CountryDialOption>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) {
        final bottomPadding = MediaQuery.paddingOf(sheetContext).bottom + 16;
        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 14, 16, bottomPadding),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'select_country_code_title'.tr,
                  style: TextStyle(
                    fontSize: 17.5,
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 380),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: CountryDialCodes.supported.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final option = CountryDialCodes.supported[index];
                      final isSelected = option.dialCode == selectedCode;
                      return ListTile(
                        leading: Text(
                          option.flag,
                          style: const TextStyle(fontSize: 22),
                        ),
                        title: Text(
                          option.localizedName(isArabic),
                          style: TextStyle(
                            fontWeight: isSelected
                                ? FontWeight.w800
                                : FontWeight.w600,
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              option.dialCode,
                              textDirection: TextDirection.ltr,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: isSelected
                                    ? colorScheme.primary
                                    : colorScheme.onSurfaceVariant,
                              ),
                            ),
                            if (isSelected) ...[
                              const SizedBox(width: 6),
                              Icon(
                                Icons.check_circle_rounded,
                                size: 18,
                                color: colorScheme.primary,
                              ),
                            ],
                          ],
                        ),
                        onTap: () => Navigator.of(sheetContext).pop(option),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (picked != null) {
      onChanged(picked.dialCode);
    }
  }

  @override
  Widget build(BuildContext context) {
    final option = CountryDialCodes.findByCode(selectedCode);
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: () => _openPicker(context),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 54,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: Theme.of(context).inputDecorationTheme.fillColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: colorScheme.outlineVariant,
          ),
        ),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(option.flag, style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 5),
              Text(
                option.dialCode,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: colorScheme.onSurface,
                ),
              ),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
