import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:school_erp_app/core/config/access_modules.dart';
import 'package:school_erp_app/core/session/session.dart';
import 'package:school_erp_app/features/auth/data/user_profile.dart';
import 'package:school_erp_app/features/employee_attendance/bloc/attendance_cubit.dart';
import 'package:school_erp_app/features/employee_attendance/data/attendance.dart';
import 'package:school_erp_app/features/employee_attendance/pages/attendance_page.dart';
import 'package:school_erp_app/features/employee_attendance/repository/attendance_repository.dart';

class _Repo extends Fake implements AttendanceRepository {
  int sent = 0;
  bool denied = false;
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
        'sessions': <Map<String, dynamic>>[],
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
    sent++;
    return data;
  }
}

void main() {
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
      expect(cubit.state.error, 'Denied');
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
            child: PunchSlider(action: 'Punch In', onSlide: () => slides++),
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
