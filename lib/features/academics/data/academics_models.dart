import 'package:equatable/equatable.dart';

class AcademicYearOption extends Equatable {
  const AcademicYearOption({
    required this.id,
    required this.name,
    this.isCurrent = false,
  });

  factory AcademicYearOption.fromJson(Map<String, Object?> json) {
    return AcademicYearOption(
      id: _text(json['id']),
      name: _text(json['name']),
      isCurrent: json['isCurrent'] == true,
    );
  }

  final String id;
  final String name;
  final bool isCurrent;

  @override
  List<Object?> get props => [id, name, isCurrent];
}

class AcademicClassOption extends Equatable {
  const AcademicClassOption({
    required this.id,
    required this.name,
    this.section = '',
    this.locationId = '',
  });

  factory AcademicClassOption.fromJson(Map<String, Object?> json) {
    return AcademicClassOption(
      id: _text(json['id']),
      name: _text(json['name']),
      section: _text(json['section']),
      locationId: _text(json['locationId']),
    );
  }

  final String id;
  final String name;
  final String section;
  final String locationId;

  String get label => section.isEmpty ? name : '$name - $section';

  @override
  List<Object?> get props => [id, name, section, locationId];
}

class TimetableEntryItem extends Equatable {
  const TimetableEntryItem({
    required this.id,
    required this.dayOfWeek,
    required this.periodSlotId,
    this.classLabel = '',
    this.subjectName = '',
    this.teacherName = '',
    this.roomName = '',
    this.roomCode = '',
  });

  factory TimetableEntryItem.fromJson(Map<String, Object?> json) {
    return TimetableEntryItem(
      id: _text(json['id']),
      dayOfWeek: _text(json['dayOfWeek']),
      periodSlotId: _text(json['periodSlotId']),
      classLabel: _text(json['classLabel']),
      subjectName: _text(json['subjectName']),
      teacherName: _text(json['teacherName']),
      roomName: _text(json['roomName']),
      roomCode: _text(json['roomCode']),
    );
  }

  final String id;
  final String dayOfWeek;
  final String periodSlotId;
  final String classLabel;
  final String subjectName;
  final String teacherName;
  final String roomName;
  final String roomCode;

  @override
  List<Object?> get props => [id, dayOfWeek, periodSlotId, classLabel, subjectName];
}

class TimetablePeriodSlotItem extends Equatable {
  const TimetablePeriodSlotItem({
    required this.id,
    required this.periodNumber,
    required this.name,
    required this.startTime,
    required this.endTime,
    this.slotType = 'TEACHING',
  });

  factory TimetablePeriodSlotItem.fromJson(Map<String, Object?> json) {
    return TimetablePeriodSlotItem(
      id: _text(json['id']),
      periodNumber: (json['periodNumber'] as num?)?.toInt() ?? 0,
      name: _text(json['name']),
      startTime: _text(json['startTime']),
      endTime: _text(json['endTime']),
      slotType: _text(json['slotType']),
    );
  }

  final String id;
  final int periodNumber;
  final String name;
  final String startTime;
  final String endTime;
  final String slotType;

  @override
  List<Object?> get props => [id, periodNumber, name, startTime, endTime];
}

class MyTimetableData extends Equatable {
  const MyTimetableData({
    this.viewerRole = '',
    this.academicYears = const [],
    this.academicYearId = '',
    this.scopeLabel = '',
    this.slots = const [],
    this.entries = const [],
  });

  factory MyTimetableData.fromJson(Map<String, Object?> json) {
    final rawYears = json['academicYears'];
    final years = rawYears is List<Object?>
        ? [for (final y in rawYears) if (y is Map<String, Object?>) AcademicYearOption.fromJson(y)]
        : const <AcademicYearOption>[];
    final setting = _map(json['setting']);
    final rawSlots = setting['periodSlots'];
    final slots = rawSlots is List<Object?>
        ? [for (final s in rawSlots) if (s is Map<String, Object?>) TimetablePeriodSlotItem.fromJson(s)]
        : const <TimetablePeriodSlotItem>[];
    final rawEntries = json['entries'];
    final entries = rawEntries is List<Object?>
        ? [for (final e in rawEntries) if (e is Map<String, Object?>) TimetableEntryItem.fromJson(e)]
        : const <TimetableEntryItem>[];

    final schoolClass = _map(json['schoolClass']);
    final teacher = _map(json['teacher']);
    final scopeLabel = schoolClass.isNotEmpty
        ? [schoolClass['name'], schoolClass['section']].where((v) => v != null && v.toString().isNotEmpty).join(' - ')
        : _text(teacher['name']);

    return MyTimetableData(
      viewerRole: _text(json['viewerRole']),
      academicYears: years,
      academicYearId: _text(json['academicYearId']),
      scopeLabel: scopeLabel,
      slots: slots,
      entries: entries,
    );
  }

  final String viewerRole;
  final List<AcademicYearOption> academicYears;
  final String academicYearId;
  final String scopeLabel;
  final List<TimetablePeriodSlotItem> slots;
  final List<TimetableEntryItem> entries;

  @override
  List<Object?> get props => [viewerRole, academicYearId, scopeLabel, slots, entries];
}

class StudentAttendanceRecordItem extends Equatable {
  const StudentAttendanceRecordItem({
    required this.id,
    required this.date,
    required this.status,
    this.mode = '',
    this.slot = '',
    this.subjectName = '',
  });

  factory StudentAttendanceRecordItem.fromJson(Map<String, Object?> json) {
    return StudentAttendanceRecordItem(
      id: _text(json['id']),
      date: _text(json['date']),
      status: _text(json['status']),
      mode: _text(json['mode']),
      slot: _text(json['slot']),
      subjectName: _text(json['subjectName']),
    );
  }

  final String id;
  final String date;
  final String status;
  final String mode;
  final String slot;
  final String subjectName;

  @override
  List<Object?> get props => [id, date, status, slot];
}

class AttendanceOverviewData extends Equatable {
  const AttendanceOverviewData({
    this.viewerRole = '',
    this.years = const [],
    this.academicYearId = '',
    this.classLabel = '',
    this.total = 0,
    this.present = 0,
    this.absent = 0,
    this.late = 0,
    this.percent = 0,
    this.records = const [],
    this.assignedClasses = const [],
  });

  factory AttendanceOverviewData.fromJson(Map<String, Object?> json) {
    final rawYears = json['years'];
    final years = rawYears is List<Object?>
        ? [for (final y in rawYears) if (y is Map<String, Object?>) AcademicYearOption.fromJson(y)]
        : const <AcademicYearOption>[];
    final studentClass = _map(json['studentClass']);
    final summary = _map(json['summary']);
    final rawRecords = json['records'];
    final records = rawRecords is List<Object?>
        ? [for (final r in rawRecords) if (r is Map<String, Object?>) StudentAttendanceRecordItem.fromJson(r)]
        : const <StudentAttendanceRecordItem>[];
    final rawClasses = json['assignedClasses'];
    final assignedClasses = rawClasses is List<Object?>
        ? [for (final c in rawClasses) if (c is Map<String, Object?>) AcademicClassOption.fromJson(c)]
        : const <AcademicClassOption>[];

    final classLabel = studentClass.isNotEmpty
        ? [studentClass['name'], studentClass['section']].where((v) => v != null && v.toString().isNotEmpty).join(' - ')
        : '';

    return AttendanceOverviewData(
      viewerRole: _text(json['viewerRole']),
      years: years,
      academicYearId: _text(json['academicYearId']),
      classLabel: classLabel,
      total: (summary['total'] as num?)?.toInt() ?? 0,
      present: (summary['present'] as num?)?.toInt() ?? 0,
      absent: (summary['absent'] as num?)?.toInt() ?? 0,
      late: (summary['late'] as num?)?.toInt() ?? 0,
      percent: (summary['percent'] as num?)?.toDouble() ?? 0,
      records: records,
      assignedClasses: assignedClasses,
    );
  }

  final String viewerRole;
  final List<AcademicYearOption> years;
  final String academicYearId;
  final String classLabel;
  final int total;
  final int present;
  final int absent;
  final int late;
  final double percent;
  final List<StudentAttendanceRecordItem> records;
  final List<AcademicClassOption> assignedClasses;

  @override
  List<Object?> get props => [viewerRole, academicYearId, classLabel, total, present, absent, records];
}

class HomeworkItem extends Equatable {
  const HomeworkItem({
    required this.id,
    required this.title,
    this.subjectName = '',
    this.className = '',
    this.sectionLabels = const [],
    this.dueDate = '',
    this.status = '',
    this.recipientStatus = '',
    this.maxPoints = 0,
    this.assignedCount = 0,
    this.submittedCount = 0,
  });

  factory HomeworkItem.fromJson(Map<String, Object?> json) {
    final rawSections = json['sections'];
    final sections = rawSections is List<Object?>
        ? [
            for (final s in rawSections)
              if (s is Map<String, Object?> && _text(s['section']).isNotEmpty) _text(s['section']),
          ]
        : const <String>[];
    final progress = _map(json['progress']);

    return HomeworkItem(
      id: _text(json['id']),
      title: _text(json['title']),
      subjectName: _text(json['subjectName']),
      className: _text(json['className']),
      sectionLabels: sections,
      dueDate: _text(json['dueDate']),
      status: _text(json['status']),
      recipientStatus: _text(json['recipientStatus']),
      maxPoints: (json['maxPoints'] as num?)?.toInt() ?? 0,
      assignedCount: (progress['assigned'] as num?)?.toInt() ?? 0,
      submittedCount: (progress['submitted'] as num?)?.toInt() ?? 0,
    );
  }

  final String id;
  final String title;
  final String subjectName;
  final String className;
  final List<String> sectionLabels;
  final String dueDate;
  final String status;
  final String recipientStatus;
  final int maxPoints;
  final int assignedCount;
  final int submittedCount;

  String get classLabel =>
      sectionLabels.isEmpty ? className : '$className (${sectionLabels.join(', ')})';

  @override
  List<Object?> get props => [id, title, subjectName, dueDate, status, recipientStatus];
}

class SyllabusItem extends Equatable {
  const SyllabusItem({
    required this.id,
    required this.title,
    this.classLabel = '',
    this.subjectName = '',
    this.term = '',
    this.status = '',
    this.completionPct = 0,
    this.completedTopics = 0,
    this.topicCount = 0,
  });

  factory SyllabusItem.fromJson(Map<String, Object?> json) {
    final metrics = _map(json['metrics']);
    return SyllabusItem(
      id: _text(json['id']),
      title: _text(json['title']),
      classLabel: _text(json['classLabel']),
      subjectName: _text(json['subjectName']),
      term: _text(json['term']),
      status: _text(json['status']),
      completionPct: (metrics['completionPct'] as num?)?.toInt() ?? 0,
      completedTopics: (metrics['completedTopics'] as num?)?.toInt() ?? 0,
      topicCount: (metrics['topicCount'] as num?)?.toInt() ?? 0,
    );
  }

  final String id;
  final String title;
  final String classLabel;
  final String subjectName;
  final String term;
  final String status;
  final int completionPct;
  final int completedTopics;
  final int topicCount;

  @override
  List<Object?> get props => [id, title, classLabel, subjectName, status, completionPct];
}

class LessonPlanItem extends Equatable {
  const LessonPlanItem({
    required this.id,
    required this.title,
    this.lessonDate = '',
    this.classLabel = '',
    this.subjectName = '',
    this.lessonType = '',
    this.status = '',
    this.periodLabel = '',
    this.teacherName = '',
  });

  factory LessonPlanItem.fromJson(Map<String, Object?> json) {
    return LessonPlanItem(
      id: _text(json['id']),
      title: _text(json['title']),
      lessonDate: _text(json['lessonDate']),
      classLabel: _text(json['classLabel']),
      subjectName: _text(json['subjectName']),
      lessonType: _text(json['lessonType']),
      status: _text(json['status']),
      periodLabel: _text(json['periodLabel']),
      teacherName: _text(json['teacherName']),
    );
  }

  final String id;
  final String title;
  final String lessonDate;
  final String classLabel;
  final String subjectName;
  final String lessonType;
  final String status;
  final String periodLabel;
  final String teacherName;

  @override
  List<Object?> get props => [id, title, lessonDate, classLabel, subjectName, status];
}

class ExamSummaryItem extends Equatable {
  const ExamSummaryItem({
    required this.id,
    required this.name,
    this.type = '',
    this.subject = '',
    this.classLabel = '',
    this.examDate = '',
    this.status = '',
    this.maxMarks,
    this.passMarks,
    this.score,
    this.absent = false,
    this.published = false,
  });

  factory ExamSummaryItem.fromStudentJson(Map<String, Object?> json) {
    return ExamSummaryItem(
      id: _text(json['id']),
      name: _text(json['name']),
      type: _text(json['type']),
      subject: _text(json['subject']),
      examDate: _text(json['examDate']),
      maxMarks: (json['maxMarks'] as num?)?.toDouble(),
      passMarks: (json['passMarks'] as num?)?.toDouble(),
      score: (json['score'] as num?)?.toDouble(),
      absent: json['absent'] == true,
      published: json['published'] == true,
    );
  }

  factory ExamSummaryItem.fromStaffJson(Map<String, Object?> json, {String classLabel = ''}) {
    return ExamSummaryItem(
      id: _text(json['id']),
      name: _text(json['name']),
      type: _text(json['type']),
      classLabel: classLabel,
      examDate: _text(json['startDate']),
      status: _text(json['displayStatus']).isNotEmpty
          ? _text(json['displayStatus'])
          : _text(json['status']),
      published: json['publishedAt'] != null,
    );
  }

  final String id;
  final String name;
  final String type;
  final String subject;
  final String classLabel;
  final String examDate;
  final String status;
  final double? maxMarks;
  final double? passMarks;
  final double? score;
  final bool absent;
  final bool published;

  @override
  List<Object?> get props => [id, name, subject, classLabel, examDate, status, score, published];
}

Map<String, Object?> _map(Object? value) =>
    value is Map<String, Object?> ? value : const {};

String _text(Object? value) => value?.toString() ?? '';
