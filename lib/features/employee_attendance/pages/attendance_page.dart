import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:school_erp_app/app/routes.dart';
import 'package:school_erp_app/core/session/auth_session_cubit.dart';

import '../bloc/attendance_cubit.dart';
import '../data/attendance.dart';
import '../repository/attendance_repository.dart';

String duration(int minutes) => '${minutes ~/ 60}h ${minutes % 60}m';

class _AttendanceScope extends StatelessWidget {
  const _AttendanceScope(this.content);
  final Widget Function(BuildContext, Attendance) content;
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthSessionCubit>().state;
    if (auth.profile?.isEmployee != true || auth.session == null) {
      return const SizedBox.shrink();
    }
    return BlocProvider(
      key: ValueKey(auth.session),
      create: (_) =>
          AttendanceCubit(context.read<AttendanceRepository>(), auth.session!)
            ..load(),
      child: BlocConsumer<AttendanceCubit, AttendanceState>(
        listenWhen: (_, state) => state.punchError != null,
        listener: (context, state) {
          final colors = Theme.of(context).colorScheme;
          ScaffoldMessenger.of(context)
            ..removeCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                behavior: SnackBarBehavior.floating,
                width: MediaQuery.sizeOf(context).width.clamp(0.0, 408.0) - 32,
                duration: const Duration(seconds: 4),
                backgroundColor: colors.errorContainer,
                showCloseIcon: true,
                closeIconColor: colors.onErrorContainer,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                content: Row(
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 20,
                      color: colors.onErrorContainer,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        state.punchError!,
                        style: TextStyle(color: colors.onErrorContainer),
                      ),
                    ),
                  ],
                ),
              ),
            );
        },
        builder: (context, state) {
          final cubit = context.read<AttendanceCubit>();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (state.busy) const LinearProgressIndicator(),
              if (state.error != null)
                Card(
                  child: ListTile(
                    title: Text(state.error!),
                    trailing: IconButton(
                      tooltip: 'Refresh attendance',
                      onPressed: () => cubit.load(state.data?.month),
                      icon: const Icon(Icons.refresh),
                    ),
                  ),
                ),
              if (state.data != null)
                AbsorbPointer(
                  absorbing: state.busy,
                  child: content(context, state.data!),
                ),
            ],
          );
        },
      ),
    );
  }
}

class EmployeePunchCard extends StatelessWidget {
  const EmployeePunchCard({super.key});
  @override
  Widget build(BuildContext context) => _AttendanceScope((context, data) {
    final day = data.current;
    final working = day.openId != null;
    final colors = Theme.of(context).colorScheme;
    final action = working ? 'Punch Out' : 'Punch In';
    final cubit = context.read<AttendanceCubit>();
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.schedule, color: colors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'My Shift Today',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  onPressed: () => cubit.load(),
                  tooltip: 'Refresh shift',
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            Text(
              "${data.shift['shiftName']} · ${data.shift['shiftInTime']} – ${data.shift['shiftOutTime']}",
            ),
            const SizedBox(height: 8),
            Text(
              working
                  ? 'Working'
                  : day.sessions.isEmpty
                  ? 'Not Punched In'
                  : 'Shift Logged',
              style: TextStyle(
                color: colors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (day.holiday != null || day.status == 'WO')
              Text(
                day.holiday ?? (day.halfOff ? 'Half day off' : 'Weekly off'),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final entry in {
                  'In': day.sessions.isEmpty ? '—' : day.sessions.first['in'],
                  'Out': day.sessions.isEmpty
                      ? '—'
                      : day.sessions.last['out'] ?? '—',
                  'Worked': duration(day.minutes),
                }.entries)
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          entry.key,
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                        Text(
                          '${entry.value}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (data.enabled)
              PunchSlider(
                working: working,
                onSlide: () => cubit.slide((accuracy) async {
                  if (!context.mounted) return false;
                  return await showDialog<bool>(
                        context: context,
                        builder: (dialog) => AlertDialog(
                          icon: const Icon(Icons.location_on_outlined),
                          title: Text('Confirm $action'),
                          content: Text(
                            'GPS accuracy ±$accuracy m. Your location will be sent to verify attendance.${data.radius == null ? '' : ' Office radius ${data.radius} m.'}',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(dialog, false),
                              child: const Text('Cancel'),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(dialog, true),
                              child: Text(action),
                            ),
                          ],
                        ),
                      ) ??
                      false;
                }),
              )
            else
              const Text(
                'Mobile punching is disabled. Contact your school administrator.',
              ),
            TextButton(
              onPressed: () => context.push(AppRoutes.attendance),
              child: const Text('View Attendance'),
            ),
          ],
        ),
      ),
    );
  });
}

class PunchSlider extends StatefulWidget {
  const PunchSlider({required this.working, required this.onSlide, super.key});
  final bool working;
  final VoidCallback onSlide;
  @override
  State<PunchSlider> createState() => _PunchSliderState();
}

class _PunchSliderState extends State<PunchSlider> {
  double value = 0;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final label = widget.working ? 'Slide to Punch Out' : 'Slide to Punch In';
    return Semantics(
      label: label,
      button: true,
      onTap: widget.onSlide,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final distance = (constraints.maxWidth - 56).clamp(
            1.0,
            double.infinity,
          );
          return GestureDetector(
            onHorizontalDragStart: (d) => setState(() => value = 0),
            onHorizontalDragUpdate: (d) => setState(
              () => value = (value + d.delta.dx / distance).clamp(0, 1),
            ),
            onHorizontalDragCancel: () => setState(() => value = 0),
            onHorizontalDragEnd: (_) {
              final completed = value >= .85;
              setState(() => value = 0);
              if (completed) widget.onSlide();
            },
            child: Container(
              height: 56,
              decoration: BoxDecoration(
                color: widget.working ? colors.error : colors.primaryContainer,
                borderRadius: BorderRadius.circular(32),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Opacity(
                    opacity: 1 - value,
                    child: Text(
                      label,
                      style: TextStyle(
                        color: widget.working
                            ? colors.onError
                            : colors.onPrimaryContainer,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 4 + distance * value,
                    child: CircleAvatar(
                      radius: 24,
                      backgroundColor: widget.working
                          ? colors.onError
                          : colors.primary,
                      foregroundColor: widget.working
                          ? colors.error
                          : colors.onPrimary,
                      child: const Icon(Icons.keyboard_double_arrow_right),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class AttendancePage extends StatelessWidget {
  const AttendancePage({super.key});
  @override
  Widget build(BuildContext context) {
    final profile = context.watch<AuthSessionCubit>().state.profile;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('My Attendance')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: LinearGradient(
                  colors: [colors.primaryContainer, colors.secondaryContainer],
                ),
              ),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(child: Icon(Icons.person_outline)),
                title: Text(profile?.fullName ?? ''),
                subtitle: Text(profile?.employeeId ?? ''),
              ),
            ),
            const SizedBox(height: 14),
            _AttendanceScope(
              (context, data) => _Calendar(data, key: ValueKey(data.month)),
            ),
          ],
        ),
      ),
    );
  }
}

const labels = {
  'P': 'Present',
  'LATE': 'Late',
  'HD': 'Half day',
  'A': 'Absent',
  'POM': 'Open punch',
  'WO': 'Weekly off',
  'PL': 'Leave',
  'H': 'Holiday',
};

class _Calendar extends StatefulWidget {
  const _Calendar(this.data, {super.key});
  final Attendance data;
  @override
  State<_Calendar> createState() => _CalendarState();
}

class _CalendarState extends State<_Calendar> {
  late int selected = widget.data.month == widget.data.today.substring(0, 7)
      ? int.parse(widget.data.today.substring(8)) - 1
      : 0;
  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final first = DateTime.parse('${data.month}-01');
    final offset = first.weekday % 7;
    final day = data.days[selected];
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    Color tone(String status) => switch (status) {
      'P' => colors.primary,
      'A' => colors.error,
      'LATE' || 'POM' => colors.tertiary,
      'HD' || 'PL' => colors.secondary,
      _ => colors.onSurfaceVariant,
    };
    void move(int delta) {
      final month = DateTime(first.year, first.month + delta);
      context.read<AttendanceCubit>().load(
        month.toIso8601String().substring(0, 7),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Previous month',
              onPressed: first.year == 2000 && first.month == 1
                  ? null
                  : () => move(-1),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Center(
                child: Text(
                  MaterialLocalizations.of(context).formatMonthYear(first),
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Next month',
              onPressed: data.month == data.today.substring(0, 7)
                  ? null
                  : () => move(1),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        Row(
          children: [
            for (final s in ['P', 'HD', 'LATE', 'A'])
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Column(
                      children: [
                        Text(
                          '${data.days.where((d) => d.status == s || (s == 'P' && (d.status == 'LATE' || d.status == 'POM'))).length}',
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: tone(s),
                          ),
                        ),
                        Text(labels[s]!, style: theme.textTheme.labelSmall),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            for (final name in [
              'Sun',
              'Mon',
              'Tue',
              'Wed',
              'Thu',
              'Fri',
              'Sat',
            ])
              Expanded(
                child: Center(
                  child: Text(name, style: theme.textTheme.labelSmall),
                ),
              ),
          ],
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: offset + data.days.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisExtent: 62,
          ),
          itemBuilder: (_, i) {
            final index = i - offset;
            if (index < 0) return const SizedBox.shrink();
            final item = data.days[index];
            return InkWell(
              onTap: () => setState(() => selected = index),
              child: Container(
                margin: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: index == selected
                      ? Border.all(color: colors.primary, width: 2)
                      : null,
                  color: item.status.isEmpty
                      ? colors.surface
                      : tone(item.status).withValues(alpha: .1),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('${index + 1}'),
                    FittedBox(
                      child: Text(
                        item.status,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: tone(item.status),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            for (final e in labels.entries)
              Text(
                '${e.key} · ${e.value}',
                style: theme.textTheme.labelSmall?.copyWith(color: tone(e.key)),
              ),
          ],
        ),
        const SizedBox(height: 18),
        Card(
          child: Column(
            children: [
              ListTile(
                title: Text(
                  MaterialLocalizations.of(context)
                      .formatFullDate(DateTime.parse(day.date)),
                ),
                subtitle: Text(
                  [
                    labels[day.status] ?? 'No punches',
                    ?day.holiday,
                    if (day.halfOff) 'Half day off',
                  ].join(' · '),
                ),
              ),
              for (final session in day.sessions)
                ListTile(
                  leading: const Icon(Icons.schedule),
                  title: Text("${session['in']} – ${session['out'] ?? 'Open'}"),
                  trailing: Text(duration(session['minutes'] as int)),
                ),
              if (day.sessions.isNotEmpty)
                ListTile(
                  title: const Text('Worked'),
                  trailing: Text(duration(day.minutes)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
