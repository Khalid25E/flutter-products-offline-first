class ExpenseModel {
  const ExpenseModel({
    required this.id,
    required this.title,
    this.category,
    required this.amount,
    this.notes,
    required this.expenseDate,
  });

  final int id;
  final String title;
  final String? category;
  final double amount;
  final String? notes;
  final DateTime expenseDate;

  factory ExpenseModel.fromJson(Map<String, dynamic> json) {
    return ExpenseModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title']?.toString() ?? '',
      category: json['category']?.toString(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      notes: json['notes']?.toString(),
      expenseDate:
          DateTime.tryParse(json['expenseDate']?.toString() ?? '') ??
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
