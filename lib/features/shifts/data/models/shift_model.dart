class CashShiftModel {
  const CashShiftModel({
    required this.id,
    this.storeId,
    this.userId,
    this.userName,
    required this.openedAt,
    this.closedAt,
    required this.isOpen,
    required this.openingBalance,
    required this.cashSalesTotal,
    required this.creditSalesTotal,
    required this.cashRefundsTotal,
    required this.customerPaymentsTotal,
    required this.expensesTotal,
    required this.expectedCash,
    this.actualCash,
    this.difference,
    this.notes,
  });

  final int id;
  final int? storeId;
  final String? userId;
  final String? userName;
  final DateTime openedAt;
  final DateTime? closedAt;
  final bool isOpen;
  final double openingBalance;
  final double cashSalesTotal;
  final double creditSalesTotal;
  final double cashRefundsTotal;
  final double customerPaymentsTotal;
  final double expensesTotal;
  final double expectedCash;
  final double? actualCash;
  final double? difference;
  final String? notes;

  double get resolvedDifference =>
      difference ?? ((actualCash ?? expectedCash) - expectedCash);

  bool get isBalanced =>
      actualCash != null && resolvedDifference.abs() < 0.01;

  bool get isSurplus => actualCash != null && resolvedDifference >= 0.01;

  bool get isShortage => actualCash != null && resolvedDifference <= -0.01;

  factory CashShiftModel.fromJson(Map<String, dynamic> json) {
    final expected = (json['expectedCash'] as num?)?.toDouble() ?? 0.0;
    final actual = (json['actualCash'] as num?)?.toDouble();
    final diff = (json['difference'] as num?)?.toDouble();
    return CashShiftModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      storeId: (json['storeId'] as num?)?.toInt(),
      userId: json['userId']?.toString(),
      userName: json['userName']?.toString().trim(),
      openedAt:
          DateTime.tryParse(json['openedAt']?.toString() ?? '') ??
          DateTime.now(),
      closedAt: DateTime.tryParse(json['closedAt']?.toString() ?? ''),
      isOpen: json['isOpen'] == true,
      openingBalance: (json['openingBalance'] as num?)?.toDouble() ?? 0.0,
      cashSalesTotal: (json['cashSalesTotal'] as num?)?.toDouble() ?? 0.0,
      creditSalesTotal: (json['creditSalesTotal'] as num?)?.toDouble() ?? 0.0,
      cashRefundsTotal: (json['cashRefundsTotal'] as num?)?.toDouble() ?? 0.0,
      customerPaymentsTotal:
          (json['customerPaymentsTotal'] as num?)?.toDouble() ?? 0.0,
      expensesTotal: (json['expensesTotal'] as num?)?.toDouble() ?? 0.0,
      expectedCash: expected,
      actualCash: actual,
      difference: diff ?? (actual != null ? actual - expected : null),
      notes: json['notes']?.toString().trim(),
    );
  }
}
