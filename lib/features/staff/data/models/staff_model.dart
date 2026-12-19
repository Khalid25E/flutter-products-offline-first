import '../../../../core/storage/staff_permissions.dart';

class StaffMemberModel {
  const StaffMemberModel({
    required this.id,
    required this.fullName,
    required this.email,
    required this.isActive,
    required this.permissions,
  });

  final String id;
  final String fullName;
  final String email;
  final bool isActive;
  final StaffPermissions permissions;

  factory StaffMemberModel.fromJson(Map<String, dynamic> json) {
    return StaffMemberModel(
      id: json['id']?.toString() ?? '',
      fullName: json['fullName']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      isActive: json['isActive'] != false,
      permissions: StaffPermissions.fromJson(json),
    );
  }

  StaffMemberModel copyWith({
    bool? isActive,
    StaffPermissions? permissions,
  }) {
    return StaffMemberModel(
      id: id,
      fullName: fullName,
      email: email,
      isActive: isActive ?? this.isActive,
      permissions: permissions ?? this.permissions,
    );
  }
}
