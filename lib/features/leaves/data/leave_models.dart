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

/// Leave quota balance entry from `GET /leaves/applicants/:id/balance`.
class LeaveBalanceItem extends Equatable {
  const LeaveBalanceItem({
    required this.leaveTypeId,
    required this.leaveTypeName,
    this.annualLimit = 0,
    this.usedDays = 0,
    this.pendingDays = 0,
    this.remainingDays = 0,
    this.unlimited = false,
  });

  factory LeaveBalanceItem.fromJson(Map<String, Object?> json) {
    return LeaveBalanceItem(
      leaveTypeId: _text(json['leaveTypeId']),
      leaveTypeName: _text(json['leaveTypeName']),
      annualLimit: _num(json['annualLimit']),
      usedDays: _num(json['usedDays']),
      pendingDays: _num(json['pendingDays']),
      remainingDays: _num(json['remainingDays']),
      unlimited: json['unlimited'] == true,
    );
  }

  final String leaveTypeId;
  final String leaveTypeName;
  final double annualLimit;
  final double usedDays;
  final double pendingDays;
  final double remainingDays;
  final bool unlimited;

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
        annualLimit,
        usedDays,
        pendingDays,
        remainingDays,
        unlimited,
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
