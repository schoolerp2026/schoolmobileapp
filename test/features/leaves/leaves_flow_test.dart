import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:school_erp_app/app/routes.dart';
import 'package:school_erp_app/core/session/auth_session_cubit.dart';
import 'package:school_erp_app/core/session/session.dart';
import 'package:school_erp_app/features/auth/data/user_profile.dart';
import 'package:school_erp_app/features/auth/repository/auth_repository.dart';
import 'package:school_erp_app/features/leaves/data/leave_models.dart';
import 'package:school_erp_app/features/leaves/pages/apply_leave_page.dart';
import 'package:school_erp_app/features/leaves/pages/leave_history_page.dart';
import 'package:school_erp_app/features/leaves/repository/leave_repository.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockLeaveRepository extends Mock implements LeaveRepository {}

void main() {
  const session = Session(accessToken: 'token', refreshToken: 'refresh');
  const teacher = UserProfile(
    userId: 'teacher-1',
    firstName: 'Riya',
    lastName: 'Sen',
    email: 'teacher.sch0021@educript.local',
    userType: 'STAFF',
    schoolName: 'Subhasgram Vidyalaya',
    designation: 'Teacher',
    permissions: ['leaves:apply', 'leaves:create', 'leaves:self', 'leaves:read'],
  );

  setUpAll(() {
    registerFallbackValue(session);
  });

  testWidgets('teacher applies leave and sees Pending status in My Leave History', (tester) async {
    final authRepo = _MockAuthRepository();
    final leaveRepo = _MockLeaveRepository();
    final sessionCubit = AuthSessionCubit(authRepo);
    sessionCubit.signedIn(session, teacher);

    when(() => leaveRepo.fetchOptions(any())).thenAnswer(
      (_) async => const LeaveOptionsData(
        defaultAcademicYearId: 'year-1',
        allowHalfDay: true,
        academicYears: [AcademicYearOption(id: 'year-1', name: '2026-27', isCurrent: true)],
        leaveTypes: [
          LeaveTypeOption(id: 'lt-1', name: 'Sick Leave', code: 'SL', annualLimit: 10),
        ],
        applicants: [
          LeaveApplicantOption(
            id: 'other-1',
            firstName: 'Ananda',
            lastName: 'Ghosh',
            email: 'ananda@gmail.com',
            locationId: 'loc-1',
          ),
          LeaveApplicantOption(
            id: 'teacher-1',
            firstName: 'Riya',
            lastName: 'Sen',
            email: 'teacher.sch0021@educript.local',
            designation: 'Teacher',
            locationId: 'loc-1',
          ),
        ],
      ),
    );
    when(
      () => leaveRepo.fetchApplicantBalance(
        any(),
        'teacher-1',
        academicYearId: any(named: 'academicYearId'),
      ),
    ).thenAnswer(
      (_) async => const [
        LeaveBalanceItem(
          leaveTypeId: 'lt-1',
          leaveTypeName: 'Sick Leave',
          annualLimit: 10,
          usedDays: 2,
          remainingDays: 8,
        ),
      ],
    );
    when(
      () => leaveRepo.applyLeave(
        any(),
        applicantId: 'teacher-1',
        leaveTypeId: 'lt-1',
        academicYearId: any(named: 'academicYearId'),
        locationId: any(named: 'locationId'),
        startDate: any(named: 'startDate'),
        endDate: any(named: 'endDate'),
        durationType: any(named: 'durationType'),
        reason: 'Medical appointment',
        attachmentNote: any(named: 'attachmentNote'),
      ),
    ).thenAnswer((_) async => const LeaveSubmitResult());
    when(
      () => leaveRepo.fetchMyLeaves(any(), status: any(named: 'status'), limit: any(named: 'limit')),
    ).thenAnswer(
      (_) async => const [
        LeaveApplicationRecord(
          id: 'lv-1',
          applicantId: 'teacher-1',
          leaveTypeName: 'Sick Leave',
          startDate: '2026-12-21',
          endDate: '2026-12-21',
          status: 'PENDING',
          reason: 'Medical appointment',
        ),
      ],
    );

    final router = GoRouter(
      initialLocation: AppRoutes.leaveApply,
      routes: [
        GoRoute(path: AppRoutes.leaveApply, builder: (_, _) => const ApplyLeavePage()),
        GoRoute(path: AppRoutes.leaveHistory, builder: (_, _) => const LeaveHistoryPage()),
      ],
    );

    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [RepositoryProvider<LeaveRepository>.value(value: leaveRepo)],
        child: BlocProvider<AuthSessionCubit>.value(
          value: sessionCubit,
          child: MaterialApp.router(routerConfig: router),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Balance: 8 / 10 days left'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Reason'), 'Medical appointment');
    final submitButton = find.text('Submit Leave Request');
    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    verify(
      () => leaveRepo.applyLeave(
        session,
        applicantId: 'teacher-1',
        leaveTypeId: 'lt-1',
        academicYearId: 'year-1',
        locationId: 'loc-1',
        startDate: any(named: 'startDate'),
        endDate: any(named: 'endDate'),
        durationType: 'FULL_DAY',
        reason: 'Medical appointment',
        attachmentNote: '',
      ),
    ).called(1);

    expect(find.text('My Leave History'), findsOneWidget);
    expect(find.text('Pending'), findsAtLeastNWidgets(1));
    expect(find.text('Medical appointment'), findsOneWidget);

    router.dispose();
    await sessionCubit.close();
  });

  testWidgets('displays Approved, Pending, and Rejected leave statuses with review notes', (tester) async {
    final authRepo = _MockAuthRepository();
    final leaveRepo = _MockLeaveRepository();
    final sessionCubit = AuthSessionCubit(authRepo);
    sessionCubit.signedIn(session, teacher);

    when(
      () => leaveRepo.fetchMyLeaves(any(), status: any(named: 'status'), limit: any(named: 'limit')),
    ).thenAnswer(
      (_) async => const [
        LeaveApplicationRecord(
          id: 'lv-1',
          applicantId: 'teacher-1',
          leaveTypeName: 'Casual Leave',
          startDate: '2026-12-22',
          endDate: '2026-12-22',
          status: 'APPROVED',
          reason: 'Family function',
          reviewedByName: 'School Administrator',
          reviewNote: 'Enjoy your leave',
        ),
        LeaveApplicationRecord(
          id: 'lv-2',
          applicantId: 'teacher-1',
          leaveTypeName: 'Sick Leave',
          startDate: '2026-12-24',
          endDate: '2026-12-24',
          status: 'PENDING',
          reason: 'Checkup',
        ),
        LeaveApplicationRecord(
          id: 'lv-3',
          applicantId: 'teacher-1',
          leaveTypeName: 'Earned Leave',
          startDate: '2026-12-26',
          endDate: '2026-12-27',
          daysCount: 2,
          status: 'REJECTED',
          reason: 'Personal work',
          reviewedByName: 'School Administrator',
          reviewNote: 'Exam invigilation scheduled',
        ),
      ],
    );

    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [RepositoryProvider<LeaveRepository>.value(value: leaveRepo)],
        child: BlocProvider<AuthSessionCubit>.value(
          value: sessionCubit,
          child: const MaterialApp(home: LeaveHistoryPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Approved'), findsAtLeastNWidgets(2));
    expect(find.text('Pending'), findsAtLeastNWidgets(2));
    expect(find.text('Rejected'), findsAtLeastNWidgets(2));
    expect(find.text('Enjoy your leave'), findsOneWidget);
    expect(find.text('Exam invigilation scheduled'), findsOneWidget);
    expect(find.text('Cancel Request'), findsOneWidget);

    await sessionCubit.close();
  });

  testWidgets('Leave Requests view loads team leaves with applicant name', (tester) async {
    final authRepo = _MockAuthRepository();
    final leaveRepo = _MockLeaveRepository();
    final sessionCubit = AuthSessionCubit(authRepo);
    sessionCubit.signedIn(session, teacher);

    when(
      () => leaveRepo.fetchTeamLeaves(any(), status: any(named: 'status'), limit: any(named: 'limit')),
    ).thenAnswer(
      (_) async => const [
        LeaveApplicationRecord(
          id: 'lv-team-1',
          applicantId: 'other-1',
          applicantName: 'Ananda Ghosh',
          leaveTypeName: 'Sick Leave',
          startDate: '2026-12-20',
          endDate: '2026-12-20',
          status: 'PENDING',
          reason: 'Outside is very cold',
        ),
      ],
    );

    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [RepositoryProvider<LeaveRepository>.value(value: leaveRepo)],
        child: BlocProvider<AuthSessionCubit>.value(
          value: sessionCubit,
          child: const MaterialApp(home: LeaveHistoryPage(team: true)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Leave Requests'), findsOneWidget);
    expect(find.text('Ananda Ghosh'), findsOneWidget);
    expect(find.text('Outside is very cold'), findsOneWidget);
    expect(find.text('Cancel Request'), findsNothing);

    await sessionCubit.close();
  });
}
