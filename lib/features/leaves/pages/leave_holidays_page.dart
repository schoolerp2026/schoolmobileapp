import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:school_erp_app/core/network/api_exception.dart';
import 'package:school_erp_app/core/session/auth_session_cubit.dart';
import 'package:school_erp_app/core/widgets/swipe_up_back_bar.dart';
import 'package:school_erp_app/features/leaves/data/leave_models.dart';
import 'package:school_erp_app/features/leaves/repository/leave_repository.dart';

class LeaveHolidaysPage extends StatefulWidget {
  const LeaveHolidaysPage({super.key});

  @override
  State<LeaveHolidaysPage> createState() => _LeaveHolidaysPageState();
}

class _LeaveHolidaysPageState extends State<LeaveHolidaysPage> {
  bool _loading = true;
  bool _busy = false;
  String? _error;
  List<LeaveHoliday> _holidays = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final session = context.read<AuthSessionCubit>().state.session;
    if (session == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = await context.read<LeaveRepository>().fetchHolidays(session);
      if (!mounted) return;
      setState(() {
        _holidays = rows;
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
        _error = 'Unable to load school holidays.';
        _loading = false;
      });
    }
  }

  Future<void> _openHolidaySheet({LeaveHoliday? existing}) async {
    final session = context.read<AuthSessionCubit>().state.session;
    if (session == null) return;

    final today = DateTime.now().toIso8601String().substring(0, 10);
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    String startDate = existing?.startDate ?? today;
    String endDate = existing?.endDate ?? today;
    bool isActive = existing?.isActive ?? true;
    bool saving = false;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (modalCtx, setModalState) {
          Future<void> pickDate(bool isStart) async {
            final initial = DateTime.tryParse(isStart ? startDate : endDate) ?? DateTime.now();
            final picked = await showDatePicker(
              context: modalCtx,
              initialDate: initial,
              firstDate: DateTime(2020),
              lastDate: DateTime(2099),
            );
            if (picked == null) return;
            final iso = picked.toIso8601String().substring(0, 10);
            setModalState(() {
              if (isStart) {
                startDate = iso;
                if (endDate.compareTo(startDate) < 0) endDate = startDate;
              } else {
                endDate = iso;
              }
            });
          }

          return Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              8,
              16,
              MediaQuery.viewInsetsOf(modalCtx).bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  existing == null ? 'Add School Holiday' : 'Edit School Holiday',
                  style: Theme.of(modalCtx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  enabled: !saving,
                  decoration: const InputDecoration(
                    labelText: 'Holiday Name',
                    hintText: 'e.g. Winter Break',
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: saving ? null : () => pickDate(true),
                        icon: const Icon(Icons.calendar_today, size: 16),
                        label: Text('Start: $startDate'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: saving ? null : () => pickDate(false),
                        icon: const Icon(Icons.event, size: 16),
                        label: Text('End: $endDate'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active holiday'),
                  value: isActive,
                  onChanged: saving ? null : (v) => setModalState(() => isActive = v),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (titleCtrl.text.trim().isEmpty) return;
                          setModalState(() => saving = true);
                          try {
                            await context.read<LeaveRepository>().saveHoliday(
                                  session,
                                  holidayId: existing?.id,
                                  title: titleCtrl.text.trim(),
                                  startDate: startDate,
                                  endDate: endDate,
                                  isActive: isActive,
                                );
                            if (modalCtx.mounted) Navigator.of(modalCtx).pop(true);
                          } on ApiException catch (err) {
                            setModalState(() => saving = false);
                            if (modalCtx.mounted) {
                              ScaffoldMessenger.of(modalCtx).showSnackBar(
                                SnackBar(content: Text(err.message)),
                              );
                            }
                          }
                        },
                  child: Text(saving ? 'Saving...' : 'Save Holiday'),
                ),
              ],
            ),
          );
        },
      ),
    );
    titleCtrl.dispose();
    if (saved == true) {
      await _load();
    }
  }

  Future<void> _deleteHoliday(LeaveHoliday holiday) async {
    final session = context.read<AuthSessionCubit>().state.session;
    if (session == null || _busy) return;
    final repo = context.read<LeaveRepository>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete holiday?'),
        content: Text('Remove "${holiday.title}" from the school calendar?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    try {
      await repo.deleteHoliday(session, holiday.id);
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Holiday removed.')),
      );
      await _load();
    } on ApiException catch (err) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(err.message)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final profile = context.select((AuthSessionCubit c) => c.state.profile);
    final isStudent = profile?.isStudent ?? false;
    final canManage = !isStudent && (profile?.hasPermission('leaves:holidays') ?? false);

    return Scaffold(
      appBar: AppBar(
        title: Text('School Holidays (${_holidays.length})'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              onPressed: _busy ? null : () => _openHolidaySheet(),
              icon: const Icon(Icons.add),
              label: const Text('Add Holiday'),
            )
          : null,
      body: _loading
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
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    children: [
                      if (isStudent) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: colors.primaryContainer.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.celebration_outlined, size: 18, color: colors.primary),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Official School Holidays — decided by your school for students and staff.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colors.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (_holidays.isEmpty)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(28),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.celebration_outlined,
                                  size: 40,
                                  color: colors.onSurfaceVariant,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'No school holidays declared yet',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        for (final holiday in _holidays)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Card(
                              margin: EdgeInsets.zero,
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    CircleAvatar(
                                      backgroundColor: Colors.amber.withValues(alpha: 0.18),
                                      foregroundColor: Colors.amber.shade900,
                                      child: const Icon(Icons.flag_outlined, size: 20),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            holiday.title,
                                            style: theme.textTheme.titleSmall?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            holiday.dateRangeLabel,
                                            style: theme.textTheme.bodySmall?.copyWith(
                                              color: colors.onSurfaceVariant,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Wrap(
                                            spacing: 6,
                                            children: [
                                              _TagPill(
                                                label:
                                                    '${holiday.daysCount} day${holiday.daysCount == 1 ? '' : 's'}',
                                                background: colors.primaryContainer,
                                                foreground: colors.primary,
                                              ),
                                              if (canManage)
                                                _TagPill(
                                                  label: holiday.isActive ? 'Active' : 'Inactive',
                                                  background: holiday.isActive
                                                      ? Colors.green.withValues(alpha: 0.14)
                                                      : colors.surfaceContainerHighest,
                                                  foreground: holiday.isActive
                                                      ? Colors.green.shade800
                                                      : colors.onSurfaceVariant,
                                                ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (canManage) ...[
                                      IconButton(
                                        tooltip: 'Edit holiday',
                                        icon: const Icon(Icons.edit_outlined, size: 20),
                                        onPressed: _busy
                                            ? null
                                            : () => _openHolidaySheet(existing: holiday),
                                      ),
                                      IconButton(
                                        tooltip: 'Delete holiday',
                                        icon: Icon(
                                          Icons.delete_outline,
                                          size: 20,
                                          color: colors.error,
                                        ),
                                        onPressed:
                                            _busy ? null : () => _deleteHoliday(holiday),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                    ],
                  ),
                ),
      bottomNavigationBar: SwipeUpBackBar(onBack: () => Navigator.of(context).maybePop()),
    );
  }
}

class _TagPill extends StatelessWidget {
  const _TagPill({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: foreground),
      ),
    );
  }
}
