class ExpenseModel {
  const ExpenseModel({
    required this.id,
    this.localId,
    required this.title,
    this.category,
    required this.amount,
    this.notes,
    required this.expenseDate,
    this.isPendingSync = false,
  });

  final int id;
  final String? localId;
  final String title;
  final String? category;
  final double amount;
  final String? notes;
  final DateTime expenseDate;
  final bool isPendingSync;

  factory ExpenseModel.createOffline({
    required String title,
    String? category,
    required double amount,
    String? notes,
    DateTime? now,
  }) {
    final timestamp = now ?? DateTime.now();
    return ExpenseModel(
      id: -timestamp.microsecondsSinceEpoch,
      localId: 'local_exp_${timestamp.microsecondsSinceEpoch}',
      title: title.trim(),
      category: (category != null && category.trim().isNotEmpty)
          ? category.trim()
          : null,
      amount: amount,
      notes: (notes != null && notes.trim().isNotEmpty) ? notes.trim() : null,
      expenseDate: timestamp,
      isPendingSync: true,
    );
  }

  factory ExpenseModel.fromJson(Map<String, dynamic> json) {
    return ExpenseModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      localId: json['localId']?.toString(),
      title: json['title']?.toString() ?? '',
      category: json['category']?.toString(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      notes: json['notes']?.toString(),
      expenseDate:
          DateTime.tryParse(json['expenseDate']?.toString() ?? '') ??
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      isPendingSync: json['isPendingSync'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'localId': localId,
    'title': title,
    'category': category,
    'amount': amount,
    'notes': notes,
    'expenseDate': expenseDate.toIso8601String(),
    'isPendingSync': isPendingSync,
  };
}
