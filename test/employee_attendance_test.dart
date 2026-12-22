import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:school_erp_app/core/network/api_exception.dart';
import 'package:school_erp_app/core/session/auth_session_cubit.dart';
import 'package:school_erp_app/features/auth/repository/auth_repository.dart';
import 'package:geolocator/geolocator.dart';
import 'package:school_erp_app/core/config/access_modules.dart';
import 'package:school_erp_app/core/session/session.dart';
import 'package:school_erp_app/features/auth/data/user_profile.dart';
import 'package:school_erp_app/features/employee_attendance/bloc/attendance_cubit.dart';
import 'package:school_erp_app/features/employee_attendance/data/attendance.dart';
import 'package:school_erp_app/features/employee_attendance/pages/attendance_page.dart';
import 'package:school_erp_app/features/employee_attendance/repository/attendance_repository.dart';

class _Auth extends Fake implements AuthRepository {}

const _radiusError = 'Outside the office radius of 200 m.';

class _Repo extends Fake implements AttendanceRepository {
  int sent = 0;
  bool denied = false;
  bool outside = false;
  bool working = false;
  @override
  Future<Attendance> fetch(Session session, String? month) async => Attendance({
    'month': '2026-12',
    'today': '2026-12-21',
    'enabled': true,
    'shift': <String, dynamic>{},
    'days': [
      {
        'date': '2026-12-21',
        'status': '',
        'sessions': <Map<String, dynamic>>[
          if (working) {'id': 'open', 'in': '09:00', 'minutes': 20},
        ],
      },
    ],
  });
  @override
  Future<Position> locate() async {
    if (denied) throw StateError('Denied');
    return Position(
      longitude: 88,
      latitude: 22,
      timestamp: DateTime.now(),
      accuracy: 5,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
  }

  @override
  Future<Attendance> punch(
    Session session,
    Attendance data,
    Position position,
  ) async {
    if (outside) {
      throw const ApiException(_radiusError, kind: ApiErrorKind.rejected);
    }
    sent++;
    working = !working;
    return fetch(session, null);
  }
}

void main() {
  for (final working in [false, true]) {
    final action = working ? 'Punch Out' : 'Punch In';
    testWidgets(
      '$action error floats briefly and leaves the slider available',
      (tester) async {
        final auth = AuthSessionCubit(_Auth())
          ..signedIn(
            const Session(accessToken: 'test', refreshToken: 'test'),
            const UserProfile(
              firstName: 'Test',
              lastName: 'Staff',
              email: '',
              userType: 'STAFF',
              schoolName: 'School',
              employeeId: 'E1',
            ),
          );
        addTearDown(auth.close);
        final repo = _Repo()
          ..outside = true
          ..working = working;
        await tester.pumpWidget(
          RepositoryProvider<AttendanceRepository>.value(
            value: repo,
            child: BlocProvider.value(
              value: auth,
              child: const MaterialApp(
                home: Scaffold(body: EmployeePunchCard()),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final slider = find.byType(PunchSlider);
        final colors = Theme.of(tester.element(slider)).colorScheme;
        Color? trackColor() {
          final track = tester.widget<Container>(
            find.descendant(of: slider, matching: find.byType(Container)).first,
          );
          return (track.decoration! as BoxDecoration).color;
        }

        final initial = working ? colors.error : colors.primaryContainer;
        expect(trackColor(), initial);
        final before = tester.getTopLeft(slider);
        tester.widget<PunchSlider>(slider).onSlide();
        // The progress indicator keeps animating while confirmation is open.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        await tester.tap(find.text(action));
        await tester.pumpAndSettle();
        expect(find.widgetWithText(SnackBar, _radiusError), findsOneWidget);
        expect(find.text(_radiusError), findsOneWidget);
        expect(tester.getTopLeft(slider), before);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        expect(find.text(_radiusError), findsNothing);
        expect(find.text('Slide to $action'), findsOneWidget);
        expect(trackColor(), initial);
        repo.outside = false;
        tester.widget<PunchSlider>(slider).onSlide();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        await tester.tap(find.text(action));
        await tester.pumpAndSettle();
        expect(trackColor(), working ? colors.primaryContainer : colors.error);
      },
    );
  }
  test('Only staff with employee profiles see My Attendance', () {
    bool visible(String type, String id) => filterAccessModules(
      UserProfile(
        firstName: 'A',
        lastName: 'B',
        email: '',
        userType: type,
        schoolName: 'Test',
        employeeId: id,
      ),
    ).expand((g) => g.items).any((item) => item.key == 'employee-attendance');
    expect(visible('STAFF', 'E1'), isTrue);
    expect(visible('STAFF', ''), isFalse);
    expect(visible('STUDENT', 'E1'), isFalse);
  });
  test(
    'Location denial and cancellation do not submit. Retry sends once.',
    () async {
      final repo = _Repo();
      final cubit = AttendanceCubit(
        repo,
        const Session(accessToken: 'test', refreshToken: 'test'),
      );
      addTearDown(cubit.close);
      await cubit.load();
      repo.denied = true;
      await cubit.slide((_) async => true);
      expect(cubit.state.punchError, 'Denied');
      repo.denied = false;
      await cubit.slide((_) async => false);
      expect(repo.sent, 0);
      await cubit.slide((_) async => true);
      expect(repo.sent, 1);
    },
  );
  testWidgets('Only a full slide initiates a GPS check', (tester) async {
    int slides = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 320,
            child: PunchSlider(working: false, onSlide: () => slides++),
          ),
        ),
      ),
    );
    final start =
        tester.getTopLeft(find.byType(PunchSlider)) + const Offset(28, 28);
    await tester.dragFrom(start, const Offset(80, 0));
    expect(slides, 0);
    await tester.dragFrom(start, const Offset(264, 0));
    expect(slides, 1);
  });
}
