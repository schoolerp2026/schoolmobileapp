import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:school_erp_app/core/session/auth_session_cubit.dart';
import 'package:school_erp_app/core/widgets/swipe_up_back_bar.dart';
import 'package:school_erp_app/features/academics/bloc/academics_cubit.dart';
import 'package:school_erp_app/features/academics/repository/academics_repository.dart';
import 'package:school_erp_app/features/academics/widgets/academics_curriculum_tabs.dart';
import 'package:school_erp_app/features/academics/widgets/academics_overview_tab.dart';
import 'package:school_erp_app/features/academics/widgets/academics_schedule_tabs.dart';
import 'package:school_erp_app/features/academics/widgets/teaching_materials_tab.dart';
import 'package:school_erp_app/features/auth/data/user_profile.dart';

class AcademicsPage extends StatelessWidget {
  const AcademicsPage({super.key, this.initialTab = AcademicsTab.overview});

  final AcademicsTab initialTab;

  static AcademicsTab parseTab(String? raw) {
    return switch (raw) {
      'timetable' => AcademicsTab.timetable,
      'homework' => AcademicsTab.homework,
      'attendance' => AcademicsTab.attendance,
      'syllabus' => AcademicsTab.syllabus,
      'lesson-planner' || 'lessons' => AcademicsTab.lessons,
      'exams' => AcademicsTab.exams,
      'teaching-materials' => AcademicsTab.teachingMaterials,
      _ => AcademicsTab.overview,
    };
  }

  @override
  Widget build(BuildContext context) {
    final session = context.select((AuthSessionCubit c) => c.state.session);
    final profile = context.select((AuthSessionCubit c) => c.state.profile);

    if (session == null || profile == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return BlocProvider(
      create: (context) => AcademicsCubit(
        repository: context.read<AcademicsRepository>(),
        session: session,
        profile: profile,
        initialTab: initialTab,
      )..loadCurrentTab(),
      child: _AcademicsView(profile: profile),
    );
  }
}

class _AcademicsView extends StatelessWidget {
  const _AcademicsView({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return BlocBuilder<AcademicsCubit, AcademicsState>(
      builder: (context, state) {
        final cubit = context.read<AcademicsCubit>();
        final tabs = _visibleTabs(profile);

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Academics'),
                if (profile.academicSession != null)
                  Text(
                    'Session ${profile.academicSession!.name}',
                    style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
                  ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Refresh',
                onPressed: state.loading ? null : cubit.loadCurrentTab,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          body: Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Row(
                  children: [
                    for (final item in tabs) ...[
                      ChoiceChip(
                        avatar: Icon(item.icon, size: 16),
                        label: Text(item.label),
                        selected: state.activeTab == item.tab,
                        onSelected: (_) => cubit.selectTab(item.tab),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: state.loading
                    ? const Center(child: CircularProgressIndicator())
                    : state.error.isNotEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.error_outline, size: 36, color: colors.error),
                                  const SizedBox(height: 8),
                                  Text(state.error, textAlign: TextAlign.center),
                                  const SizedBox(height: 12),
                                  OutlinedButton(
                                    onPressed: cubit.loadCurrentTab,
                                    child: const Text('Retry'),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: cubit.loadCurrentTab,
                            child: _buildBody(context, state, cubit),
                          ),
              ),
            ],
          ),
          bottomNavigationBar: SwipeUpBackBar(
            onBack: () => Navigator.of(context).maybePop(),
          ),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, AcademicsState state, AcademicsCubit cubit) {
    return switch (state.activeTab) {
      AcademicsTab.overview => AcademicsOverviewTab(
          profile: profile,
          state: state,
          onSelectTab: cubit.selectTab,
        ),
      AcademicsTab.timetable => TimetableTabView(
          data: state.timetable,
          isStudent: profile.isStudent,
        ),
      AcademicsTab.attendance => AttendanceTabView(
          profile: profile,
          data: state.attendance,
        ),
      AcademicsTab.homework => HomeworkTabView(
          items: state.homework,
          isStudent: profile.isStudent,
        ),
      AcademicsTab.syllabus => SyllabusTabView(
          items: state.syllabus,
          isStudent: profile.isStudent,
        ),
      AcademicsTab.lessons => LessonPlansTabView(
          items: state.lessonPlans,
          isStudent: profile.isStudent,
        ),
      AcademicsTab.exams => ExamsTabView(
          items: state.exams,
          isStudent: profile.isStudent,
        ),
      AcademicsTab.teachingMaterials => TeachingMaterialsTabView(profile: profile),
    };
  }

  List<_TabConfig> _visibleTabs(UserProfile profile) {
    return [
      const _TabConfig(AcademicsTab.overview, 'Session', Icons.school_outlined),
      if (profile.isStudent || profile.hasPermission('timetable:read'))
        const _TabConfig(AcademicsTab.timetable, 'Timetable', Icons.schedule_outlined),
      if (profile.isStudent || profile.hasPermission('attendance:read'))
        const _TabConfig(AcademicsTab.attendance, 'Attendance', Icons.how_to_reg_outlined),
      if (profile.isStudent || profile.hasPermission('homework:read'))
        const _TabConfig(AcademicsTab.homework, 'Homework', Icons.assignment_outlined),
      if (profile.isStudent || profile.hasPermission('syllabus:read'))
        const _TabConfig(AcademicsTab.syllabus, 'Syllabus', Icons.menu_book_outlined),
      if (profile.isStudent || profile.hasPermission('lesson_planner:read'))
        const _TabConfig(AcademicsTab.lessons, 'Lesson Plans', Icons.edit_calendar_outlined),
      if (profile.isStudent || profile.hasPermission('exams:read'))
        _TabConfig(
          AcademicsTab.exams,
          profile.isStudent ? 'My Results' : 'Exams',
          Icons.grading_outlined,
        ),
      if (profile.isStudent || profile.hasPermission('teaching_materials:read'))
        const _TabConfig(
          AcademicsTab.teachingMaterials,
          'Teaching Materials',
          Icons.folder_copy_outlined,
        ),
    ];
  }
}

class _TabConfig {
  const _TabConfig(this.tab, this.label, this.icon);

  final AcademicsTab tab;
  final String label;
  final IconData icon;
}
