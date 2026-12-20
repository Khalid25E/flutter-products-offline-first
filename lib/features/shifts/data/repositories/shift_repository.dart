import 'package:dio/dio.dart';

import '../../../../core/config/api_config.dart';
import '../../../../core/network/api_error_handler.dart';
import '../../../../core/network/dio_client.dart';
import '../models/shift_model.dart';

class ShiftRepository {
  ShiftRepository({required this._dioClient});

  final DioClient _dioClient;

  Future<CashShiftModel?> getCurrentShift() async {
    try {
      final response = await _dioClient.dio.get(ApiConfig.shiftCurrentEndpoint);
      if (response.statusCode == 204 || response.data == null) {
        return null;
      }
      final data = response.data;
      if (data is Map && data.isNotEmpty) {
        final shift = CashShiftModel.fromJson(Map<String, dynamic>.from(data));
        return shift.id > 0 ? shift : null;
      }
      return null;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404 || e.response?.statusCode == 204) {
        return null;
      }
      throw ApiErrorHandler.handle(e);
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<CashShiftModel> openShift({
    required double openingBalance,
    String? notes,
  }) async {
    try {
      final response = await _dioClient.dio.post(
        ApiConfig.shiftOpenEndpoint,
        data: {
          'openingBalance': openingBalance,
          'notes': (notes != null && notes.trim().isNotEmpty)
              ? notes.trim()
              : null,
        },
      );
      final data = response.data;
      if (data is Map) {
        return CashShiftModel.fromJson(Map<String, dynamic>.from(data));
      }
      throw ApiErrorHandler.handle(Object());
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<CashShiftModel> closeShift({
    required int shiftId,
    required double actualCash,
    String? notes,
  }) async {
    try {
      final response = await _dioClient.dio.post(
        ApiConfig.shiftCloseEndpoint(shiftId),
        data: {
          'actualCash': actualCash,
          'notes': (notes != null && notes.trim().isNotEmpty)
              ? notes.trim()
              : null,
        },
      );
      final data = response.data;
      if (data is Map) {
        return CashShiftModel.fromJson(Map<String, dynamic>.from(data));
      }
      throw ApiErrorHandler.handle(Object());
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }

  Future<List<CashShiftModel>> getShiftsHistory({
    DateTime? from,
    DateTime? to,
  }) async {
    try {
      final queryParams = <String, dynamic>{};
      if (from != null) queryParams['from'] = from.toIso8601String();
      if (to != null) queryParams['to'] = to.toIso8601String();

      final response = await _dioClient.dio.get(
        ApiConfig.shiftsEndpoint,
        queryParameters: queryParams.isEmpty ? null : queryParams,
      );
      final data = response.data;
      if (data is List) {
        return data
            .whereType<Map>()
            .map(
              (e) => CashShiftModel.fromJson(Map<String, dynamic>.from(e)),
            )
            .toList();
      }
      return [];
    } catch (error) {
      throw ApiErrorHandler.handle(error);
    }
  }
}
