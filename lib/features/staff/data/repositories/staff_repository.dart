import '../../../../core/config/api_config.dart';
import '../../../../core/network/api_error_handler.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/storage/staff_permissions.dart';
import '../models/staff_model.dart';

class StaffRepository {
  StaffRepository({required this._dioClient});

  final DioClient _dioClient;

  Future<List<StaffMemberModel>> getStaff() async {
    try {
      final response = await _dioClient.dio.get(ApiConfig.staffEndpoint);
      final data = response.data;
      if (data is List) {
        return data
            .whereType<Map>()
            .map(
              (e) => StaffMemberModel.fromJson(Map<String, dynamic>.from(e)),
            )
            .toList();
      }
      return [];
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<StaffMemberModel?> createStaff({
    required String fullName,
    required String email,
    required String password,
    required StaffPermissions permissions,
  }) async {
    try {
      final response = await _dioClient.dio.post(
        ApiConfig.staffEndpoint,
        data: {
          'fullName': fullName.trim(),
          'email': email.trim(),
          'password': password,
          ...permissions.toJson(),
        },
      );
      final data = response.data;
      if (data is Map) {
        return StaffMemberModel.fromJson(Map<String, dynamic>.from(data));
      }
      return null;
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<void> toggleStatus(String id) async {
    try {
      await _dioClient.dio.patch(ApiConfig.staffToggleStatusEndpoint(id));
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<void> updatePermissions(
    String id,
    StaffPermissions permissions,
  ) async {
    try {
      await _dioClient.dio.put(
        ApiConfig.staffPermissionsEndpoint(id),
        data: permissions.toJson(),
      );
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }
}
