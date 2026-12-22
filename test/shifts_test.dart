import 'package:flutter_test/flutter_test.dart';

import 'package:product_app/features/shifts/data/models/shift_model.dart';

import 'test_helpers.dart';

void main() {
  configureGetTestLifecycle();

  test(
    'CashShiftModel parses live drawer totals and accurately identifies balanced, surplus, and shortage reconciliation',
    () {
      final balanced = CashShiftModel.fromJson({
        'id': 1,
        'userName': 'أحمد',
        'openedAt': '2026-12-20T08:00:00Z',
        'closedAt': '2026-12-20T16:00:00Z',
        'isOpen': false,
        'openingBalance': 500,
        'cashSalesTotal': 1200,
        'creditSalesTotal': 300,
        'cashRefundsTotal': 100,
        'customerPaymentsTotal': 200,
        'expensesTotal': 50,
        'expectedCash': 1750,
        'actualCash': 1750,
        'difference': 0,
      });
      expect(balanced.isBalanced, isTrue);
      expect(balanced.isSurplus, isFalse);
      expect(balanced.isShortage, isFalse);

      final surplus = CashShiftModel.fromJson({
        'id': 2,
        'openedAt': '2026-12-20T08:00:00Z',
        'isOpen': false,
        'openingBalance': 500,
        'cashSalesTotal': 1000,
        'creditSalesTotal': 0,
        'cashRefundsTotal': 0,
        'customerPaymentsTotal': 0,
        'expensesTotal': 0,
        'expectedCash': 1500,
        'actualCash': 1540,
      });
      expect(surplus.isSurplus, isTrue);
      expect(surplus.resolvedDifference, 40);

      final shortage = CashShiftModel.fromJson({
        'id': 3,
        'openedAt': '2026-12-20T08:00:00Z',
        'isOpen': false,
        'openingBalance': 500,
        'cashSalesTotal': 1000,
        'creditSalesTotal': 0,
        'cashRefundsTotal': 0,
        'customerPaymentsTotal': 0,
        'expensesTotal': 0,
        'expectedCash': 1500,
        'actualCash': 1475,
      });
      expect(shortage.isShortage, isTrue);
      expect(shortage.resolvedDifference, -25);
    },
  );
}
