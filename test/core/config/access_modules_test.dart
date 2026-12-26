import 'package:flutter_test/flutter_test.dart';
import 'package:school_erp_app/core/config/access_modules.dart';
import 'package:school_erp_app/features/auth/data/user_profile.dart';

void main() {
  test('shows only teacher-permitted modules when a Teacher logs in', () {
    const teacherProfile = UserProfile(
      firstName: 'Riya',
      lastName: 'Sen',
      email: 'teacher@educript.local',
      userType: 'STAFF',
      schoolName: 'Subhasgram Vidyalaya',
      designation: 'Teacher',
      roles: [
        UserRoleSummary(
          id: 'r1',
          name: 'Teacher',
          code: 'TEACHER',
          roleKind: 'CUSTOM',
        ),
      ],
      permissions: [
        'students:read',
        'attendance:read',
        'attendance:mark',
        'homework:read',
        'homework:create',
        'leaves:self',
        'leaves:apply',
        'payroll:self',
      ],
    );

    final groups = filterAccessModules(teacherProfile);
    final groupLabels = groups.map((g) => g.label).toList();
    final itemKeys = groups.expand((g) => g.items).map((item) => item.key).toList();

    expect(groupLabels, ['User', 'Leave Management', 'Academics']);
    expect(
      itemKeys,
      containsAll(['students', 'my-payroll', 'leave-history', 'leave-apply', 'attendance', 'homework']),
    );
    expect(itemKeys, isNot(contains('fee-management')));
    expect(itemKeys, isNot(contains('employees')));
    expect(itemKeys, isNot(contains('roles')));
    expect(itemKeys, isNot(contains('master-designations')));
  });

  test('hides My Payroll and platform Schools for Central School Admin', () {
    const adminProfile = UserProfile(
      firstName: 'School',
      lastName: 'Admin',
      email: 'admin@educript.local',
      userType: 'STAFF',
      schoolName: 'Subhasgram Vidyalaya',
      roles: [
        UserRoleSummary(
          id: 'r-admin',
          name: 'School Administrator',
          code: 'SCHOOL_ADMIN',
          roleKind: 'CENTRAL_ADMIN',
        ),
      ],
      permissions: [
        'school_profile:read',
        'employees:read',
        'fees:read',
        'payroll:self',
        'payroll:read',
      ],
    );

    final itemKeys = filterAccessModules(adminProfile).expand((g) => g.items).map((i) => i.key).toList();

    expect(itemKeys, containsAll(['school-profile', 'employees', 'fee-management', 'hr-payroll']));
    expect(itemKeys, isNot(contains('my-payroll')));
    expect(itemKeys, isNot(contains('schools')));
  });

  test('shows Finance modules for an Accountant without Academics', () {
    const accountantProfile = UserProfile(
      firstName: 'Karan',
      lastName: 'Das',
      email: 'accountant@educript.local',
      userType: 'STAFF',
      schoolName: 'Subhasgram Vidyalaya',
      designation: 'Accountant',
      roles: [
        UserRoleSummary(
          id: 'r-fin',
          name: 'Finance Desk',
          code: 'FINANCE_DESK',
          roleKind: 'LOCATION_ADMIN',
        ),
      ],
      permissions: [
        'fees:read',
        'fees:collect',
        'ledger:read',
        'expenses:self',
      ],
    );

    final groups = filterAccessModules(accountantProfile);
    expect(groups.map((g) => g.label).toList(), ['Finance']);
    expect(
      groups.single.items.map((i) => i.key).toList(),
      ['fee-management', 'expense-claims', 'ledger'],
    );
  });

  test('shows My Fees module for a Student without staff Finance tabs', () {
    const studentProfile = UserProfile(
      firstName: 'Ananya',
      lastName: 'Chatterjee',
      email: 'ananya@subvid.edu.in',
      userType: 'STUDENT',
      schoolName: 'Subhasgram Vidyalaya',
      permissions: ['homework:read', 'syllabus:read', 'exams:read'],
    );

    final groups = filterAccessModules(studentProfile);
    final itemKeys = groups.expand((g) => g.items).map((i) => i.key).toList();

    expect(itemKeys, containsAll(['my-fees', 'teaching-materials', 'leave-holidays']));
    expect(itemKeys, isNot(contains('fee-management')));
    expect(itemKeys, isNot(contains('employee-attendance')));
    expect(itemKeys, isNot(contains('leave-apply')));
    expect(itemKeys, isNot(contains('leave-history')));
    expect(itemKeys, isNot(contains('leave-balances')));
    expect(itemKeys, isNot(contains('leave-types')));
    expect(itemKeys, isNot(contains('leave-calendar')));
    expect(itemKeys, isNot(contains('leave-requests')));
  });
}
