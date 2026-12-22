import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:school_erp_app/core/session/auth_session_cubit.dart';
import 'package:school_erp_app/core/session/session.dart';
import 'package:school_erp_app/features/academics/data/academics_models.dart';
import 'package:school_erp_app/features/academics/pages/academics_page.dart';
import 'package:school_erp_app/features/academics/repository/academics_repository.dart';
import 'package:school_erp_app/features/auth/data/user_profile.dart';
import 'package:school_erp_app/features/auth/repository/auth_repository.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockAcademicsRepository extends Mock implements AcademicsRepository {}

void main() {
  const session = Session(accessToken: 'tok', refreshToken: 'ref');

  setUpAll(() {
    registerFallbackValue(session);
  });

  test('UserProfile.fromJson parses academicSession, teacherProfile, and studentProfile', () {
    final student = UserProfile.fromJson(const {
      'user': {'id': 'u-1', 'firstName': 'Aarav', 'lastName': 'Sharma', 'email': 'a@s.in', 'userType': 'STUDENT'},
      'school': {'name': 'Subhasgram Vidyalaya', 'code': 'SCH0021'},
      'academicSession': {'id': 'yr-1', 'name': '2026-27', 'isCurrent': true},
      'studentProfile': {
        'id': 'sp-1',
        'admissionNo': 'ADM-2026-001',
        'rollNumber': '01',
        'classId': 'cls-9a',
        'className': 'Class 9',
        'section': 'A',
        'academicYearId': 'yr-1',
        'academicYearName': '2026-27',
        'electiveSubjectIds': ['sub-cs'],
      },
      'permissions': ['homework:read', 'exams:read'],
    });

    expect(student.isStudent, isTrue);
    expect(student.academicSession?.name, '2026-27');
    expect(student.studentProfile?.classLabel, 'Class 9 - A');
    expect(student.studentProfile?.electiveSubjectIds, ['sub-cs']);

    final teacher = UserProfile.fromJson(const {
      'user': {'id': 'u-2', 'firstName': 'Demo', 'lastName': 'Teacher', 'email': 't@s.in', 'userType': 'STAFF'},
      'school': {'name': 'Subhasgram Vidyalaya', 'code': 'SCH0021'},
      'academicSession': {'id': 'yr-1', 'name': '2026-27', 'isCurrent': true},
      'teacherProfile': {
        'id': 'tp-1',
        'employeeId': 'TCH-01',
        'designation': 'Senior Teacher',
        'assignedClasses': [
          {'id': 'cls-9a', 'name': 'Class 9', 'section': 'A', 'isClassTeacher': true},
        ],
        'assignedSubjects': [
          {'id': 'sub-math', 'name': 'Mathematics'},
        ],
      },
      'permissions': ['timetable:read', 'exams:read'],
    });

    expect(teacher.isTeacher, isTrue);
    expect(teacher.teacherProfile?.assignedClasses.single.label, 'Class 9 - A');
    expect(teacher.teacherProfile?.assignedSubjects.single.name, 'Mathematics');
  });

  testWidgets('student sees only their own academic session, class/section, attendance, and results', (
    tester,
  ) async {
    final authRepo = _MockAuthRepository();
    final repo = _MockAcademicsRepository();
    final authCubit = AuthSessionCubit(authRepo);

    const studentProfile = UserProfile(
      userId: 'u-stu',
      firstName: 'Aarav',
      lastName: 'Sharma',
      email: 'aarav@subvid.edu.in',
      userType: 'STUDENT',
      schoolName: 'Subhasgram Vidyalaya',
      academicSession: AcademicSessionSummary(id: 'yr-1', name: '2026-27'),
      studentProfile: StudentAcademicSummary(
        id: 'sp-1',
        admissionNo: 'ADM-2026-001',
        rollNumber: '01',
        classId: 'cls-9a',
        className: 'Class 9',
        section: 'A',
        academicYearId: 'yr-1',
        academicYearName: '2026-27',
      ),
      permissions: ['homework:read', 'syllabus:read', 'lesson_planner:read', 'exams:read'],
    );
    authCubit.signedIn(session, studentProfile);

    when(() => repo.fetchMyTimetable(any(), academicYearId: any(named: 'academicYearId')))
        .thenAnswer(
      (_) async => const MyTimetableData(
        viewerRole: 'STUDENT',
        academicYears: [AcademicYearOption(id: 'yr-1', name: '2026-27', isCurrent: true)],
        academicYearId: 'yr-1',
        scopeLabel: 'Class 9 - A',
      ),
    );
    when(() => repo.fetchMyAttendance(any(), academicYearId: any(named: 'academicYearId')))
        .thenAnswer(
      (_) async => const AttendanceOverviewData(
        viewerRole: 'STUDENT',
        academicYearId: 'yr-1',
        classLabel: 'Class 9 - A',
        total: 20,
        present: 19,
        absent: 1,
        percent: 95.0,
      ),
    );
    when(() => repo.fetchStudentExams(any(), academicYearId: any(named: 'academicYearId')))
        .thenAnswer(
      (_) async => const [
        ExamSummaryItem(
          id: 'ex-1',
          name: 'Mid Term',
          subject: 'Mathematics',
          maxMarks: 100,
          score: 92,
          published: true,
        ),
      ],
    );

    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<AcademicsRepository>.value(value: repo),
          BlocProvider.value(value: authCubit),
        ],
        child: const MaterialApp(home: AcademicsPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Session 2026-27'), findsOneWidget);
    expect(find.text('Class 9 - A'), findsOneWidget);
    expect(find.text('Roll 01 · ADM-2026-001'), findsOneWidget);
    expect(find.text('My Attendance (95.0%)'), findsOneWidget);

    final myResultsChip = find.text('My Results').last;
    await tester.ensureVisible(myResultsChip);
    await tester.pumpAndSettle();
    await tester.tap(myResultsChip);
    await tester.pumpAndSettle();
    expect(find.text('Mid Term · Mathematics'), findsOneWidget);
    expect(find.text('92.0 / 100.0'), findsOneWidget);
    verifyNever(() => repo.fetchTeacherExams(any(), academicYearId: any(named: 'academicYearId')));
  });

  testWidgets('teacher sees only their assigned classes, subjects, and personal timetable', (
    tester,
  ) async {
    final authRepo = _MockAuthRepository();
    final repo = _MockAcademicsRepository();
    final authCubit = AuthSessionCubit(authRepo);

    const teacherProfile = UserProfile(
      userId: 'u-tch',
      firstName: 'Demo',
      lastName: 'Teacher',
      email: 'teacher@educript.local',
      userType: 'STAFF',
      schoolName: 'Subhasgram Vidyalaya',
      designation: 'Senior Teacher',
      academicSession: AcademicSessionSummary(id: 'yr-1', name: '2026-27'),
      teacherProfile: TeacherAcademicSummary(
        id: 'tp-1',
        employeeId: 'TCH-01',
        designation: 'Senior Teacher',
        assignedClasses: [
          AssignedClassSummary(id: 'cls-9a', name: 'Class 9', section: 'A', isClassTeacher: true),
        ],
        assignedSubjects: [
          AssignedSubjectSummary(id: 'sub-math', name: 'Mathematics'),
        ],
      ),
      permissions: ['timetable:read', 'attendance:read', 'homework:read', 'exams:read'],
    );
    authCubit.signedIn(session, teacherProfile);

    when(() => repo.fetchMyTimetable(any(), academicYearId: any(named: 'academicYearId')))
        .thenAnswer(
      (_) async => const MyTimetableData(
        viewerRole: 'TEACHER',
        academicYears: [AcademicYearOption(id: 'yr-1', name: '2026-27', isCurrent: true)],
        academicYearId: 'yr-1',
        scopeLabel: 'Demo Teacher',
      ),
    );
    when(() => repo.fetchMyAttendance(any(), academicYearId: any(named: 'academicYearId')))
        .thenAnswer(
      (_) async => const AttendanceOverviewData(
        viewerRole: 'TEACHER',
        academicYearId: 'yr-1',
        assignedClasses: [AcademicClassOption(id: 'cls-9a', name: 'Class 9', section: 'A')],
      ),
    );

    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<AcademicsRepository>.value(value: repo),
          BlocProvider.value(value: authCubit),
        ],
        child: const MaterialApp(home: AcademicsPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('My Teaching Scope'), findsOneWidget);
    expect(find.text('Class 9 - A · Class Teacher'), findsOneWidget);
    expect(find.text('Mathematics'), findsOneWidget);
    expect(find.text('Class 10 - B'), findsNothing);
  });
}
