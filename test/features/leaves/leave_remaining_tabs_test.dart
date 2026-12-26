import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:school_erp_app/core/session/auth_session_cubit.dart';
import 'package:school_erp_app/core/session/session.dart';
import 'package:school_erp_app/features/auth/data/user_profile.dart';
import 'package:school_erp_app/features/auth/repository/auth_repository.dart';
import 'package:school_erp_app/features/leaves/data/leave_models.dart';
import 'package:school_erp_app/features/leaves/pages/leave_balance_page.dart';
import 'package:school_erp_app/features/leaves/pages/leave_calendar_page.dart';
import 'package:school_erp_app/features/leaves/pages/leave_holidays_page.dart';
import 'package:school_erp_app/features/leaves/pages/leave_types_page.dart';
import 'package:school_erp_app/features/leaves/repository/leave_repository.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockLeaveRepository extends Mock implements LeaveRepository {}

void main() {
  const session = Session(accessToken: 'token', refreshToken: 'refresh');

  const studentProfile = UserProfile(
    userId: 'student-1',
    firstName: 'Ananya',
    lastName: 'Chatterjee',
    email: 'ananya@subvid.edu.in',
    userType: 'STUDENT',
    schoolName: 'Subhasgram Vidyalaya',
    permissions: ['leaves:holiday_view'],
  );

  const teacherSelfProfile = UserProfile(
    userId: 'teacher-1',
    firstName: 'Demo',
    lastName: 'Teacher',
    email: 'teacher.sch0021@educript.local',
    userType: 'STAFF',
    schoolName: 'Subhasgram Vidyalaya',
    employeeId: 'TCH-01',
    designation: 'Teacher',
    permissions: ['leaves:self', 'leaves:apply', 'leaves:calendar', 'leaves:holiday_view'],
  );

  const hrAdminProfile = UserProfile(
    userId: 'admin-1',
    firstName: 'School',
    lastName: 'Admin',
    email: 'admin@educript.local',
    userType: 'STAFF',
    schoolName: 'Subhasgram Vidyalaya',
    permissions: [
      'leaves:balances',
      'leaves:configure',
      'leaves:calendar',
      'leaves:holidays',
    ],
  );

  Widget wrapPage(UserProfile profile, LeaveRepository repo, Widget page) {
    final authRepo = _MockAuthRepository();
    final authCubit = AuthSessionCubit(authRepo);
    authCubit.signedIn(session, profile);

    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<LeaveRepository>.value(value: repo),
        BlocProvider.value(value: authCubit),
      ],
      child: MaterialApp(home: page),
    );
  }

  testWidgets('student sees official school holidays read-only without Add Holiday button', (
    tester,
  ) async {
    final repo = _MockLeaveRepository();
    when(() => repo.fetchHolidays(session)).thenAnswer(
      (_) async => const [
        LeaveHoliday(
          id: 'h1',
          title: 'Republic Day',
          startDate: '2026-01-26',
          endDate: '2026-01-26',
          isActive: true,
        ),
      ],
    );

    await tester.pumpWidget(wrapPage(studentProfile, repo, const LeaveHolidaysPage()));
    await tester.pumpAndSettle();

    expect(find.text('Republic Day'), findsOneWidget);
    expect(find.textContaining('Official School Holidays'), findsOneWidget);
    expect(find.text('Add Holiday'), findsNothing);
  });

  testWidgets('teacher without leaves:balances sees only their own leave balance', (tester) async {
    final repo = _MockLeaveRepository();
    when(() => repo.fetchSelfBalance(session, 'teacher-1', academicYearId: null)).thenAnswer(
      (_) async => const ApplicantBalanceData(
        academicYearId: 'y1',
        academicYears: [AcademicYearOption(id: 'y1', name: '2026-27', isCurrent: true)],
        balances: [
          LeaveBalanceItem(
            leaveTypeId: 'lt1',
            leaveTypeName: 'Casual Leave',
            annualLimit: 10,
            usedDays: 2,
            pendingDays: 1,
            remainingDays: 8,
            isPaid: true,
          ),
        ],
      ),
    );

    await tester.pumpWidget(wrapPage(teacherSelfProfile, repo, const LeaveBalancePage()));
    await tester.pumpAndSettle();

    expect(find.text('My Leave Balance'), findsOneWidget);
    expect(find.text('Casual Leave'), findsOneWidget);
    expect(find.text('8 / 10 days left · 1 pending'), findsOneWidget);
    expect(find.text('Staff Balances'), findsNothing);
    verifyNever(
      () => repo.fetchStaffBalances(
        session,
        academicYearId: any(named: 'academicYearId'),
        search: any(named: 'search'),
      ),
    );
  });

  testWidgets('leave calendar renders current month entries and opens day sheet', (tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repo = _MockLeaveRepository();
    final now = DateTime.now();
    final month = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final day15 = '$month-15';

    when(() => repo.fetchCalendar(session, month)).thenAnswer(
      (_) async => LeaveCalendarData(
        weekendDays: const ['SUN'],
        holidays: [
          LeaveHoliday(
            id: 'h-cal',
            title: 'Foundation Day',
            startDate: day15,
            endDate: day15,
          ),
        ],
        entries: const [],
      ),
    );

    await tester.pumpWidget(wrapPage(teacherSelfProfile, repo, const LeaveCalendarPage()));
    await tester.pumpAndSettle();

    expect(find.text('Holiday Days: 1'), findsOneWidget);
    await tester.tap(find.text('15'));
    await tester.pumpAndSettle();

    expect(find.text('Holiday: Foundation Day'), findsOneWidget);
  });

  testWidgets('leave types and policies page displays school policy and leave types for admin', (
    tester,
  ) async {
    final repo = _MockLeaveRepository();
    when(() => repo.fetchConfig(session)).thenAnswer(
      (_) async => const LeaveConfigData(
        policy: LeavePolicyConfig(
          defaultAcademicYearId: 'y1',
          quotaEnforcement: 'WARN',
          weekendDays: ['SUN'],
        ),
        academicYears: [AcademicYearOption(id: 'y1', name: '2026-27', isCurrent: true)],
        leaveTypes: [
          LeaveTypeConfig(
            id: 'lt-1',
            name: 'Sick Leave',
            code: 'SICK',
            annualLimit: 10,
            isPaid: true,
          ),
        ],
      ),
    );

    await tester.pumpWidget(wrapPage(hrAdminProfile, repo, const LeaveTypesPage()));
    await tester.pumpAndSettle();

    expect(find.text('School Leave Policy'), findsOneWidget);
    expect(find.text('Sick Leave (SICK)'), findsOneWidget);
    expect(find.text('Add Leave Type'), findsOneWidget);
  });
}
