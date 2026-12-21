import 'package:school_erp_app/core/network/api_client.dart';
import 'package:school_erp_app/core/network/api_exception.dart';
import 'package:school_erp_app/core/session/session.dart';
import 'package:school_erp_app/features/leaves/data/leave_models.dart';

/// Leave requests, balances and options API calls (`schoolerpbackend/src/modules/leaves/`).
class LeaveRepository {
  LeaveRepository(this._api);

  final ApiClient _api;

  Future<LeaveOptionsData> fetchOptions(Session session) async {
    final data = await _api.get('leaves/options', session: session);
    if (data is! Map<String, Object?>) {
      throw const ApiException(ApiException.serverMessage, kind: ApiErrorKind.server);
    }
    return LeaveOptionsData.fromJson(data);
  }

  Future<List<LeaveBalanceItem>> fetchApplicantBalance(
    Session session,
    String applicantId, {
    String? academicYearId,
  }) async {
    final data = await _api.get(
      'leaves/applicants/$applicantId/balance',
      queryParameters: {
        if (academicYearId != null && academicYearId.isNotEmpty) 'academicYearId': academicYearId,
      },
      session: session,
    );
    if (data is! Map<String, Object?>) {
      throw const ApiException(ApiException.serverMessage, kind: ApiErrorKind.server);
    }
    final rawBalances = data['balances'];
    if (rawBalances is! List<Object?>) return const [];
    return [
      for (final item in rawBalances)
        if (item is Map<String, Object?>) LeaveBalanceItem.fromJson(item),
    ];
  }

  Future<LeaveSubmitResult> applyLeave(
    Session session, {
    required String applicantId,
    required String leaveTypeId,
    String? academicYearId,
    String? locationId,
    required String startDate,
    required String endDate,
    String durationType = 'FULL_DAY',
    String? reason,
    String? attachmentNote,
  }) async {
    final data = await _api.post(
      'leaves',
      body: {
        'applicantId': applicantId,
        'leaveTypeId': leaveTypeId,
        if (academicYearId != null && academicYearId.isNotEmpty) 'academicYearId': academicYearId,
        if (locationId != null && locationId.isNotEmpty) 'locationId': locationId,
        'startDate': startDate,
        'endDate': endDate,
        'durationType': durationType,
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
        if (attachmentNote != null && attachmentNote.trim().isNotEmpty)
          'attachmentNote': attachmentNote.trim(),
      },
      session: session,
    );
    final map = data is Map<String, Object?> ? data : const <String, Object?>{};
    final warning = map['quotaWarning']?.toString().trim();
    return LeaveSubmitResult(quotaWarning: warning == null || warning.isEmpty ? null : warning);
  }

  Future<List<LeaveApplicationRecord>> fetchMyLeaves(
    Session session, {
    String status = 'ALL',
    int limit = 50,
  }) async {
    final data = await _api.get(
      'leaves/mine',
      queryParameters: {
        'status': status,
        'limit': '$limit',
      },
      session: session,
    );
    if (data is! List<Object?>) {
      throw const ApiException(ApiException.serverMessage, kind: ApiErrorKind.server);
    }
    return [
      for (final item in data)
        if (item is Map<String, Object?>) LeaveApplicationRecord.fromJson(item),
    ];
  }

  Future<List<LeaveApplicationRecord>> fetchTeamLeaves(
    Session session, {
    String status = 'ALL',
    int limit = 50,
  }) async {
    final data = await _api.get(
      'leaves',
      queryParameters: {
        'status': status,
        'limit': '$limit',
      },
      session: session,
    );
    if (data is! List<Object?>) {
      throw const ApiException(ApiException.serverMessage, kind: ApiErrorKind.server);
    }
    return [
      for (final item in data)
        if (item is Map<String, Object?>) LeaveApplicationRecord.fromJson(item),
    ];
  }

  Future<void> cancelLeave(Session session, String leaveId) async {
    await _api.patch('leaves/$leaveId/cancel', session: session);
  }
}
