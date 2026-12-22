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
  });

  /// Reads the `/auth/me` payload: `{ user, school, locations, roles, permissions }`.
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

  String get fullName => '$firstName $lastName'.trim();

  bool get isEmployee => isStaff && !isPlatformAdmin && employeeId.isNotEmpty;
  bool get isStaff => userType == 'STAFF';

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
      ];
}
