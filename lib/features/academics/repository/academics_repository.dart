import 'package:school_erp_app/core/network/api_client.dart';
import 'package:school_erp_app/core/session/session.dart';
import 'package:school_erp_app/features/academics/data/academics_models.dart';

class AcademicsRepository {
  AcademicsRepository(this._api);

  final ApiClient _api;

  Future<MyTimetableData> fetchMyTimetable(
    Session session, {
    String? academicYearId,
  }) async {
    final data = await _api.get(
      'timetable/my',
      session: session,
      queryParameters: {
        if (academicYearId != null && academicYearId.isNotEmpty)
          'academicYearId': academicYearId,
      },
    );
    return MyTimetableData.fromJson(_asMap(data));
  }

  Future<AttendanceOverviewData> fetchMyAttendance(
    Session session, {
    String? academicYearId,
  }) async {
    final data = await _api.get(
      'attendance/my',
      session: session,
      queryParameters: {
        if (academicYearId != null && academicYearId.isNotEmpty)
          'academicYearId': academicYearId,
      },
    );
    return AttendanceOverviewData.fromJson(_asMap(data));
  }

  Future<List<HomeworkItem>> fetchHomework(
    Session session, {
    String? academicYearId,
    String status = 'NOT_GRADED',
  }) async {
    var yearId = academicYearId;
    if (yearId == null || yearId.isEmpty) {
      final options = _asMap(await _api.get('homework/options', session: session));
      yearId = options['currentYearId']?.toString();
    }
    if (yearId == null || yearId.isEmpty) return const [];

    final res = _asMap(
      await _api.get(
        'homework',
        session: session,
        queryParameters: {
          'academicYearId': yearId,
          'status': status,
          'limit': '30',
        },
      ),
    );
    final raw = res['data'] is List<Object?> ? res['data'] : res['items'];
    if (raw is! List<Object?>) return const [];
    return [
      for (final row in raw)
        if (row is Map<String, Object?>) HomeworkItem.fromJson(row),
    ];
  }

  Future<List<SyllabusItem>> fetchSyllabus(
    Session session, {
    String? academicYearId,
  }) async {
    final res = _asMap(
      await _api.get(
        'syllabus',
        session: session,
        queryParameters: {
          if (academicYearId != null && academicYearId.isNotEmpty)
            'academicYearId': academicYearId,
        },
      ),
    );
    final raw = res['items'] is List<Object?> ? res['items'] : res['data'];
    if (raw is! List<Object?>) return const [];
    return [
      for (final row in raw)
        if (row is Map<String, Object?>) SyllabusItem.fromJson(row),
    ];
  }

  Future<List<LessonPlanItem>> fetchLessonPlans(
    Session session, {
    String? academicYearId,
    String? month,
  }) async {
    final now = DateTime.now();
    final currentMonth = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final res = _asMap(
      await _api.get(
        'lesson-planner',
        session: session,
        queryParameters: {
          if (academicYearId != null && academicYearId.isNotEmpty)
            'academicYearId': academicYearId,
          'month': (month != null && month.isNotEmpty) ? month : currentMonth,
        },
      ),
    );
    final raw = res['items'] is List<Object?> ? res['items'] : res['data'];
    if (raw is! List<Object?>) return const [];
    return [
      for (final row in raw)
        if (row is Map<String, Object?>) LessonPlanItem.fromJson(row),
    ];
  }

  Future<List<ExamSummaryItem>> fetchStudentExams(
    Session session, {
    String? academicYearId,
  }) async {
    final res = _asMap(
      await _api.get(
        'exams/my-results',
        session: session,
        queryParameters: {
          if (academicYearId != null && academicYearId.isNotEmpty)
            'academicYearId': academicYearId,
          'limit': '40',
        },
      ),
    );
    final raw = res['data'];
    if (raw is! List<Object?>) return const [];
    return [
      for (final row in raw)
        if (row is Map<String, Object?>) ExamSummaryItem.fromStudentJson(row),
    ];
  }

  Future<List<ExamSummaryItem>> fetchTeacherExams(
    Session session, {
    String? academicYearId,
  }) async {
    final options = _asMap(
      await _api.get(
        'exams/options',
        session: session,
        queryParameters: {
          if (academicYearId != null && academicYearId.isNotEmpty)
            'academicYearId': academicYearId,
        },
      ),
    );
    final yearId = academicYearId?.isNotEmpty == true
        ? academicYearId!
        : (options['academicYearId']?.toString() ?? '');
    final locationId = options['locationId']?.toString() ?? '';
    final rawClasses = options['classes'];
    if (yearId.isEmpty || locationId.isEmpty || rawClasses is! List<Object?>) {
      return const [];
    }

    final exams = <ExamSummaryItem>[];
    for (final cls in rawClasses.take(6)) {
      if (cls is! Map<String, Object?>) continue;
      final classId = cls['id']?.toString() ?? '';
      if (classId.isEmpty) continue;
      final classLabel = [cls['name'], cls['section']]
          .where((v) => v != null && v.toString().isNotEmpty)
          .join(' - ');
      final res = _asMap(
        await _api.get(
          'exams',
          session: session,
          queryParameters: {
            'academicYearId': yearId,
            'locationId': locationId,
            'classId': classId,
            'limit': '20',
          },
        ),
      );
      final rawList = res['data'];
      if (rawList is List<Object?>) {
        for (final row in rawList) {
          if (row is Map<String, Object?>) {
            exams.add(ExamSummaryItem.fromStaffJson(row, classLabel: classLabel));
          }
        }
      }
    }
    return exams;
  }

  static Map<String, Object?> _asMap(Object? value) =>
      value is Map<String, Object?> ? value : const {};
}
