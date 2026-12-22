import 'package:geolocator/geolocator.dart';
import 'package:school_erp_app/core/network/api_client.dart';
import 'package:school_erp_app/core/session/session.dart';

import '../data/attendance.dart';

class AttendanceRepository {
  AttendanceRepository(this.api);
  final ApiClient api;
  Future<Attendance> fetch(Session session, String? month) async => Attendance(
    await api.get(
      'employee-attendance/me',
      session: session,
      queryParameters: month == null ? null : {'month': month},
    ) as Json,
  );

  Future<Position> locate() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw StateError('Turn on location services and try again.');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission != LocationPermission.always &&
        permission != LocationPermission.whileInUse) {
      throw StateError('Allow location access in app settings to punch.');
    }
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
  }

  Future<Attendance> punch(
    Session session,
    Attendance data,
    Position position,
  ) async {
    final open = data.current.openId;
    return Attendance(
      await api.post(
        'employee-attendance/punch',
        session: session,
        body: {
          'day': data.today,
          'type': open == null ? 'in' : 'out',
          'sessionId': open,
          'latitude': position.latitude,
          'longitude': position.longitude,
        },
      ) as Json,
    );
  }
}
