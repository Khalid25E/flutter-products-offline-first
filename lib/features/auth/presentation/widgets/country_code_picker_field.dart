import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CountryDialOption {
  const CountryDialOption({
    required this.flag,
    required this.dialCode,
    required this.nameAr,
    required this.nameEn,
  });

  final String flag;
  final String dialCode;
  final String nameAr;
  final String nameEn;

  String localizedName(bool isArabic) => isArabic ? nameAr : nameEn;
}

class CountryDialCodes {
  CountryDialCodes._();

  static const List<CountryDialOption> supported = [
    CountryDialOption(
      flag: '🇾🇪',
      dialCode: '+967',
      nameAr: 'اليمن',
      nameEn: 'Yemen',
    ),
    CountryDialOption(
      flag: '🇸🇦',
      dialCode: '+966',
      nameAr: 'السعودية',
      nameEn: 'Saudi Arabia',
    ),
    CountryDialOption(
      flag: '🇦🇪',
      dialCode: '+971',
      nameAr: 'الإمارات',
      nameEn: 'UAE',
    ),
    CountryDialOption(
      flag: '🇶🇦',
      dialCode: '+974',
      nameAr: 'قطر',
      nameEn: 'Qatar',
    ),
    CountryDialOption(
      flag: '🇰🇼',
      dialCode: '+965',
      nameAr: 'الكويت',
      nameEn: 'Kuwait',
    ),
    CountryDialOption(
      flag: '🇧🇭',
      dialCode: '+973',
      nameAr: 'البحرين',
      nameEn: 'Bahrain',
    ),
    CountryDialOption(
      flag: '🇴🇲',
      dialCode: '+968',
      nameAr: 'عُمان',
      nameEn: 'Oman',
    ),
    CountryDialOption(
      flag: '🇪🇬',
      dialCode: '+20',
      nameAr: 'مصر',
      nameEn: 'Egypt',
    ),
    CountryDialOption(
      flag: '🇯🇴',
      dialCode: '+962',
      nameAr: 'الأردن',
      nameEn: 'Jordan',
    ),
    CountryDialOption(
      flag: '🇮🇶',
      dialCode: '+964',
      nameAr: 'العراق',
      nameEn: 'Iraq',
    ),
    CountryDialOption(
      flag: '🇺🇸',
      dialCode: '+1',
      nameAr: 'الولايات المتحدة',
      nameEn: 'United States',
    ),
    CountryDialOption(
      flag: '🇬🇧',
      dialCode: '+44',
      nameAr: 'المملكة المتحدة',
      nameEn: 'United Kingdom',
    ),
  ];

  static CountryDialOption findByCode(String code) {
    final cleaned = code.trim();
    for (final item in supported) {
      if (item.dialCode == cleaned) return item;
    }
    return supported.first;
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
        final bottomPadding =
            MediaQuery.paddingOf(sheetContext).bottom + 16;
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
        height: 56,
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
