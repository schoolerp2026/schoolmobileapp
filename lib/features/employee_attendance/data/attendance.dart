typedef Json = Map<String, dynamic>;

class AttendanceDay {
  AttendanceDay(Json data)
    : date = data['date'] as String,
      status = data['status'] as String,
      holiday = data['holiday'] as String?,
      halfOff = data['weekOff'] == 'half',
      sessions = (data['sessions'] as List).cast<Json>();
  final String date, status;
  final String? holiday;
  final bool halfOff;
  final List<Json> sessions;
  String? get openId => sessions.isEmpty || sessions.last['out'] != null
      ? null
      : sessions.last['id'] as String;
  int get minutes =>
      sessions.fold<int>(0, (sum, s) => sum + (s['minutes'] as int));
}

class Attendance {
  Attendance(Json data)
    : today = data['today'] as String,
      month = data['month'] as String,
      enabled = data['enabled'] == true,
      shift = data['shift'] as Json,
      radius = data['radius'] as int?,
      days = (data['days'] as List)
          .cast<Json>()
          .map(AttendanceDay.new)
          .toList();
  final String today, month;
  final Json shift;
  final int? radius;
  final bool enabled;
  final List<AttendanceDay> days;
  AttendanceDay get current => days.firstWhere((d) => d.date == today);
}
