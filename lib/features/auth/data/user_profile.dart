import 'package:equatable/equatable.dart';

/// A Permission Group assigned to the signed-in user, from `GET /auth/me`.
class UserRoleSummary extends Equatable {
  const UserRoleSummary({
    required this.id,
    required this.name,
    required this.code,
    required this.roleKind,
    this.isSystem = false,
  });

  factory UserRoleSummary.fromJson(Map<String, Object?> json) {
    return UserRoleSummary(
      id: _text(json['id']),
      name: _text(json['name']),
      code: _text(json['code']),
      roleKind: _text(json['roleKind']),
      isSystem: json['isSystem'] == true,
    );
  }

  final String id;
  final String name;
  final String code;
  final String roleKind;
  final bool isSystem;

  String get formattedKind => roleKind.replaceAll('_', ' ');

  static String _text(Object? value) => value?.toString() ?? '';

  @override
  List<Object?> get props => [id, name, code, roleKind, isSystem];
}

/// An assigned School Location, from `GET /auth/me`.
class UserLocationSummary extends Equatable {
  const UserLocationSummary({
    required this.id,
    required this.name,
    required this.code,
  });

  factory UserLocationSummary.fromJson(Map<String, Object?> json) {
    return UserLocationSummary(
      id: _text(json['id']),
      name: _text(json['name']),
      code: _text(json['code']),
    );
  }

  final String id;
  final String name;
  final String code;

  static String _text(Object? value) => value?.toString() ?? '';

  @override
  List<Object?> get props => [id, name, code];
}

/// Active school academic session (year) returned by `/auth/me`.
class AcademicSessionSummary extends Equatable {
  const AcademicSessionSummary({
    required this.id,
    required this.name,
    this.isCurrent = true,
  });

  factory AcademicSessionSummary.fromJson(Map<String, Object?> json) {
    return AcademicSessionSummary(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      isCurrent: json['isCurrent'] == true,
    );
  }

  final String id;
  final String name;
  final bool isCurrent;

  @override
  List<Object?> get props => [id, name, isCurrent];
}

/// A class/section assigned to the signed-in teacher.
class AssignedClassSummary extends Equatable {
  const AssignedClassSummary({
    required this.id,
    required this.name,
    this.section = '',
    this.academicYearId = '',
    this.isClassTeacher = false,
  });

  factory AssignedClassSummary.fromJson(Map<String, Object?> json) {
    return AssignedClassSummary(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      section: json['section']?.toString() ?? '',
      academicYearId: json['academicYearId']?.toString() ?? '',
      isClassTeacher: json['isClassTeacher'] == true,
    );
  }

  final String id;
  final String name;
  final String section;
  final String academicYearId;
  final bool isClassTeacher;

  String get label => section.isEmpty ? name : '$name - $section';

  @override
  List<Object?> get props => [id, name, section, academicYearId, isClassTeacher];
}

/// A subject assigned to the signed-in teacher.
class AssignedSubjectSummary extends Equatable {
  const AssignedSubjectSummary({
    required this.id,
    required this.name,
    this.code = '',
    this.isElective = false,
  });

  factory AssignedSubjectSummary.fromJson(Map<String, Object?> json) {
    return AssignedSubjectSummary(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      isElective: json['isElective'] == true,
    );
  }

  final String id;
  final String name;
  final String code;
  final bool isElective;

  @override
  List<Object?> get props => [id, name, code, isElective];
}

/// Signed-in teacher's personal academic scope from `/auth/me`.
class TeacherAcademicSummary extends Equatable {
  const TeacherAcademicSummary({
    required this.id,
    this.employeeId = '',
    this.designation = '',
    this.assignedClasses = const [],
    this.assignedSubjects = const [],
  });

  factory TeacherAcademicSummary.fromJson(Map<String, Object?> json) {
    final rawClasses = json['assignedClasses'];
    final rawSubjects = json['assignedSubjects'];
    return TeacherAcademicSummary(
      id: json['id']?.toString() ?? '',
      employeeId: json['employeeId']?.toString() ?? '',
      designation: json['designation']?.toString() ?? '',
      assignedClasses: rawClasses is List<Object?>
          ? [
              for (final item in rawClasses)
                if (item is Map<String, Object?>) AssignedClassSummary.fromJson(item),
            ]
          : const [],
      assignedSubjects: rawSubjects is List<Object?>
          ? [
              for (final item in rawSubjects)
                if (item is Map<String, Object?>) AssignedSubjectSummary.fromJson(item),
            ]
          : const [],
    );
  }

  final String id;
  final String employeeId;
  final String designation;
  final List<AssignedClassSummary> assignedClasses;
  final List<AssignedSubjectSummary> assignedSubjects;

  @override
  List<Object?> get props => [id, employeeId, designation, assignedClasses, assignedSubjects];
}

/// Signed-in student's own class, section, and academic session from `/auth/me`.
class StudentAcademicSummary extends Equatable {
  const StudentAcademicSummary({
    required this.id,
    this.admissionNo = '',
    this.rollNumber = '',
    this.classId = '',
    this.className = '',
    this.section = '',
    this.academicYearId = '',
    this.academicYearName = '',
    this.electiveSubjectIds = const [],
  });

  factory StudentAcademicSummary.fromJson(Map<String, Object?> json) {
    final rawElectives = json['electiveSubjectIds'];
    return StudentAcademicSummary(
      id: json['id']?.toString() ?? '',
      admissionNo: json['admissionNo']?.toString() ?? '',
      rollNumber: json['rollNumber']?.toString() ?? '',
      classId: json['classId']?.toString() ?? '',
      className: json['className']?.toString() ?? '',
      section: json['section']?.toString() ?? '',
      academicYearId: json['academicYearId']?.toString() ?? '',
      academicYearName: json['academicYearName']?.toString() ?? '',
      electiveSubjectIds: rawElectives is List<Object?>
          ? [for (final id in rawElectives) if (id != null) id.toString()]
          : const [],
    );
  }

  final String id;
  final String admissionNo;
  final String rollNumber;
  final String classId;
  final String className;
  final String section;
  final String academicYearId;
  final String academicYearName;
  final List<String> electiveSubjectIds;

  String get classLabel => section.isEmpty ? className : '$className - $section';

  @override
  List<Object?> get props => [
        id,
        admissionNo,
        rollNumber,
        classId,
        className,
        section,
        academicYearId,
        academicYearName,
        electiveSubjectIds,
      ];
}

/// The signed-in person, from `GET /auth/me`.
class UserProfile extends Equatable {
  const UserProfile({
    this.userId = '',
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.userType,
    required this.schoolName,
    this.schoolCode = '',
    this.isPlatformAdmin = false,
    this.employeeId = '',
    this.designation = '',
    this.roleNames = const [],
    this.roles = const [],
    this.locations = const [],
    this.permissions = const [],
    this.academicSession,
    this.teacherProfile,
    this.studentProfile,
  });

  /// Reads the `/auth/me` payload: `{ user, school, locations, roles, permissions, ... }`.
  factory UserProfile.fromJson(Map<String, Object?> json) {
    final user = _map(json['user']);
    final school = _map(json['school']);
    final employeeProfile = _map(user['employeeProfile']);
    final designationMap = _map(employeeProfile['designation']);
    final rawRoles = json['roles'];
    final parsedRoles = rawRoles is List<Object?>
        ? [
            for (final role in rawRoles)
              if (role is Map<String, Object?>) UserRoleSummary.fromJson(role),
          ].where((role) => role.name.isNotEmpty).toList(growable: false)
        : const <UserRoleSummary>[];

    final rawLocations = json['locations'];
    final parsedLocations = rawLocations is List<Object?>
        ? [
            for (final loc in rawLocations)
              if (loc is Map<String, Object?>) UserLocationSummary.fromJson(loc),
          ].where((loc) => loc.name.isNotEmpty).toList(growable: false)
        : const <UserLocationSummary>[];

    final rawPermissions = json['permissions'];
    final parsedPermissions = rawPermissions is List<Object?>
        ? [for (final p in rawPermissions) _text(p)]
            .where((code) => code.isNotEmpty)
            .toList(growable: false)
        : const <String>[];

    final sessionMap = _map(json['academicSession']);
    final teacherMap = _map(json['teacherProfile']);
    final studentMap = _map(json['studentProfile']);

    return UserProfile(
      userId: _text(user['id']),
      firstName: _text(user['firstName']),
      lastName: _text(user['lastName']),
      email: _text(user['email']),
      userType: _text(user['userType']),
      schoolName: _text(school['name']),
      schoolCode: _text(school['code']),
      isPlatformAdmin: user['isPlatformAdmin'] == true,
      employeeId: _text(employeeProfile['employeeId']),
      designation: _text(designationMap['name']),
      roleNames: parsedRoles.map((r) => r.name).toList(growable: false),
      roles: parsedRoles,
      locations: parsedLocations,
      permissions: parsedPermissions,
      academicSession:
          sessionMap.isNotEmpty ? AcademicSessionSummary.fromJson(sessionMap) : null,
      teacherProfile:
          teacherMap.isNotEmpty ? TeacherAcademicSummary.fromJson(teacherMap) : null,
      studentProfile:
          studentMap.isNotEmpty ? StudentAcademicSummary.fromJson(studentMap) : null,
    );
  }

  final String userId;
  final String firstName;
  final String lastName;
  final String email;
  final String userType;
  final String schoolName;
  final String schoolCode;
  final bool isPlatformAdmin;
  final String employeeId;
  final String designation;
  final List<String> roleNames;
  final List<UserRoleSummary> roles;
  final List<UserLocationSummary> locations;
  final List<String> permissions;
  final AcademicSessionSummary? academicSession;
  final TeacherAcademicSummary? teacherProfile;
  final StudentAcademicSummary? studentProfile;

  String get fullName => '$firstName $lastName'.trim();

  bool get isEmployee => isStaff && !isPlatformAdmin && employeeId.isNotEmpty;
  bool get isStaff => userType == 'STAFF';
  bool get isStudent => userType == 'STUDENT';
  bool get isTeacher => isStaff && teacherProfile != null;

  bool get isCentralAdmin => roles.any((role) => role.roleKind == 'CENTRAL_ADMIN');

  bool hasPermission(String code) => permissions.contains(code);

  bool hasAnyPermission(List<String> codes) => codes.any(permissions.contains);

  /// Letter-initial avatar text (the web app uses letter avatars, not photos).
  String get initials {
    final first = firstName.isEmpty ? '' : firstName[0];
    final last = lastName.isEmpty ? '' : lastName[0];
    final letters = '$first$last'.toUpperCase();
    return letters.isEmpty ? '?' : letters;
  }

  static Map<String, Object?> _map(Object? value) =>
      value is Map<String, Object?> ? value : const {};

  static String _text(Object? value) => value?.toString() ?? '';

  @override
  List<Object?> get props => [
        userId,
        firstName,
        lastName,
        email,
        userType,
        schoolName,
        schoolCode,
        isPlatformAdmin,
        employeeId,
        designation,
        roleNames,
        roles,
        locations,
        permissions,
        academicSession,
        teacherProfile,
        studentProfile,
      ];
}
