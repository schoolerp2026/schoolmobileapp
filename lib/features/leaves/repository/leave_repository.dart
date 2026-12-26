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

  Future<ApplicantBalanceData> fetchSelfBalance(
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
    return ApplicantBalanceData.fromJson(data);
  }

  Future<LeaveBalancesPageData> fetchStaffBalances(
    Session session, {
    String? academicYearId,
    String? search,
    int page = 1,
    int limit = 20,
  }) async {
    final res = await _api.getWithMeta(
      'leaves/balances',
      queryParameters: {
        'page': '$page',
        'limit': '$limit',
        if (academicYearId != null && academicYearId.isNotEmpty) 'academicYearId': academicYearId,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
      session: session,
    );
    final map = res.data is Map<String, Object?> ? res.data as Map<String, Object?> : const <String, Object?>{};
    return LeaveBalancesPageData.fromJson(map, meta: res.meta);
  }

  Future<List<LeaveAdjustmentLog>> fetchBalanceLogs(
    Session session,
    String applicantId, {
    String? academicYearId,
  }) async {
    final data = await _api.get(
      'leaves/balances/$applicantId',
      queryParameters: {
        if (academicYearId != null && academicYearId.isNotEmpty) 'academicYearId': academicYearId,
      },
      session: session,
    );
    if (data is! List<Object?>) return const [];
    return [
      for (final item in data)
        if (item is Map<String, Object?>) LeaveAdjustmentLog.fromJson(item),
    ];
  }

  Future<void> adjustBalances(
    Session session, {
    required String academicYearId,
    required String leaveTypeId,
    required List<String> staffIds,
    required double totalDays,
    required double usedDays,
    required String reason,
  }) async {
    await _api.post(
      'leaves/balances',
      session: session,
      body: {
        'academicYearId': academicYearId,
        'leaveTypeId': leaveTypeId,
        'staffIds': staffIds,
        'totalDays': totalDays,
        'usedDays': usedDays,
        'reason': reason.trim(),
      },
    );
  }

  Future<List<LeaveHoliday>> fetchHolidays(Session session) async {
    final data = await _api.get('leaves/holidays', session: session);
    if (data is! List<Object?>) return const [];
    return [
      for (final item in data)
        if (item is Map<String, Object?>) LeaveHoliday.fromJson(item),
    ];
  }

  Future<void> saveHoliday(
    Session session, {
    String? holidayId,
    required String title,
    required String startDate,
    required String endDate,
    bool isActive = true,
  }) async {
    final body = {
      'title': title.trim(),
      'startDate': startDate,
      'endDate': endDate,
      'isActive': isActive,
    };
    if (holidayId != null && holidayId.isNotEmpty) {
      await _api.put('leaves/holidays/$holidayId', body: body, session: session);
    } else {
      await _api.post('leaves/holidays', body: body, session: session);
    }
  }

  Future<void> deleteHoliday(Session session, String holidayId) async {
    await _api.delete('leaves/holidays/$holidayId', session: session);
  }

  Future<LeaveCalendarData> fetchCalendar(Session session, String month) async {
    final data = await _api.get(
      'leaves/calendar',
      queryParameters: {'month': month},
      session: session,
    );
    if (data is! Map<String, Object?>) {
      throw const ApiException(ApiException.serverMessage, kind: ApiErrorKind.server);
    }
    return LeaveCalendarData.fromJson(data);
  }

  Future<LeaveConfigData> fetchConfig(Session session) async {
    final data = await _api.get('leaves/config', session: session);
    if (data is! Map<String, Object?>) {
      throw const ApiException(ApiException.serverMessage, kind: ApiErrorKind.server);
    }
    return LeaveConfigData.fromJson(data);
  }

  Future<void> updatePolicy(Session session, LeavePolicyConfig policy) async {
    await _api.put(
      'leaves/config/policy',
      session: session,
      body: {
        'defaultAcademicYearId': policy.defaultAcademicYearId,
        'quotaEnforcement': policy.quotaEnforcement,
        'allowHalfDay': policy.allowHalfDay,
        'allowPastDates': policy.allowPastDates,
        'maxAdvanceDays': policy.maxAdvanceDays,
        'requireReason': policy.requireReason,
        'countWeekends': policy.countWeekends,
        'sandwichRule': policy.sandwichRule,
        'withdrawalMode': policy.withdrawalMode,
        'withdrawalNoticeDays': policy.withdrawalNoticeDays,
        'adminWithdrawalDays': policy.adminWithdrawalDays,
        'weekendDays': policy.weekendDays,
        'autoSyncAttendance': policy.autoSyncAttendance,
      },
    );
  }

  Future<void> saveLeaveType(
    Session session, {
    String? typeId,
    required String name,
    required String code,
    String description = '',
    String applicantScope = 'STAFF',
    required double annualLimit,
    int? maxConsecutiveDays,
    String colorToken = 'teal',
    bool isPaid = true,
    bool allowHalfDay = true,
    bool requiresReason = true,
    bool requiresDocument = false,
    bool isActive = true,
  }) async {
    final body = {
      'name': name.trim(),
      'code': code.trim().toUpperCase(),
      'description': description.trim(),
      'applicantScope': applicantScope,
      'annualLimit': annualLimit,
      'maxConsecutiveDays': ?maxConsecutiveDays,
      'colorToken': colorToken,
      'isPaid': isPaid,
      'allowHalfDay': allowHalfDay,
      'requiresReason': requiresReason,
      'requiresDocument': requiresDocument,
      'isActive': isActive,
    };
    if (typeId != null && typeId.isNotEmpty) {
      await _api.patch('leaves/config/types/$typeId', body: body, session: session);
    } else {
      await _api.post('leaves/config/types', body: body, session: session);
    }
  }

  Future<void> deleteLeaveType(Session session, String typeId) async {
    await _api.delete('leaves/config/types/$typeId', session: session);
  }

  Future<void> saveAnnualPolicy(
    Session session, {
    required String academicYearId,
    required String leaveTypeId,
    required String startMonth,
    required double annualLimit,
    required double carryLimit,
    required bool monthly,
    required bool prorate,
    required bool unlimited,
  }) async {
    await _api.put(
      'leaves/config/annual',
      session: session,
      body: {
        'academicYearId': academicYearId,
        'leaveTypeId': leaveTypeId,
        'startMonth': startMonth.trim(),
        'annualLimit': annualLimit,
        'carryLimit': carryLimit,
        'monthly': monthly,
        'prorate': prorate,
        'unlimited': unlimited,
      },
    );
  }
}
