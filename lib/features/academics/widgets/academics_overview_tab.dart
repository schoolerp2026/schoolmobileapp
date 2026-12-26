import 'package:flutter/material.dart';
import 'package:school_erp_app/features/academics/bloc/academics_cubit.dart';
import 'package:school_erp_app/features/academics/data/academics_models.dart';
import 'package:school_erp_app/features/auth/data/user_profile.dart';

class AcademicsOverviewTab extends StatelessWidget {
  const AcademicsOverviewTab({
    super.key,
    required this.profile,
    required this.state,
    required this.onSelectTab,
  });

  final UserProfile profile;
  final AcademicsState state;
  final ValueChanged<AcademicsTab> onSelectTab;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final sessionName = _resolveSessionName();
    final tt = state.timetable;
    final att = state.attendance;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Card(
          color: colors.primaryContainer.withValues(alpha: 0.45),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: colors.primary.withValues(alpha: 0.25)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.calendar_today_outlined, size: 18, color: colors.primary),
                    const SizedBox(width: 8),
                    Text(
                      'Academic Session',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    if (sessionName.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: colors.primary,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          sessionName,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.onPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                if (profile.isStudent) ...[
                  Text(
                    profile.studentProfile?.classLabel.isNotEmpty == true
                        ? profile.studentProfile!.classLabel
                        : (att?.classLabel.isNotEmpty == true ? att!.classLabel : 'Assigned Class'),
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _studentMetaLine(profile.studentProfile),
                    style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ] else if (profile.isTeacher) ...[
                  Text(
                    'My Teaching Scope',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Showing only your assigned classes, subjects, and schedule.',
                    style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ] else ...[
                  Text(
                    profile.schoolName.isEmpty ? 'School Academics' : profile.schoolName,
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Academic session workspace',
                    style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (profile.isStudent && att != null && att.total > 0) ...[
          _QuickMetricCard(
            icon: Icons.how_to_reg_outlined,
            title: 'My Attendance (${att.percent.toStringAsFixed(1)}%)',
            subtitle: '${att.present} Present · ${att.absent} Absent · ${att.total} Total',
            onTap: () => onSelectTab(AcademicsTab.attendance),
          ),
          const SizedBox(height: 12),
        ],
        if (profile.isTeacher) ...[
          _TeacherAssignmentsCard(teacher: profile.teacherProfile!),
          const SizedBox(height: 12),
        ],
        if (tt != null) ...[
          _TodaySchedulePreview(
            tt: tt,
            isStudent: profile.isStudent,
            onViewAll: () => onSelectTab(AcademicsTab.timetable),
          ),
          const SizedBox(height: 12),
        ],
        Text(
          'Academic Sections',
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _HubShortcutChip(
              icon: Icons.schedule_outlined,
              label: 'Timetable',
              onTap: () => onSelectTab(AcademicsTab.timetable),
            ),
            if (profile.isStudent || profile.hasPermission('attendance:read'))
              _HubShortcutChip(
                icon: Icons.how_to_reg_outlined,
                label: 'Attendance',
                onTap: () => onSelectTab(AcademicsTab.attendance),
              ),
            if (profile.isStudent || profile.hasPermission('homework:read'))
              _HubShortcutChip(
                icon: Icons.assignment_outlined,
                label: 'Homework',
                onTap: () => onSelectTab(AcademicsTab.homework),
              ),
            if (profile.isStudent || profile.hasPermission('syllabus:read'))
              _HubShortcutChip(
                icon: Icons.menu_book_outlined,
                label: 'Syllabus',
                onTap: () => onSelectTab(AcademicsTab.syllabus),
              ),
            if (profile.isStudent || profile.hasPermission('lesson_planner:read'))
              _HubShortcutChip(
                icon: Icons.edit_calendar_outlined,
                label: 'Lesson Plans',
                onTap: () => onSelectTab(AcademicsTab.lessons),
              ),
            if (profile.isStudent || profile.hasPermission('exams:read'))
              _HubShortcutChip(
                icon: Icons.grading_outlined,
                label: profile.isStudent ? 'My Results' : 'Exams',
                onTap: () => onSelectTab(AcademicsTab.exams),
              ),
            if (profile.isStudent || profile.hasPermission('teaching_materials:read'))
              _HubShortcutChip(
                icon: Icons.folder_copy_outlined,
                label: 'Teaching Materials',
                onTap: () => onSelectTab(AcademicsTab.teachingMaterials),
              ),
          ],
        ),
      ],
    );
  }

  String _resolveSessionName() {
    if (state.timetable != null) {
      for (final y in state.timetable!.academicYears) {
        if (y.id == state.academicYearId) return y.name;
      }
    }
    return profile.academicSession?.name ??
        profile.studentProfile?.academicYearName ??
        'Active';
  }

  String _studentMetaLine(StudentAcademicSummary? student) {
    if (student == null) return 'Your personal class & section view';
    final parts = <String>[
      if (student.rollNumber.isNotEmpty) 'Roll ${student.rollNumber}',
      if (student.admissionNo.isNotEmpty) student.admissionNo,
      if (student.electiveSubjectIds.isNotEmpty)
        '${student.electiveSubjectIds.length} electives',
    ];
    return parts.isEmpty ? 'Your personal class & section view' : parts.join(' · ');
  }
}

class _TeacherAssignmentsCard extends StatelessWidget {
  const _TeacherAssignmentsCard({required this.teacher});

  final TeacherAcademicSummary teacher;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'My Classes (${teacher.assignedClasses.length})',
              style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            if (teacher.assignedClasses.isEmpty)
              Text(
                'No classes assigned in this session yet.',
                style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final cls in teacher.assignedClasses)
                    Chip(
                      avatar: cls.isClassTeacher
                          ? Icon(Icons.star, size: 16, color: colors.primary)
                          : null,
                      label: Text(
                        cls.isClassTeacher ? '${cls.label} · Class Teacher' : cls.label,
                      ),
                    ),
                ],
              ),
            const SizedBox(height: 12),
            Text(
              'My Subjects (${teacher.assignedSubjects.length})',
              style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            if (teacher.assignedSubjects.isEmpty)
              Text(
                'No subjects assigned in this session yet.',
                style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final sub in teacher.assignedSubjects)
                    Chip(label: Text(sub.name)),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _TodaySchedulePreview extends StatelessWidget {
  const _TodaySchedulePreview({
    required this.tt,
    required this.isStudent,
    required this.onViewAll,
  });

  final MyTimetableData tt;
  final bool isStudent;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    const weekdayCodes = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
    final todayCode = weekdayCodes[DateTime.now().weekday - 1];
    final slotsById = {for (final s in tt.slots) s.id: s};
    final todayEntries = tt.entries
        .where((e) => e.dayOfWeek == todayCode)
        .toList(growable: false)
      ..sort((a, b) =>
          (slotsById[a.periodSlotId]?.periodNumber ?? 0)
              .compareTo(slotsById[b.periodSlotId]?.periodNumber ?? 0));

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  "Today's Schedule ($todayCode)",
                  style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                TextButton(onPressed: onViewAll, child: const Text('Full week')),
              ],
            ),
            if (todayEntries.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  'No scheduled classes for $todayCode.',
                  style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                ),
              )
            else
              for (final entry in todayEntries.take(4)) ...[
                const Divider(height: 14),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: colors.primaryContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        slotsById[entry.periodSlotId]?.startTime ?? 'Period',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onPrimaryContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.subjectName.isEmpty ? 'Period' : entry.subjectName,
                            style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            isStudent
                                ? (entry.teacherName.isEmpty ? entry.roomName : entry.teacherName)
                                : entry.classLabel,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
          ],
        ),
      ),
    );
  }
}

class _QuickMetricCard extends StatelessWidget {
  const _QuickMetricCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: colors.primaryContainer,
          foregroundColor: colors.onPrimaryContainer,
          child: Icon(icon),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

class _HubShortcutChip extends StatelessWidget {
  const _HubShortcutChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(icon, size: 18),
      label: Text(label),
      onPressed: onTap,
    );
  }
}
