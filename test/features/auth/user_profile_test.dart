import 'package:flutter_test/flutter_test.dart';
import 'package:school_erp_app/features/auth/data/user_profile.dart';

void main() {
  test('parses /auth/me payload including designation, roles, locations and permissions', () {
    final profile = UserProfile.fromJson(const <String, Object?>{
      'user': <String, Object?>{
        'firstName': 'Riya',
        'lastName': 'Sen',
        'email': 'riya.teacher@educript.local',
        'userType': 'STAFF',
        'isPlatformAdmin': false,
        'employeeProfile': <String, Object?>{
          'employeeId': 'EMP-0012',
          'designation': <String, Object?>{'id': 'desig-1', 'name': 'Teacher', 'code': 'TEACHER'},
        },
      },
      'school': <String, Object?>{
        'id': 'sch-1',
        'name': 'Subhasgram Vidyalaya',
        'code': 'SCH0021',
      },
      'locations': <Object?>[
        <String, Object?>{'id': 'loc-1', 'name': 'Main Campus', 'code': 'MAIN'},
      ],
      'roles': <Object?>[
        <String, Object?>{
          'id': 'role-1',
          'name': 'Teacher',
          'code': 'TEACHER',
          'roleKind': 'CUSTOM',
          'isSystem': false,
        },
      ],
      'permissions': <Object?>[
        'students:read',
        'attendance:read',
        'attendance:mark',
        'homework:read',
        'homework:create',
      ],
    });

    expect(profile.fullName, 'Riya Sen');
    expect(profile.schoolName, 'Subhasgram Vidyalaya');
    expect(profile.schoolCode, 'SCH0021');
    expect(profile.employeeId, 'EMP-0012');
    expect(profile.designation, 'Teacher');
    expect(profile.roleNames, ['Teacher']);
    expect(profile.locations.single.name, 'Main Campus');
    expect(profile.isCentralAdmin, isFalse);
    expect(profile.hasPermission('attendance:mark'), isTrue);
    expect(profile.hasPermission('fees:read'), isFalse);
  });
}
