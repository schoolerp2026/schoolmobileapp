import 'package:equatable/equatable.dart';

/// Academic year option from `GET /leaves/options`.
class AcademicYearOption extends Equatable {
  const AcademicYearOption({
    required this.id,
    required this.name,
    this.isCurrent = false,
  });

  factory AcademicYearOption.fromJson(Map<String, Object?> json) {
    return AcademicYearOption(
      id: _text(json['id']),
      name: _text(json['name']),
      isCurrent: json['isCurrent'] == true,
    );
  }

  final String id;
  final String name;
  final bool isCurrent;

  @override
  List<Object?> get props => [id, name, isCurrent];
}

/// Active staff leave type from `GET /leaves/options`.
class LeaveTypeOption extends Equatable {
  const LeaveTypeOption({
    required this.id,
    required this.name,
    required this.code,
    this.isActive = true,
    this.isPaid = true,
    this.annualLimit = 0,
    this.allowHalfDay = true,
    this.requiresDocument = false,
    this.applicantScope = 'BOTH',
  });

  factory LeaveTypeOption.fromJson(Map<String, Object?> json) {
    return LeaveTypeOption(
      id: _text(json['id']),
      name: _text(json['name']),
      code: _text(json['code']),
      isActive: json['isActive'] != false,
      isPaid: json['isPaid'] != false,
      annualLimit: _num(json['annualLimit']),
      allowHalfDay: json['allowHalfDay'] != false,
      requiresDocument: json['requiresDocument'] == true,
      applicantScope: _text(json['applicantScope'], fallback: 'BOTH'),
    );
  }

  final String id;
  final String name;
  final String code;
  final bool isActive;
  final bool isPaid;
  final double annualLimit;
  final bool allowHalfDay;
  final bool requiresDocument;
  final String applicantScope;

  @override
  List<Object?> get props => [
        id,
        name,
        code,
        isActive,
        isPaid,
        annualLimit,
        allowHalfDay,
        requiresDocument,
        applicantScope,
      ];
}

/// Eligible staff/teacher applicant from `GET /leaves/options`.
class LeaveApplicantOption extends Equatable {
  const LeaveApplicantOption({
    required this.id,
    required this.firstName,
    required this.lastName,
    this.email = '',
    this.userType = 'STAFF',
    this.locationId,
    this.employeeCode,
    this.designation,
  });

  factory LeaveApplicantOption.fromJson(Map<String, Object?> json) {
    return LeaveApplicantOption(
      id: _text(json['id']),
      firstName: _text(json['firstName']),
      lastName: _text(json['lastName']),
      email: _text(json['email']),
      userType: _text(json['userType'], fallback: 'STAFF'),
      locationId: _nullableText(json['locationId']),
      employeeCode: _nullableText(json['employeeCode']),
      designation: _nullableText(json['designation']),
    );
  }

  final String id;
  final String firstName;
  final String lastName;
  final String email;
  final String userType;
  final String? locationId;
  final String? employeeCode;
  final String? designation;

  String get fullName => '$firstName $lastName'.trim();

  @override
  List<Object?> get props => [
        id,
        firstName,
        lastName,
        email,
        userType,
        locationId,
        employeeCode,
        designation,
      ];
}

/// Leave quota balance entry from `GET /leaves/applicants/:id/balance` or `GET /leaves/balances`.
class LeaveBalanceItem extends Equatable {
  const LeaveBalanceItem({
    required this.leaveTypeId,
    required this.leaveTypeName,
    this.code = '',
    this.annualLimit = 0,
    this.usedDays = 0,
    this.pendingDays = 0,
    this.remainingDays = 0,
    this.carried = 0,
    this.accrued = 0,
    this.encashedDays = 0,
    this.unlimited = false,
    this.isPaid = true,
    this.adjusted = false,
  });

  factory LeaveBalanceItem.fromJson(Map<String, Object?> json) {
    return LeaveBalanceItem(
      leaveTypeId: _text(json['leaveTypeId']),
      leaveTypeName: _text(json['leaveTypeName'], fallback: _text(json['name'])),
      code: _text(json['code']),
      annualLimit: _num(json['annualLimit']),
      usedDays: _num(json['usedDays']),
      pendingDays: _num(json['pendingDays']),
      remainingDays: _num(json['remainingDays']),
      carried: _num(json['carried']),
      accrued: _num(json['accrued']),
      encashedDays: _num(json['encashedDays']),
      unlimited: json['unlimited'] == true,
      isPaid: json['isPaid'] != false,
      adjusted: json['adjusted'] == true,
    );
  }

  final String leaveTypeId;
  final String leaveTypeName;
  final String code;
  final double annualLimit;
  final double usedDays;
  final double pendingDays;
  final double remainingDays;
  final double carried;
  final double accrued;
  final double encashedDays;
  final bool unlimited;
  final bool isPaid;
  final bool adjusted;

  String get summaryText {
    if (unlimited) return 'Unlimited';
    final rem = _formatNum(remainingDays);
    final limit = _formatNum(annualLimit);
    final pending = pendingDays > 0 ? ' · ${_formatNum(pendingDays)} pending' : '';
    return '$rem / $limit days left$pending';
  }

  @override
  List<Object?> get props => [
        leaveTypeId,
        leaveTypeName,
        code,
        annualLimit,
        usedDays,
        pendingDays,
        remainingDays,
        carried,
        accrued,
        encashedDays,
        unlimited,
        isPaid,
        adjusted,
      ];
}

/// Options payload from `GET /leaves/options`.
class LeaveOptionsData extends Equatable {
  const LeaveOptionsData({
    this.defaultAcademicYearId,
    this.allowHalfDay = true,
    this.quotaEnforcement = 'WARN',
    this.academicYears = const [],
    this.leaveTypes = const [],
    this.applicants = const [],
  });

  factory LeaveOptionsData.fromJson(Map<String, Object?> json) {
    final policy = _map(json['policy']);
    return LeaveOptionsData(
      defaultAcademicYearId: _nullableText(policy['defaultAcademicYearId']),
      allowHalfDay: policy['allowHalfDay'] != false,
      quotaEnforcement: _text(policy['quotaEnforcement'], fallback: 'WARN'),
      academicYears: [
        for (final item in _list(json['academicYears'])) AcademicYearOption.fromJson(item),
      ],
      leaveTypes: [
        for (final item in _list(json['leaveTypes'])) LeaveTypeOption.fromJson(item),
      ].where((t) => t.isActive).toList(growable: false),
      applicants: [
        for (final item in _list(json['applicants'])) LeaveApplicantOption.fromJson(item),
      ],
    );
  }

  final String? defaultAcademicYearId;
  final bool allowHalfDay;
  final String quotaEnforcement;
  final List<AcademicYearOption> academicYears;
  final List<LeaveTypeOption> leaveTypes;
  final List<LeaveApplicantOption> applicants;

  @override
  List<Object?> get props => [
        defaultAcademicYearId,
        allowHalfDay,
        quotaEnforcement,
        academicYears,
        leaveTypes,
        applicants,
      ];
}

/// One submitted leave application from `GET /leaves/mine`.
class LeaveApplicationRecord extends Equatable {
  const LeaveApplicationRecord({
    required this.id,
    required this.applicantId,
    this.applicantName = '',
    this.applicantDesignation = '',
    required this.leaveTypeName,
    this.leaveTypeCode = '',
    this.isPaid = true,
    this.academicYearName = '',
    required this.startDate,
    required this.endDate,
    this.durationType = 'FULL_DAY',
    this.daysCount = 1,
    required this.status,
    this.reason = '',
    this.attachmentNote = '',
    this.reviewNote = '',
    this.reviewedByName = '',
    this.reviewedAt,
    this.createdAt,
  });

  factory LeaveApplicationRecord.fromJson(Map<String, Object?> json) {
    final applicant = _map(json['applicant']);
    final applicantFirst = _text(applicant['firstName']);
    final applicantLast = _text(applicant['lastName']);
    final applicantFull = '$applicantFirst $applicantLast'.trim();
    final leaveType = _map(json['leaveType']);
    final academicYear = _map(json['academicYear']);
    final reviewedBy = _map(json['reviewedBy']);
    final reviewerFirst = _text(reviewedBy['firstName']);
    final reviewerLast = _text(reviewedBy['lastName']);
    final reviewerFull = '$reviewerFirst $reviewerLast'.trim();

    return LeaveApplicationRecord(
      id: _text(json['id']),
      applicantId: _text(json['applicantId']),
      applicantName: applicantFull,
      applicantDesignation: _text(applicant['designation']),
      leaveTypeName: _text(leaveType['name'], fallback: 'Leave'),
      leaveTypeCode: _text(leaveType['code']),
      isPaid: leaveType['isPaid'] != false,
      academicYearName: _text(academicYear['name']),
      startDate: _dateOnly(json['startDate']),
      endDate: _dateOnly(json['endDate']),
      durationType: _text(json['durationType'], fallback: 'FULL_DAY'),
      daysCount: _num(json['daysCount'], fallback: 1),
      status: _text(json['status'], fallback: 'PENDING').toUpperCase(),
      reason: _text(json['reason']),
      attachmentNote: _text(json['attachmentNote']),
      reviewNote: _text(json['reviewNote']),
      reviewedByName: reviewerFull,
      reviewedAt: _nullableText(json['reviewedAt']),
      createdAt: _nullableText(json['createdAt']),
    );
  }

  final String id;
  final String applicantId;
  final String applicantName;
  final String applicantDesignation;
  final String leaveTypeName;
  final String leaveTypeCode;
  final bool isPaid;
  final String academicYearName;
  final String startDate;
  final String endDate;
  final String durationType;
  final double daysCount;
  final String status;
  final String reason;
  final String attachmentNote;
  final String reviewNote;
  final String reviewedByName;
  final String? reviewedAt;
  final String? createdAt;

  bool get isPending => status == 'PENDING';
  bool get isApproved => status == 'APPROVED';
  bool get isRejected => status == 'REJECTED';

  String get statusLabel => switch (status) {
        'PENDING' => 'Pending',
        'APPROVED' => 'Approved',
        'REJECTED' => 'Rejected',
        'WITHDRAW_REQUESTED' => 'Withdrawal pending',
        'WITHDRAWN' => 'Withdrawn',
        'CANCELLED' => 'Cancelled',
        _ => status,
      };

  String get durationLabel => switch (durationType) {
        'HALF_DAY_FIRST' => 'First Half (0.5d)',
        'HALF_DAY_SECOND' => 'Second Half (0.5d)',
        _ => 'Full Day',
      };

  String get dateRangeLabel => startDate == endDate ? startDate : '$startDate to $endDate';

  String get daysLabel => '${_formatNum(daysCount)} day${daysCount == 1 ? '' : 's'}';

  @override
  List<Object?> get props => [
        id,
        applicantId,
        applicantName,
        applicantDesignation,
        leaveTypeName,
        leaveTypeCode,
        isPaid,
        academicYearName,
        startDate,
        endDate,
        durationType,
        daysCount,
        status,
        reason,
        attachmentNote,
        reviewNote,
        reviewedByName,
        reviewedAt,
        createdAt,
      ];
}

class LeaveSubmitResult extends Equatable {
  const LeaveSubmitResult({this.quotaWarning});

  final String? quotaWarning;

  @override
  List<Object?> get props => [quotaWarning];
}

class ApplicantBalanceData extends Equatable {
  const ApplicantBalanceData({
    this.academicYearId = '',
    this.academicYears = const [],
    this.balances = const [],
  });

  factory ApplicantBalanceData.fromJson(Map<String, Object?> json) {
    return ApplicantBalanceData(
      academicYearId: _text(json['academicYearId']),
      academicYears: [
        for (final item in _list(json['academicYears'])) AcademicYearOption.fromJson(item),
      ],
      balances: [
        for (final item in _list(json['balances'])) LeaveBalanceItem.fromJson(item),
      ],
    );
  }

  final String academicYearId;
  final List<AcademicYearOption> academicYears;
  final List<LeaveBalanceItem> balances;

  @override
  List<Object?> get props => [academicYearId, academicYears, balances];
}

class StaffBalanceRow extends Equatable {
  const StaffBalanceRow({
    required this.id,
    required this.firstName,
    required this.lastName,
    this.balances = const [],
  });

  factory StaffBalanceRow.fromJson(Map<String, Object?> json) {
    return StaffBalanceRow(
      id: _text(json['id']),
      firstName: _text(json['firstName']),
      lastName: _text(json['lastName']),
      balances: [
        for (final item in _list(json['balances'])) LeaveBalanceItem.fromJson(item),
      ],
    );
  }

  final String id;
  final String firstName;
  final String lastName;
  final List<LeaveBalanceItem> balances;

  String get fullName => '$firstName $lastName'.trim();

  @override
  List<Object?> get props => [id, firstName, lastName, balances];
}

class LeaveBalancesPageData extends Equatable {
  const LeaveBalancesPageData({
    this.academicYearId = '',
    this.years = const [],
    this.rows = const [],
    this.page = 1,
    this.totalPages = 1,
    this.total = 0,
  });

  factory LeaveBalancesPageData.fromJson(
    Map<String, Object?> json, {
    Map<String, Object?> meta = const {},
  }) {
    final rows = [
      for (final item in _list(json['rows'])) StaffBalanceRow.fromJson(item),
    ];
    return LeaveBalancesPageData(
      academicYearId: _text(json['academicYearId']),
      years: [
        for (final item in _list(json['years'])) AcademicYearOption.fromJson(item),
      ],
      rows: rows,
      page: _intVal(meta['page'], fallback: 1),
      totalPages: _intVal(meta['totalPages'], fallback: 1),
      total: _intVal(meta['total'], fallback: rows.length),
    );
  }

  final String academicYearId;
  final List<AcademicYearOption> years;
  final List<StaffBalanceRow> rows;
  final int page;
  final int totalPages;
  final int total;

  @override
  List<Object?> get props => [academicYearId, years, rows, page, totalPages, total];
}

class LeaveAdjustmentLog extends Equatable {
  const LeaveAdjustmentLog({
    required this.id,
    this.typeName = '',
    this.previousTotal = 0,
    this.totalDays = 0,
    this.previousUsed = 0,
    this.usedDays = 0,
    this.reason = '',
    this.actorName = '',
    this.createdAt = '',
  });

  factory LeaveAdjustmentLog.fromJson(Map<String, Object?> json) {
    final actor = _map(json['actor']);
    final actorName = '${_text(actor['firstName'])} ${_text(actor['lastName'])}'.trim();
    return LeaveAdjustmentLog(
      id: _text(json['id']),
      typeName: _text(json['type']),
      previousTotal: _num(json['previousTotal']),
      totalDays: _num(json['totalDays']),
      previousUsed: _num(json['previousUsed']),
      usedDays: _num(json['usedDays']),
      reason: _text(json['reason']),
      actorName: actorName,
      createdAt: _dateOnly(json['createdAt']),
    );
  }

  final String id;
  final String typeName;
  final double previousTotal;
  final double totalDays;
  final double previousUsed;
  final double usedDays;
  final String reason;
  final String actorName;
  final String createdAt;

  @override
  List<Object?> get props => [
        id,
        typeName,
        previousTotal,
        totalDays,
        previousUsed,
        usedDays,
        reason,
        actorName,
        createdAt,
      ];
}

class LeaveHoliday extends Equatable {
  const LeaveHoliday({
    required this.id,
    required this.title,
    required this.startDate,
    required this.endDate,
    this.isActive = true,
  });

  factory LeaveHoliday.fromJson(Map<String, Object?> json) {
    final start = _dateOnly(json['startDate']);
    final end = _dateOnly(json['endDate']);
    return LeaveHoliday(
      id: _text(json['id']),
      title: _text(json['title']),
      startDate: start,
      endDate: end.isEmpty ? start : end,
      isActive: json['isActive'] != false,
    );
  }

  final String id;
  final String title;
  final String startDate;
  final String endDate;
  final bool isActive;

  String get dateRangeLabel => startDate == endDate ? startDate : '$startDate to $endDate';

  int get daysCount {
    final s = DateTime.tryParse(startDate);
    final e = DateTime.tryParse(endDate);
    if (s == null || e == null) return 1;
    final diff = e.difference(s).inDays + 1;
    return diff > 0 ? diff : 1;
  }

  bool coversDate(String isoDate) => startDate.compareTo(isoDate) <= 0 && endDate.compareTo(isoDate) >= 0;

  @override
  List<Object?> get props => [id, title, startDate, endDate, isActive];
}

class LeaveCalendarEntry extends Equatable {
  const LeaveCalendarEntry({
    required this.id,
    required this.applicantId,
    required this.applicantName,
    required this.leaveTypeName,
    this.durationType = 'FULL_DAY',
    required this.startDate,
    required this.endDate,
  });

  factory LeaveCalendarEntry.fromJson(Map<String, Object?> json) {
    final applicant = _map(json['applicant']);
    final fullName = '${_text(applicant['firstName'])} ${_text(applicant['lastName'])}'.trim();
    return LeaveCalendarEntry(
      id: _text(json['id']),
      applicantId: _text(json['applicantId']),
      applicantName: fullName.isEmpty ? 'Employee' : fullName,
      leaveTypeName: _text(json['type'], fallback: 'Leave'),
      durationType: _text(json['durationType'], fallback: 'FULL_DAY'),
      startDate: _dateOnly(json['startDate']),
      endDate: _dateOnly(json['endDate']),
    );
  }

  final String id;
  final String applicantId;
  final String applicantName;
  final String leaveTypeName;
  final String durationType;
  final String startDate;
  final String endDate;

  bool coversDate(String isoDate) => startDate.compareTo(isoDate) <= 0 && endDate.compareTo(isoDate) >= 0;

  String get durationLabel => switch (durationType) {
        'HALF_DAY_FIRST' => 'First Half (0.5d)',
        'HALF_DAY_SECOND' => 'Second Half (0.5d)',
        _ => 'Full Day',
      };

  @override
  List<Object?> get props => [
        id,
        applicantId,
        applicantName,
        leaveTypeName,
        durationType,
        startDate,
        endDate,
      ];
}

class LeaveCalendarData extends Equatable {
  const LeaveCalendarData({
    this.weekendDays = const ['SUN'],
    this.sandwichRule = false,
    this.countWeekends = false,
    this.holidays = const [],
    this.entries = const [],
  });

  factory LeaveCalendarData.fromJson(Map<String, Object?> json) {
    final rawWeekends = json['weekendDays'];
    return LeaveCalendarData(
      weekendDays: rawWeekends is List<Object?>
          ? [for (final d in rawWeekends) _text(d).toUpperCase()].where((d) => d.isNotEmpty).toList()
          : const ['SUN'],
      sandwichRule: json['sandwichRule'] == true,
      countWeekends: json['countWeekends'] == true,
      holidays: [for (final h in _list(json['holidays'])) LeaveHoliday.fromJson(h)],
      entries: [for (final e in _list(json['entries'])) LeaveCalendarEntry.fromJson(e)],
    );
  }

  final List<String> weekendDays;
  final bool sandwichRule;
  final bool countWeekends;
  final List<LeaveHoliday> holidays;
  final List<LeaveCalendarEntry> entries;

  @override
  List<Object?> get props => [weekendDays, sandwichRule, countWeekends, holidays, entries];
}

class LeavePolicyConfig extends Equatable {
  const LeavePolicyConfig({
    this.defaultAcademicYearId,
    this.quotaEnforcement = 'WARN',
    this.allowHalfDay = true,
    this.allowPastDates = true,
    this.maxAdvanceDays = 90,
    this.requireReason = true,
    this.countWeekends = false,
    this.sandwichRule = false,
    this.withdrawalMode = 'REVIEW',
    this.withdrawalNoticeDays = 0,
    this.adminWithdrawalDays = 0,
    this.weekendDays = const ['SUN'],
    this.autoSyncAttendance = false,
  });

  factory LeavePolicyConfig.fromJson(Map<String, Object?> json) {
    final rawWeekends = json['weekendDays'];
    return LeavePolicyConfig(
      defaultAcademicYearId: _nullableText(json['defaultAcademicYearId']),
      quotaEnforcement: _text(json['quotaEnforcement'], fallback: 'WARN'),
      allowHalfDay: json['allowHalfDay'] != false,
      allowPastDates: json['allowPastDates'] != false,
      maxAdvanceDays: _intVal(json['maxAdvanceDays'], fallback: 90),
      requireReason: json['requireReason'] != false,
      countWeekends: json['countWeekends'] == true,
      sandwichRule: json['sandwichRule'] == true,
      withdrawalMode: _text(json['withdrawalMode'], fallback: 'REVIEW'),
      withdrawalNoticeDays: _intVal(json['withdrawalNoticeDays']),
      adminWithdrawalDays: _intVal(json['adminWithdrawalDays']),
      weekendDays: rawWeekends is List<Object?>
          ? [for (final d in rawWeekends) _text(d).toUpperCase()].where((d) => d.isNotEmpty).toList()
          : const ['SUN'],
      autoSyncAttendance: json['autoSyncAttendance'] == true,
    );
  }

  final String? defaultAcademicYearId;
  final String quotaEnforcement;
  final bool allowHalfDay;
  final bool allowPastDates;
  final int maxAdvanceDays;
  final bool requireReason;
  final bool countWeekends;
  final bool sandwichRule;
  final String withdrawalMode;
  final int withdrawalNoticeDays;
  final int adminWithdrawalDays;
  final List<String> weekendDays;
  final bool autoSyncAttendance;

  @override
  List<Object?> get props => [
        defaultAcademicYearId,
        quotaEnforcement,
        allowHalfDay,
        allowPastDates,
        maxAdvanceDays,
        requireReason,
        countWeekends,
        sandwichRule,
        withdrawalMode,
        withdrawalNoticeDays,
        adminWithdrawalDays,
        weekendDays,
        autoSyncAttendance,
      ];
}

class LeaveYearPolicy extends Equatable {
  const LeaveYearPolicy({
    required this.id,
    required this.academicYearId,
    required this.leaveTypeId,
    this.startMonth = '',
    this.annualLimit = 0,
    this.carryLimit = 0,
    this.monthly = false,
    this.prorate = false,
    this.unlimited = false,
  });

  factory LeaveYearPolicy.fromJson(Map<String, Object?> json) {
    return LeaveYearPolicy(
      id: _text(json['id']),
      academicYearId: _text(json['academicYearId']),
      leaveTypeId: _text(json['leaveTypeId']),
      startMonth: _text(json['startMonth']),
      annualLimit: _num(json['annualLimit']),
      carryLimit: _num(json['carryLimit']),
      monthly: json['monthly'] == true,
      prorate: json['prorate'] == true,
      unlimited: json['unlimited'] == true,
    );
  }

  final String id;
  final String academicYearId;
  final String leaveTypeId;
  final String startMonth;
  final double annualLimit;
  final double carryLimit;
  final bool monthly;
  final bool prorate;
  final bool unlimited;

  @override
  List<Object?> get props => [
        id,
        academicYearId,
        leaveTypeId,
        startMonth,
        annualLimit,
        carryLimit,
        monthly,
        prorate,
        unlimited,
      ];
}

class LeaveTypeConfig extends Equatable {
  const LeaveTypeConfig({
    required this.id,
    required this.name,
    required this.code,
    this.description = '',
    this.applicantScope = 'STAFF',
    this.annualLimit = 0,
    this.maxConsecutiveDays,
    this.colorToken = 'teal',
    this.isPaid = true,
    this.allowHalfDay = true,
    this.requiresReason = true,
    this.requiresDocument = false,
    this.isActive = true,
  });

  factory LeaveTypeConfig.fromJson(Map<String, Object?> json) {
    return LeaveTypeConfig(
      id: _text(json['id']),
      name: _text(json['name']),
      code: _text(json['code']),
      description: _text(json['description']),
      applicantScope: _text(json['applicantScope'], fallback: 'STAFF'),
      annualLimit: _num(json['annualLimit']),
      maxConsecutiveDays: json['maxConsecutiveDays'] == null
          ? null
          : _intVal(json['maxConsecutiveDays']),
      colorToken: _text(json['colorToken'], fallback: 'teal'),
      isPaid: json['isPaid'] != false,
      allowHalfDay: json['allowHalfDay'] != false,
      requiresReason: json['requiresReason'] != false,
      requiresDocument: json['requiresDocument'] == true,
      isActive: json['isActive'] != false,
    );
  }

  final String id;
  final String name;
  final String code;
  final String description;
  final String applicantScope;
  final double annualLimit;
  final int? maxConsecutiveDays;
  final String colorToken;
  final bool isPaid;
  final bool allowHalfDay;
  final bool requiresReason;
  final bool requiresDocument;
  final bool isActive;

  @override
  List<Object?> get props => [
        id,
        name,
        code,
        description,
        applicantScope,
        annualLimit,
        maxConsecutiveDays,
        colorToken,
        isPaid,
        allowHalfDay,
        requiresReason,
        requiresDocument,
        isActive,
      ];
}

class LeaveConfigData extends Equatable {
  const LeaveConfigData({
    required this.policy,
    this.leaveTypes = const [],
    this.academicYears = const [],
    this.annualPolicies = const [],
  });

  factory LeaveConfigData.fromJson(Map<String, Object?> json) {
    return LeaveConfigData(
      policy: LeavePolicyConfig.fromJson(_map(json['policy'])),
      leaveTypes: [
        for (final item in _list(json['leaveTypes'])) LeaveTypeConfig.fromJson(item),
      ],
      academicYears: [
        for (final item in _list(json['academicYears'])) AcademicYearOption.fromJson(item),
      ],
      annualPolicies: [
        for (final item in _list(json['annualPolicies'])) LeaveYearPolicy.fromJson(item),
      ],
    );
  }

  final LeavePolicyConfig policy;
  final List<LeaveTypeConfig> leaveTypes;
  final List<AcademicYearOption> academicYears;
  final List<LeaveYearPolicy> annualPolicies;

  @override
  List<Object?> get props => [policy, leaveTypes, academicYears, annualPolicies];
}

int _intVal(Object? value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

String _formatNum(double value) =>
    value == value.roundToDouble() ? value.toInt().toString() : value.toStringAsFixed(1);

String _text(Object? value, {String fallback = ''}) {
  final str = value?.toString().trim() ?? '';
  return str.isEmpty ? fallback : str;
}

String? _nullableText(Object? value) {
  final str = value?.toString().trim() ?? '';
  return str.isEmpty ? null : str;
}

String _dateOnly(Object? value) {
  final str = value?.toString().trim() ?? '';
  return str.length >= 10 ? str.substring(0, 10) : str;
}

double _num(Object? value, {double fallback = 0}) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}

Map<String, Object?> _map(Object? value) =>
    value is Map<String, Object?> ? value : const {};

List<Map<String, Object?>> _list(Object? value) {
  if (value is! List<Object?>) return const [];
  return [
    for (final item in value)
      if (item is Map<String, Object?>) item,
  ];
}
