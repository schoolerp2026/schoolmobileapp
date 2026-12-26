import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:school_erp_app/core/network/api_exception.dart';
import 'package:school_erp_app/core/session/session.dart';
import 'package:school_erp_app/features/academics/data/academics_models.dart';
import 'package:school_erp_app/features/academics/repository/academics_repository.dart';
import 'package:school_erp_app/features/auth/data/user_profile.dart';

enum AcademicsTab {
  overview,
  timetable,
  homework,
  attendance,
  syllabus,
  lessons,
  exams,
  teachingMaterials,
}

class AcademicsState extends Equatable {
  const AcademicsState({
    this.activeTab = AcademicsTab.overview,
    this.academicYearId = '',
    this.loading = false,
    this.error = '',
    this.timetable,
    this.attendance,
    this.homework = const [],
    this.syllabus = const [],
    this.lessonPlans = const [],
    this.exams = const [],
  });

  final AcademicsTab activeTab;
  final String academicYearId;
  final bool loading;
  final String error;
  final MyTimetableData? timetable;
  final AttendanceOverviewData? attendance;
  final List<HomeworkItem> homework;
  final List<SyllabusItem> syllabus;
  final List<LessonPlanItem> lessonPlans;
  final List<ExamSummaryItem> exams;

  AcademicsState copyWith({
    AcademicsTab? activeTab,
    String? academicYearId,
    bool? loading,
    String? error,
    MyTimetableData? timetable,
    AttendanceOverviewData? attendance,
    List<HomeworkItem>? homework,
    List<SyllabusItem>? syllabus,
    List<LessonPlanItem>? lessonPlans,
    List<ExamSummaryItem>? exams,
  }) {
    return AcademicsState(
      activeTab: activeTab ?? this.activeTab,
      academicYearId: academicYearId ?? this.academicYearId,
      loading: loading ?? this.loading,
      error: error ?? this.error,
      timetable: timetable ?? this.timetable,
      attendance: attendance ?? this.attendance,
      homework: homework ?? this.homework,
      syllabus: syllabus ?? this.syllabus,
      lessonPlans: lessonPlans ?? this.lessonPlans,
      exams: exams ?? this.exams,
    );
  }

  @override
  List<Object?> get props => [
        activeTab,
        academicYearId,
        loading,
        error,
        timetable,
        attendance,
        homework,
        syllabus,
        lessonPlans,
        exams,
      ];
}

class AcademicsCubit extends Cubit<AcademicsState> {
  AcademicsCubit({
    required AcademicsRepository repository,
    required Session session,
    required UserProfile profile,
    AcademicsTab initialTab = AcademicsTab.overview,
  })  : this._internal(
          repository: repository,
          session: session,
          profile: profile,
          initialTab: initialTab,
        );

  AcademicsCubit._internal({
    required this._repository,
    required this._session,
    required UserProfile profile,
    AcademicsTab initialTab = AcademicsTab.overview,
  })  : _profile = profile,
        super(
          AcademicsState(
            activeTab: initialTab,
            academicYearId: profile.academicSession?.id ??
                profile.studentProfile?.academicYearId ??
                '',
          ),
        );

  final AcademicsRepository _repository;
  final Session _session;
  final UserProfile _profile;

  Future<void> selectTab(AcademicsTab tab) async {
    emit(state.copyWith(activeTab: tab, error: ''));
    await loadCurrentTab();
  }

  Future<void> selectAcademicYear(String yearId) async {
    if (yearId == state.academicYearId) return;
    emit(state.copyWith(academicYearId: yearId, error: ''));
    await loadCurrentTab();
  }

  Future<void> loadCurrentTab() async {
    emit(state.copyWith(loading: true, error: ''));
    try {
      final yearId = state.academicYearId.isEmpty ? null : state.academicYearId;
      switch (state.activeTab) {
        case AcademicsTab.overview:
        case AcademicsTab.timetable:
          final tt = await _repository.fetchMyTimetable(_session, academicYearId: yearId);
          final att = state.activeTab == AcademicsTab.overview
              ? await _safeFetchAttendance(yearId)
              : state.attendance;
          emit(
            state.copyWith(
              loading: false,
              timetable: tt,
              attendance: att,
              academicYearId: tt.academicYearId.isNotEmpty ? tt.academicYearId : state.academicYearId,
            ),
          );
        case AcademicsTab.attendance:
          final att = await _repository.fetchMyAttendance(_session, academicYearId: yearId);
          emit(
            state.copyWith(
              loading: false,
              attendance: att,
              academicYearId: att.academicYearId.isNotEmpty ? att.academicYearId : state.academicYearId,
            ),
          );
        case AcademicsTab.homework:
          final items = _profile.hasPermission('homework:read') || _profile.isStudent
              ? await _repository.fetchHomework(_session, academicYearId: yearId)
              : const <HomeworkItem>[];
          emit(state.copyWith(loading: false, homework: items));
        case AcademicsTab.syllabus:
          final items = _profile.hasPermission('syllabus:read') || _profile.isStudent
              ? await _repository.fetchSyllabus(_session, academicYearId: yearId)
              : const <SyllabusItem>[];
          emit(state.copyWith(loading: false, syllabus: items));
        case AcademicsTab.lessons:
          final items = _profile.hasPermission('lesson_planner:read') || _profile.isStudent
              ? await _repository.fetchLessonPlans(_session, academicYearId: yearId)
              : const <LessonPlanItem>[];
          emit(state.copyWith(loading: false, lessonPlans: items));
        case AcademicsTab.exams:
          final items = _profile.isStudent
              ? await _repository.fetchStudentExams(_session, academicYearId: yearId)
              : (_profile.hasPermission('exams:read')
                    ? await _repository.fetchTeacherExams(_session, academicYearId: yearId)
                    : const <ExamSummaryItem>[]);
          emit(state.copyWith(loading: false, exams: items));
        case AcademicsTab.teachingMaterials:
          emit(state.copyWith(loading: false));
      }
    } on ApiException catch (err) {
      emit(state.copyWith(loading: false, error: err.message));
    } catch (_) {
      emit(state.copyWith(loading: false, error: 'Unable to load academic data.'));
    }
  }

  Future<AttendanceOverviewData?> _safeFetchAttendance(String? yearId) async {
    try {
      return await _repository.fetchMyAttendance(_session, academicYearId: yearId);
    } catch (_) {
      return state.attendance;
    }
  }
}
