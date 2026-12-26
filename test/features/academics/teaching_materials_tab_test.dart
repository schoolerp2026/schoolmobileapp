import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:school_erp_app/core/session/auth_session_cubit.dart';
import 'package:school_erp_app/core/session/session.dart';
import 'package:school_erp_app/features/academics/data/teaching_material_models.dart';
import 'package:school_erp_app/features/academics/repository/teaching_materials_repository.dart';
import 'package:school_erp_app/features/academics/services/material_file_picker.dart';
import 'package:school_erp_app/features/academics/widgets/teaching_materials_tab.dart';
import 'package:school_erp_app/features/auth/data/user_profile.dart';
import 'package:school_erp_app/features/auth/repository/auth_repository.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockTeachingMaterialsRepository extends Mock implements TeachingMaterialsRepository {}

class _MockMaterialFileService extends Mock implements MaterialFileService {}

void main() {
  const session = Session(accessToken: 'token', refreshToken: 'refresh');

  const studentProfile = UserProfile(
    userId: 'student-1',
    firstName: 'Ananya',
    lastName: 'Chatterjee',
    email: 'ananya@subvid.edu.in',
    userType: 'STUDENT',
    schoolName: 'Subhasgram Vidyalaya',
    permissions: ['homework:read', 'teaching_materials:read'],
  );

  const teacherProfile = UserProfile(
    userId: 'teacher-1',
    firstName: 'Demo',
    lastName: 'Teacher',
    email: 'teacher.sch0021@educript.local',
    userType: 'STAFF',
    schoolName: 'Subhasgram Vidyalaya',
    employeeId: 'TCH-01',
    designation: 'Teacher',
    permissions: [
      'teaching_materials:read',
      'teaching_materials:upload',
      'teaching_materials:update',
      'teaching_materials:delete',
    ],
  );

  Widget wrapTab({
    required UserProfile profile,
    required TeachingMaterialsRepository repo,
    MaterialFileService? fileService,
  }) {
    final authRepo = _MockAuthRepository();
    final authCubit = AuthSessionCubit(authRepo);
    authCubit.signedIn(session, profile);

    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<TeachingMaterialsRepository>.value(value: repo),
        BlocProvider.value(value: authCubit),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: TeachingMaterialsTabView(
            profile: profile,
            repository: repo,
            fileService: fileService,
          ),
        ),
      ),
    );
  }

  testWidgets('student auto-drills to their own class and section materials without upload controls', (
    tester,
  ) async {
    final repo = _MockTeachingMaterialsRepository();
    final fileService = _MockMaterialFileService();

    when(() => repo.browse(session, className: '', sectionName: '', academicYearId: '', folderId: '', subjectId: '', search: ''))
        .thenAnswer(
      (_) async => const TeachingMaterialsBrowseData(
        level: 'ROOT',
        folders: [TeachingMaterialFolderItem(id: 'class:Class 4', kind: 'CLASS', name: 'Class 4')],
        context: TeachingMaterialDriveContext(isStudent: true),
      ),
    );
    when(() => repo.browse(session, className: 'Class 4', sectionName: '', academicYearId: '', subjectId: ''))
        .thenAnswer(
      (_) async => const TeachingMaterialsBrowseData(
        level: 'CLASS',
        folders: [
          TeachingMaterialFolderItem(
            id: 'section:Class 4:A',
            kind: 'SECTION',
            name: 'Section A',
            className: 'Class 4',
            sectionName: 'A',
          ),
        ],
        context: TeachingMaterialDriveContext(isStudent: true),
      ),
    );
    when(() => repo.browse(session, className: 'Class 4', sectionName: 'A', academicYearId: '', subjectId: ''))
        .thenAnswer(
      (_) async => const TeachingMaterialsBrowseData(
        level: 'SECTION',
        folders: [
          TeachingMaterialFolderItem(
            id: 'year:y1',
            kind: 'YEAR',
            name: '2026-27 (Active)',
            classId: 'c4-a',
            className: 'Class 4',
            sectionName: 'A',
            academicYearId: 'y1',
            isCurrent: true,
          ),
        ],
        context: TeachingMaterialDriveContext(isStudent: true),
      ),
    );
    when(() => repo.browse(session, className: 'Class 4', sectionName: 'A', academicYearId: 'y1', subjectId: ''))
        .thenAnswer(
      (_) async => const TeachingMaterialsBrowseData(
        level: 'YEAR',
        locationContext: TeachingMaterialLocationContext(
          classId: 'c4-a',
          className: 'Class 4',
          sectionName: 'A',
          academicYearId: 'y1',
          academicYearName: '2026-27',
        ),
        files: [
          TeachingMaterialFileItem(
            id: 'mat-1',
            title: 'Robotics Period 4 Worksheet.pdf',
            classId: 'c4-a',
            className: 'Class 4',
            sectionName: 'A',
            subjectId: 'sub-rob',
            subjectName: 'Robotics',
            originalFilename: 'Robotics Period 4 Worksheet.pdf',
            mimeType: 'application/pdf',
            fileSize: 20480,
            uploadedByName: 'Demo Teacher',
          ),
        ],
        context: TeachingMaterialDriveContext(
          isStudent: true,
          canUpload: false,
          subjects: [TeachingMaterialSubjectOption(id: 'sub-rob', name: 'Robotics')],
        ),
      ),
    );
    when(() => repo.getFileUrl(session, 'mat-1', download: true)).thenAnswer(
      (_) async => const TeachingMaterialAccessUrl(
        id: 'mat-1',
        title: 'Robotics Period 4 Worksheet.pdf',
        originalFilename: 'Robotics Period 4 Worksheet.pdf',
        mimeType: 'application/pdf',
        url: 'https://example.com/signed.pdf',
      ),
    );
    when(() => fileService.openExternalUrl('https://example.com/signed.pdf'))
        .thenAnswer((_) async => true);

    await tester.pumpWidget(
      wrapTab(profile: studentProfile, repo: repo, fileService: fileService),
    );
    await tester.pumpAndSettle();

    expect(find.text('Your Class & Section Materials'), findsOneWidget);
    expect(find.text('Robotics Period 4 Worksheet.pdf'), findsOneWidget);
    expect(find.text('Shared by Demo Teacher'), findsOneWidget);
    expect(find.text('Upload Material'), findsNothing);
    expect(find.text('New Folder'), findsNothing);

    await tester.tap(find.text('Download'));
    await tester.pumpAndSettle();
    verify(() => fileService.openExternalUrl('https://example.com/signed.pdf')).called(1);
  });

  testWidgets('teacher sees their assigned period classes and uploads material with period subject', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repo = _MockTeachingMaterialsRepository();
    final fileService = _MockMaterialFileService();

    const yearCtx = TeachingMaterialDriveContext(
      teacherRestricted: true,
      canUpload: true,
      subjects: [TeachingMaterialSubjectOption(id: 'sub-rob', name: 'Robotics')],
      assignedPeriods: [
        TeachingMaterialPeriodOption(
          id: 'tt-1',
          schoolClassId: 'c4-a',
          className: 'Class 4',
          sectionName: 'A',
          academicYearId: 'y1',
          subjectId: 'sub-rob',
          subjectName: 'Robotics',
          dayOfWeek: 'WED',
          periodName: 'Period 4',
          startTime: '10:45',
          endTime: '11:30',
        ),
      ],
    );

    when(() => repo.browse(session, className: '', sectionName: '', academicYearId: '', folderId: '', subjectId: '', search: ''))
        .thenAnswer(
      (_) async => const TeachingMaterialsBrowseData(
        level: 'ROOT',
        folders: [TeachingMaterialFolderItem(id: 'class:Class 4', kind: 'CLASS', name: 'Class 4')],
        context: yearCtx,
      ),
    );
    when(() => repo.browse(session, className: 'Class 4', sectionName: '', academicYearId: '', folderId: '', subjectId: '', search: ''))
        .thenAnswer(
      (_) async => const TeachingMaterialsBrowseData(
        level: 'CLASS',
        folders: [
          TeachingMaterialFolderItem(
            id: 'section:Class 4:A',
            kind: 'SECTION',
            name: 'Section A',
            className: 'Class 4',
            sectionName: 'A',
          ),
        ],
        context: yearCtx,
      ),
    );
    when(() => repo.browse(session, className: 'Class 4', sectionName: 'A', academicYearId: '', folderId: '', subjectId: '', search: ''))
        .thenAnswer(
      (_) async => const TeachingMaterialsBrowseData(
        level: 'SECTION',
        folders: [
          TeachingMaterialFolderItem(
            id: 'year:y1',
            kind: 'YEAR',
            name: '2026-27 (Active)',
            classId: 'c4-a',
            className: 'Class 4',
            sectionName: 'A',
            academicYearId: 'y1',
          ),
        ],
        context: yearCtx,
      ),
    );
    when(() => repo.browse(session, className: 'Class 4', sectionName: 'A', academicYearId: 'y1', folderId: '', subjectId: '', search: ''))
        .thenAnswer(
      (_) async => const TeachingMaterialsBrowseData(
        level: 'YEAR',
        locationContext: TeachingMaterialLocationContext(
          classId: 'c4-a',
          className: 'Class 4',
          sectionName: 'A',
          academicYearId: 'y1',
          academicYearName: '2026-27',
        ),
        files: [
          TeachingMaterialFileItem(
            id: 'mat-own',
            title: 'My Robotics Deck.pdf',
            classId: 'c4-a',
            className: 'Class 4',
            sectionName: 'A',
            subjectName: 'Robotics',
            uploadedByName: 'Demo Teacher',
            canDelete: true,
          ),
        ],
        context: yearCtx,
      ),
    );

    final picked = PickedMaterialFile(
      name: 'notes.pdf',
      bytes: Uint8List.fromList([1, 2, 3]),
      size: 3,
    );
    when(() => fileService.pickFiles()).thenAnswer((_) async => [picked]);
    when(
      () => repo.uploadMaterials(
        session,
        classId: 'c4-a',
        academicYearId: 'y1',
        folderId: null,
        subjectId: 'sub-rob',
        title: '',
        description: '',
        visibility: 'PRIVATE',
        files: [picked],
      ),
    ).thenAnswer((_) async {});

    await tester.pumpWidget(
      wrapTab(profile: teacherProfile, repo: repo, fileService: fileService),
    );
    await tester.pumpAndSettle();

    expect(find.text('My Created Materials · Assigned Periods'), findsOneWidget);
    await tester.tap(find.text('Class 4'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Section A'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2026-27 (Active)'));
    await tester.pumpAndSettle();

    expect(find.text('My Robotics Deck.pdf'), findsOneWidget);

    await tester.tap(find.text('Upload Material'));
    await tester.pumpAndSettle();

    // Select assigned period -> automatically populates Robotics subject
    await tester.tap(find.text('Assigned Period (Auto-selects Subject)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('WED · Period 4 (10:45–11:30) · Robotics').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Choose Files (PDF, Image, Word, Excel)'));
    await tester.pumpAndSettle();

    final uploadButtons = find.text('Upload Material');
    await tester.tap(uploadButtons.last);
    await tester.pumpAndSettle();

    verify(
      () => repo.uploadMaterials(
        session,
        classId: 'c4-a',
        academicYearId: 'y1',
        folderId: null,
        subjectId: 'sub-rob',
        title: '',
        description: '',
        visibility: 'PRIVATE',
        files: [picked],
      ),
    ).called(1);
  });
}
