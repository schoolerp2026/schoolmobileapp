import 'package:flutter/material.dart';
import 'package:school_erp_app/features/academics/data/academics_models.dart';
import 'package:school_erp_app/features/auth/data/user_profile.dart';

class TimetableTabView extends StatefulWidget {
  const TimetableTabView({
    super.key,
    required this.data,
    required this.isStudent,
  });

  final MyTimetableData? data;
  final bool isStudent;

  @override
  State<TimetableTabView> createState() => _TimetableTabViewState();
}

class _TimetableTabViewState extends State<TimetableTabView> {
  static const _days = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT'];
  late String _selectedDay =
      DateTime.now().weekday <= 6 ? _days[DateTime.now().weekday - 1] : 'MON';

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    if (data == null) {
      return const Center(child: Text('No timetable loaded yet.'));
    }

    final slotsById = {for (final s in data.slots) s.id: s};
    final dayEntries = data.entries
        .where((e) => e.dayOfWeek == _selectedDay)
        .toList(growable: false)
      ..sort(
        (a, b) => (slotsById[a.periodSlotId]?.periodNumber ?? 0)
            .compareTo(slotsById[b.periodSlotId]?.periodNumber ?? 0),
      );

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        if (data.scopeLabel.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              widget.isStudent
                  ? 'Class Schedule · ${data.scopeLabel}'
                  : 'My Schedule · ${data.scopeLabel}',
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final day in _days) ...[
                ChoiceChip(
                  label: Text(day),
                  selected: _selectedDay == day,
                  onSelected: (_) => setState(() => _selectedDay = day),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (dayEntries.isEmpty)
          Card(
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'No periods scheduled on $_selectedDay.',
                style: theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
            ),
          )
        else
          for (final entry in dayEntries) ...[
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: colors.outlineVariant),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: colors.primaryContainer,
                  foregroundColor: colors.onPrimaryContainer,
                  child: Text(
                    'P${slotsById[entry.periodSlotId]?.periodNumber ?? '-'}',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                  ),
                ),
                title: Text(
                  entry.subjectName.isEmpty ? 'Period' : entry.subjectName,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  [
                    if (slotsById[entry.periodSlotId] != null)
                      '${slotsById[entry.periodSlotId]!.startTime} - ${slotsById[entry.periodSlotId]!.endTime}',
                    if (widget.isStudent && entry.teacherName.isNotEmpty) entry.teacherName,
                    if (!widget.isStudent && entry.classLabel.isNotEmpty) entry.classLabel,
                    if (entry.roomName.isNotEmpty) entry.roomName,
                  ].join(' · '),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
      ],
    );
  }
}

class AttendanceTabView extends StatelessWidget {
  const AttendanceTabView({
    super.key,
    required this.profile,
    required this.data,
  });

  final UserProfile profile;
  final AttendanceOverviewData? data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final att = data;

    if (att == null) {
      return const Center(child: Text('No attendance data available.'));
    }

    if (profile.isStudent) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Card(
            color: colors.primaryContainer.withValues(alpha: 0.45),
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    att.classLabel.isEmpty ? 'My Attendance' : 'My Attendance · ${att.classLabel}',
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${att.percent.toStringAsFixed(1)}%',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    children: [
                      Text('Present: ${att.present}'),
                      Text('Absent: ${att.absent}'),
                      Text('Late: ${att.late}'),
                      Text('Total: ${att.total}'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (att.records.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text('No attendance records marked yet.', textAlign: TextAlign.center),
            )
          else
            for (final rec in att.records) ...[
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: colors.outlineVariant),
                ),
                child: ListTile(
                  title: Text(rec.date, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(
                    [rec.mode, rec.slot, if (rec.subjectName.isNotEmpty) rec.subjectName]
                        .where((s) => s.isNotEmpty)
                        .join(' · '),
                  ),
                  trailing: _StatusChip(rec.status),
                ),
              ),
              const SizedBox(height: 8),
            ],
        ],
      );
    }

    final classes = att.assignedClasses;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Text(
          'My Assigned Classes for Attendance (${classes.length})',
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          'Only classes assigned to your teacher profile are shown.',
          style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        if (classes.isEmpty)
          const Card(
            elevation: 0,
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'No classes assigned to you in this academic session.',
                textAlign: TextAlign.center,
              ),
            ),
          )
        else
          for (final cls in classes) ...[
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: colors.outlineVariant),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: colors.primaryContainer,
                  foregroundColor: colors.onPrimaryContainer,
                  child: const Icon(Icons.class_outlined, size: 18),
                ),
                title: Text(cls.label, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Assigned class register'),
              ),
            ),
            const SizedBox(height: 8),
          ],
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip(this.status);

  final String status;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final bg = switch (status) {
      'PRESENT' => colors.primaryContainer,
      'ABSENT' => colors.errorContainer,
      _ => colors.secondaryContainer,
    };
    final fg = switch (status) {
      'PRESENT' => colors.onPrimaryContainer,
      'ABSENT' => colors.onErrorContainer,
      _ => colors.onSecondaryContainer,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(status, style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}
