import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:school_erp_app/core/network/api_exception.dart';
import 'package:school_erp_app/core/session/auth_session_cubit.dart';
import 'package:school_erp_app/core/widgets/swipe_up_back_bar.dart';
import 'package:school_erp_app/features/leaves/data/leave_models.dart';
import 'package:school_erp_app/features/leaves/repository/leave_repository.dart';

class LeaveCalendarPage extends StatefulWidget {
  const LeaveCalendarPage({super.key});

  @override
  State<LeaveCalendarPage> createState() => _LeaveCalendarPageState();
}

class _LeaveCalendarPageState extends State<LeaveCalendarPage> {
  static const _weekDayCodes = ['SUN', 'MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT'];
  static const _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  late DateTime _monthStart;
  bool _loading = true;
  String? _error;
  LeaveCalendarData? _data;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _monthStart = DateTime.utc(now.year, now.month, 1);
    _load();
  }

  String get _monthParam =>
      '${_monthStart.year}-${_monthStart.month.toString().padLeft(2, '0')}';

  Future<void> _load() async {
    final session = context.read<AuthSessionCubit>().state.session;
    if (session == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await context.read<LeaveRepository>().fetchCalendar(session, _monthParam);
      if (!mounted) return;
      setState(() {
        _data = res;
        _loading = false;
      });
    } on ApiException catch (err) {
      if (!mounted) return;
      setState(() {
        _error = err.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load leave calendar.';
        _loading = false;
      });
    }
  }

  void _stepMonth(int delta) {
    setState(() {
      _monthStart = DateTime.utc(_monthStart.year, _monthStart.month + delta, 1);
    });
    _load();
  }

  void _goTodayMonth() {
    final now = DateTime.now();
    setState(() {
      _monthStart = DateTime.utc(now.year, now.month, 1);
    });
    _load();
  }

  void _openDayDetails({
    required String date,
    required bool isWeekend,
    required List<LeaveHoliday> holidays,
    required List<LeaveCalendarEntry> entries,
  }) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final colors = theme.colorScheme;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                date,
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              if (isWeekend)
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Chip(
                    avatar: Icon(Icons.nightlight_round, size: 16),
                    label: Text('Weekly Day Off'),
                  ),
                ),
              for (final h in holidays)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.flag_outlined, size: 18, color: Colors.amber.shade900),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Holiday: ${h.title}',
                          style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              if (entries.isEmpty && holidays.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'No approved leave on this date.',
                    style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                  ),
                )
              else
                for (final e in entries)
                  Card(
                    child: ListTile(
                      leading: Icon(Icons.person_outline, color: colors.primary),
                      title: Text(
                        e.applicantName,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text('${e.leaveTypeName} · ${e.durationLabel}'),
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final daysInMonth = DateTime.utc(_monthStart.year, _monthStart.month + 1, 0).day;
    final leadingBlanks = _monthStart.weekday % 7; // Sunday = 0
    final data = _data;
    final todayIso = DateTime.now().toIso8601String().substring(0, 10);

    final dayRecords = <({
      String date,
      bool weekend,
      List<LeaveHoliday> holidays,
      List<LeaveCalendarEntry> entries,
    })>[];

    if (data != null) {
      for (var day = 1; day <= daysInMonth; day++) {
        final dt = DateTime.utc(_monthStart.year, _monthStart.month, day);
        final iso = '$_monthParam-${day.toString().padLeft(2, '0')}';
        final code = _weekDayCodes[dt.weekday % 7];
        final weekend = data.weekendDays.contains(code);
        final holidays = data.holidays.where((h) => h.coversDate(iso)).toList(growable: false);
        final entries = (!weekend && holidays.isEmpty) || data.countWeekends
            ? data.entries.where((e) => e.coversDate(iso)).toList(growable: false)
            : const <LeaveCalendarEntry>[];
        dayRecords.add((date: iso, weekend: weekend, holidays: holidays, entries: entries));
      }
    }

    final daysWithLeaves = dayRecords.where((d) => d.entries.isNotEmpty).length;
    final totalEntries = dayRecords.fold<int>(0, (sum, d) => sum + d.entries.length);
    final holidayDays = dayRecords.where((d) => d.holidays.isNotEmpty).length;
    final employeesOnLeave = {
      for (final d in dayRecords)
        for (final e in d.entries) e.applicantId,
    }.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Leave Calendar'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Previous month',
                  onPressed: _loading ? null : () => _stepMonth(-1),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Text(
                    '${_monthNames[_monthStart.month - 1]} ${_monthStart.year}',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                TextButton(
                  onPressed: _loading ? null : _goTodayMonth,
                  child: const Text('Today'),
                ),
                IconButton(
                  tooltip: 'Next month',
                  onPressed: _loading ? null : () => _stepMonth(1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.error_outline, size: 36, color: colors.error),
                              const SizedBox(height: 8),
                              Text(_error!, textAlign: TextAlign.center),
                              const SizedBox(height: 12),
                              OutlinedButton(onPressed: _load, child: const Text('Retry')),
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _MiniStat(label: 'Leave Days', value: '$daysWithLeaves'),
                                _MiniStat(label: 'Entries', value: '$totalEntries'),
                                _MiniStat(label: 'Holiday Days', value: '$holidayDays'),
                                _MiniStat(label: 'People Off', value: '$employeesOnLeave'),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                for (final label in _weekDayCodes)
                                  Expanded(
                                    child: Center(
                                      child: Text(
                                        label,
                                        style: theme.textTheme.labelSmall?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          color: colors.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: leadingBlanks + dayRecords.length,
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 7,
                                mainAxisSpacing: 4,
                                crossAxisSpacing: 4,
                                childAspectRatio: 0.9,
                              ),
                              itemBuilder: (ctx, idx) {
                                if (idx < leadingBlanks) return const SizedBox.shrink();
                                final record = dayRecords[idx - leadingBlanks];
                                final dayNum = idx - leadingBlanks + 1;
                                final isToday = record.date == todayIso;
                                final bg = record.holidays.isNotEmpty
                                    ? Colors.amber.withValues(alpha: 0.16)
                                    : (record.weekend
                                        ? colors.surfaceContainerHighest.withValues(alpha: 0.55)
                                        : colors.surface);
                                return InkWell(
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: () => _openDayDetails(
                                    date: record.date,
                                    isWeekend: record.weekend,
                                    holidays: record.holidays,
                                    entries: record.entries,
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: bg,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: isToday
                                            ? colors.primary
                                            : colors.outlineVariant.withValues(alpha: 0.7),
                                        width: isToday ? 1.8 : 1,
                                      ),
                                    ),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          '$dayNum',
                                          style: theme.textTheme.labelMedium?.copyWith(
                                            fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
                                            color: isToday ? colors.primary : null,
                                          ),
                                        ),
                                        if (record.holidays.isNotEmpty)
                                          Icon(
                                            Icons.flag,
                                            size: 12,
                                            color: Colors.amber.shade900,
                                          )
                                        else if (record.entries.isNotEmpty)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                            decoration: BoxDecoration(
                                              color: colors.primary,
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              '${record.entries.length}',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                color: colors.onPrimary,
                                              ),
                                            ),
                                          )
                                        else if (record.weekend)
                                          Text(
                                            'Off',
                                            style: theme.textTheme.labelSmall?.copyWith(
                                              fontSize: 9,
                                              color: colors.onSurfaceVariant,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
          ),
        ],
      ),
      bottomNavigationBar: SwipeUpBackBar(onBack: () => Navigator.of(context).maybePop()),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colors.primaryContainer.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '$label: $value',
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: colors.primary),
      ),
    );
  }
}
