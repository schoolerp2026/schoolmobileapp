import 'package:school_erp_app/features/employee_attendance/data/attendance.dart';
import 'package:school_erp_app/features/employee_attendance/repository/attendance_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:school_erp_app/core/session/auth_session_cubit.dart';
import 'package:school_erp_app/core/session/session.dart';
import 'package:school_erp_app/features/auth/data/user_profile.dart';
import 'package:school_erp_app/features/auth/repository/auth_repository.dart';
import 'package:school_erp_app/features/home/pages/home_page.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockAttendance extends Mock implements AttendanceRepository {}

void main() {
  const session = Session(accessToken: 'token', refreshToken: 'refresh');
  const teacher = UserProfile(
    userId: 'teacher-1',
    firstName: 'Demo',
    lastName: 'Teacher',
    email: 'teacher.sch0021@educript.local',
    userType: 'STAFF',
    schoolName: 'Subhasgram Vidyalaya',
    schoolCode: 'SCH0021',
    employeeId: 'TCH-SCH0021-01',
    designation: 'Teacher',
    roles: [
      UserRoleSummary(
        id: 'role-1',
        name: 'Teacher Access',
        code: 'TEACHER',
        roleKind: 'LOCATION_ADMIN',
      ),
    ],
    locations: [
      UserLocationSummary(id: 'loc-1', name: 'Main Campus', code: 'MAIN'),
    ],
    permissions: [
      'students:read',
      'student_insights:read',
      'student_portfolio:read',
      'payroll:self',
      'leaves:self',
      'leaves:apply',
      'leaves:create',
      'leaves:read',
      'leaves:calendar',
      'expenses:self',
      'timetable:read',
    ],
  );

  testWidgets(
    'teacher sees all permitted modules with icons in grid and sidebar drawer',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1100));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final authRepo = _MockAuthRepository();
      final sessionCubit = AuthSessionCubit(authRepo);
      sessionCubit.signedIn(session, teacher);

      final attendance = _MockAttendance();
      when(() => attendance.fetch(session, null)).thenAnswer(
        (_) async => Attendance({
          'month': '2026-12',
          'today': '2026-12-21',
          'enabled': true,
          'shift': {
            'shiftName': 'General',
            'shiftInTime': '09:00',
            'shiftOutTime': '17:00',
          },
          'days': [
            {
              'date': '2026-12-21',
              'status': '',
              'sessions': <Map<String, dynamic>>[],
            },
          ],
        }),
      );
      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: [
            RepositoryProvider<AttendanceRepository>.value(value: attendance),
            BlocProvider.value(value: sessionCubit),
          ],
          child: const MaterialApp(home: HomePage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Slide to Punch In'), findsOneWidget);
      expect(find.text('All Modules'), findsOneWidget);
      expect(find.text('11 modules'), findsOneWidget);
      expect(find.text('Teacher Access'), findsOneWidget);
      expect(find.text('11 perms'), findsOneWidget);

      // Existing module icons appear in the home grid.
      expect(find.byIcon(Icons.school_outlined), findsOneWidget);
      expect(find.byIcon(Icons.event_note_outlined), findsOneWidget);
      expect(find.byIcon(Icons.schedule_outlined), findsWidgets);
      expect(find.text('Fee Management'), findsNothing);

      // Search filters visible modules.
      await tester.enterText(find.byType(TextField), 'Timetable');
      await tester.pumpAndSettle();
      expect(find.text('1 modules'), findsOneWidget);
      expect(find.text('Students'), findsNothing);

      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(find.text('11 modules'), findsOneWidget);

      // Open sidebar drawer and verify navigation groups, shortcuts, and all permitted modules.
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();

      expect(find.text('PORTAL NAVIGATION'), findsOneWidget);
      expect(find.text('QUICK SHORTCUTS'), findsOneWidget);
      expect(find.text('User'), findsOneWidget);
      expect(find.text('Leave Management'), findsOneWidget);
      expect(find.text('Finance'), findsOneWidget);
      expect(find.text('Academics'), findsOneWidget);
      expect(find.text('Main Campus (MAIN)'), findsOneWidget);
      expect(find.text('Sign Out'), findsOneWidget);

      final drawerScrollable = find.descendant(
        of: find.byType(Drawer),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('ALL PERMITTED MODULES'),
        200,
        scrollable: drawerScrollable,
      );
      expect(find.text('ALL PERMITTED MODULES'), findsOneWidget);

      // Scroll back up and filter by category in the sidebar.
      await tester.scrollUntilVisible(
        find.text('Leave Management'),
        -200,
        scrollable: drawerScrollable,
      );
      await tester.tap(find.text('Leave Management'));
      await tester.pumpAndSettle();
      expect(find.text('Leave Management'), findsOneWidget);
      expect(find.text('4 modules'), findsOneWidget);
      expect(find.text('Students'), findsNothing);

      // Dragging the oval handle at the top of the bottom task bar upward acts as back.
      final handle = find.byKey(const ValueKey('taskbar-back-handle'));
      expect(handle, findsOneWidget);
      await tester.drag(handle, const Offset(0, -40));
      await tester.pumpAndSettle();
      expect(find.text('All Modules'), findsOneWidget);
      expect(find.text('11 modules'), findsOneWidget);
    },
  );

  testWidgets(
    'dragging the bottom oval handle upward pops back from a pushed page',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1100));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final authRepo = _MockAuthRepository();
      final sessionCubit = AuthSessionCubit(authRepo);
      sessionCubit.signedIn(session, teacher);

      final attendance = _MockAttendance();
      when(() => attendance.fetch(session, null)).thenAnswer(
        (_) async => Attendance({
          'month': '2026-12',
          'today': '2026-12-21',
          'enabled': true,
          'shift': {
            'shiftName': 'General',
            'shiftInTime': '09:00',
            'shiftOutTime': '17:00',
          },
          'days': [
            {
              'date': '2026-12-21',
              'status': '',
              'sessions': <Map<String, dynamic>>[],
            },
          ],
        }),
      );
      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: [
            RepositoryProvider<AttendanceRepository>.value(value: attendance),
            BlocProvider.value(value: sessionCubit),
          ],
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const HomePage(),
                        ),
                      );
                    },
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('All Modules'), findsOneWidget);

      await tester.drag(
        find.byKey(const ValueKey('taskbar-back-handle')),
        const Offset(0, -40),
      );
      await tester.pumpAndSettle();
      expect(find.text('Open'), findsOneWidget);
    },
  );
}
