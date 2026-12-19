class StaffPermissions {
  const StaffPermissions({
    this.canGiveDiscount = false,
    this.canSellOnCredit = false,
    this.canManageProducts = false,
    this.canViewCostAndProfit = false,
    this.canViewAllInvoices = false,
  });

  const StaffPermissions.all()
    : canGiveDiscount = true,
      canSellOnCredit = true,
      canManageProducts = true,
      canViewCostAndProfit = true,
      canViewAllInvoices = true;

  final bool canGiveDiscount;
  final bool canSellOnCredit;
  final bool canManageProducts;
  final bool canViewCostAndProfit;
  final bool canViewAllInvoices;

  factory StaffPermissions.fromJson(Map<String, dynamic> json) {
    return StaffPermissions(
      canGiveDiscount: _toBool(
        json['canGiveDiscount'] ?? json['CanGiveDiscount'],
      ),
      canSellOnCredit: _toBool(
        json['canSellOnCredit'] ?? json['CanSellOnCredit'],
      ),
      canManageProducts: _toBool(
        json['canManageProducts'] ?? json['CanManageProducts'],
      ),
      canViewCostAndProfit: _toBool(
        json['canViewCostAndProfit'] ?? json['CanViewCostAndProfit'],
      ),
      canViewAllInvoices: _toBool(
        json['canViewAllInvoices'] ?? json['CanViewAllInvoices'],
      ),
    );
  }

  Map<String, dynamic> toJson() => {
    'canGiveDiscount': canGiveDiscount,
    'canSellOnCredit': canSellOnCredit,
    'canManageProducts': canManageProducts,
    'canViewCostAndProfit': canViewCostAndProfit,
    'canViewAllInvoices': canViewAllInvoices,
  };

  StaffPermissions copyWith({
    bool? canGiveDiscount,
    bool? canSellOnCredit,
    bool? canManageProducts,
    bool? canViewCostAndProfit,
    bool? canViewAllInvoices,
  }) {
    return StaffPermissions(
      canGiveDiscount: canGiveDiscount ?? this.canGiveDiscount,
      canSellOnCredit: canSellOnCredit ?? this.canSellOnCredit,
      canManageProducts: canManageProducts ?? this.canManageProducts,
      canViewCostAndProfit: canViewCostAndProfit ?? this.canViewCostAndProfit,
      canViewAllInvoices: canViewAllInvoices ?? this.canViewAllInvoices,
    );
  }

  static bool _toBool(dynamic raw) {
    if (raw is bool) return raw;
    if (raw is String) return raw.toLowerCase() == 'true';
    if (raw is num) return raw != 0;
    return false;
  }
}
