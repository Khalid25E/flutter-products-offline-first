import '../../../invoices/data/models/invoice_model.dart';

class CustomerModel {
  const CustomerModel({
    required this.id,
    required this.name,
    this.phone,
    this.notes,
    required this.createdAt,
    this.totalCredit = 0.0,
    this.totalPaid = 0.0,
    this.remainingDebt = 0.0,
    this.unpaidInvoicesCount = 0,
    this.lastTransactionAt,
  });

  final int id;
  final String name;
  final String? phone;
  final String? notes;
  final DateTime createdAt;
  final double totalCredit;
  final double totalPaid;
  final double remainingDebt;
  final int unpaidInvoicesCount;
  final DateTime? lastTransactionAt;

  bool get hasDebt => remainingDebt > 0;

  bool get hasPhone => phone != null && cleanedWhatsAppPhone.isNotEmpty;

  /// Cleans a phone string for wa.me links (converts Arabic digits, removes spaces/symbols/leading 00).
  String get cleanedWhatsAppPhone {
    final raw = phone?.trim() ?? '';
    if (raw.isEmpty) return '';
    const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
    var normalized = raw;
    for (var i = 0; i < arabicDigits.length; i++) {
      normalized = normalized.replaceAll(arabicDigits[i], i.toString());
    }
    var digitsOnly = normalized.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.startsWith('00')) {
      digitsOnly = digitsOnly.substring(2);
    }
    return digitsOnly;
  }

  factory CustomerModel.fromJson(Map<String, dynamic> json) {
    return CustomerModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString().trim() ?? '',
      phone: json['phone']?.toString().trim(),
      notes: json['notes']?.toString().trim(),
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      totalCredit: (json['totalCredit'] as num?)?.toDouble() ?? 0.0,
      totalPaid: (json['totalPaid'] as num?)?.toDouble() ?? 0.0,
      remainingDebt: (json['remainingDebt'] as num?)?.toDouble() ?? 0.0,
      unpaidInvoicesCount: (json['unpaidInvoicesCount'] as num?)?.toInt() ?? 0,
      lastTransactionAt: DateTime.tryParse(
        json['lastTransactionAt']?.toString() ?? '',
      ),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'phone': phone,
    'notes': notes,
    'createdAt': createdAt.toIso8601String(),
    'totalCredit': totalCredit,
    'totalPaid': totalPaid,
    'remainingDebt': remainingDebt,
    'unpaidInvoicesCount': unpaidInvoicesCount,
    'lastTransactionAt': lastTransactionAt?.toIso8601String(),
  };
}

class CustomerPaymentModel {
  const CustomerPaymentModel({
    required this.id,
    required this.customerId,
    this.invoiceId,
    required this.amount,
    this.notes,
    this.receivedByUserId,
    required this.paidAt,
  });

  final int id;
  final int customerId;
  final int? invoiceId;
  final double amount;
  final String? notes;
  final String? receivedByUserId;
  final DateTime paidAt;

  factory CustomerPaymentModel.fromJson(Map<String, dynamic> json) {
    return CustomerPaymentModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      customerId: (json['customerId'] as num?)?.toInt() ?? 0,
      invoiceId: (json['invoiceId'] as num?)?.toInt(),
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      notes: json['notes']?.toString().trim(),
      receivedByUserId: json['receivedByUserId']?.toString(),
      paidAt:
          DateTime.tryParse(json['paidAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

class CustomerStatementModel {
  const CustomerStatementModel({
    required this.customer,
    required this.creditInvoices,
    required this.payments,
  });

  final CustomerModel customer;
  final List<InvoiceModel> creditInvoices;
  final List<CustomerPaymentModel> payments;

  factory CustomerStatementModel.fromJson(Map<String, dynamic> json) {
    final customerJson = json['customer'] is Map
        ? Map<String, dynamic>.from(json['customer'] as Map)
        : <String, dynamic>{};
    final rawInvoices = json['creditInvoices'];
    final rawPayments = json['payments'];

    return CustomerStatementModel(
      customer: CustomerModel.fromJson(customerJson),
      creditInvoices: rawInvoices is List
          ? rawInvoices
                .whereType<Map>()
                .map(
                  (e) => InvoiceModel.fromServerJson(
                    Map<String, dynamic>.from(e),
                  ),
                )
                .toList()
          : const [],
      payments: rawPayments is List
          ? rawPayments
                .whereType<Map>()
                .map(
                  (e) => CustomerPaymentModel.fromJson(
                    Map<String, dynamic>.from(e),
                  ),
                )
                .toList()
          : const [],
    );
  }
}
