import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:school_erp_app/core/network/api_exception.dart';
import 'package:school_erp_app/core/session/auth_session_cubit.dart';
import 'package:school_erp_app/core/widgets/swipe_up_back_bar.dart';
import 'package:school_erp_app/features/leaves/data/leave_models.dart';
import 'package:school_erp_app/features/leaves/repository/leave_repository.dart';

class LeaveBalancePage extends StatefulWidget {
  const LeaveBalancePage({super.key});

  @override
  State<LeaveBalancePage> createState() => _LeaveBalancePageState();
}

class _LeaveBalancePageState extends State<LeaveBalancePage> {
  bool _loading = true;
  String? _error;
  bool _viewTeam = false;
  String _selectedYearId = '';
  String _search = '';
  final _searchCtrl = TextEditingController();

  ApplicantBalanceData? _selfData;
  LeaveBalancesPageData? _teamData;

  @override
  void initState() {
    super.initState();
    final profile = context.read<AuthSessionCubit>().state.profile;
    _viewTeam = profile?.hasPermission('leaves:balances') == true;
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final sessionState = context.read<AuthSessionCubit>().state;
    final session = sessionState.session;
    final profile = sessionState.profile;
    if (session == null || profile == null) return;

    if (profile.isStudent) {
      setState(() {
        _loading = false;
        _error = 'Students do not have leave quotas or paid leave balances.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final repo = context.read<LeaveRepository>();
      if (_viewTeam && profile.hasPermission('leaves:balances')) {
        final data = await repo.fetchStaffBalances(
          session,
          academicYearId: _selectedYearId.isEmpty ? null : _selectedYearId,
          search: _search,
        );
        if (!mounted) return;
        setState(() {
          _teamData = data;
          _selectedYearId = data.academicYearId;
          _loading = false;
        });
      } else {
        final data = await repo.fetchSelfBalance(
          session,
          profile.userId,
          academicYearId: _selectedYearId.isEmpty ? null : _selectedYearId,
        );
        if (!mounted) return;
        setState(() {
          _selfData = data;
          if (_selectedYearId.isEmpty && data.academicYearId.isNotEmpty) {
            _selectedYearId = data.academicYearId;
          }
          _loading = false;
        });
      }
    } on ApiException catch (err) {
      if (!mounted) return;
      setState(() {
        _error = err.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load leave balance.';
        _loading = false;
      });
    }
  }

  Future<void> _openAdjustSheet(StaffBalanceRow staff, LeaveBalanceItem balance) async {
    final session = context.read<AuthSessionCubit>().state.session;
    if (session == null || _selectedYearId.isEmpty) return;

    final totalCtrl = TextEditingController(text: _fmt(balance.annualLimit));
    final usedCtrl = TextEditingController(text: _fmt(balance.usedDays));
    final reasonCtrl = TextEditingController();
    bool saving = false;

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (modalCtx, setModalState) => Padding(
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
                'Adjust ${balance.leaveTypeName} · ${staff.fullName}',
                style: Theme.of(modalCtx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: totalCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Total Days'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: usedCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Used Days'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: reasonCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Adjustment Reason'),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        final total = double.tryParse(totalCtrl.text.trim());
                        final used = double.tryParse(usedCtrl.text.trim());
                        if (total == null || used == null || reasonCtrl.text.trim().isEmpty) {
                          return;
                        }
                        setModalState(() => saving = true);
                        try {
                          await context.read<LeaveRepository>().adjustBalances(
                                session,
                                academicYearId: _selectedYearId,
                                leaveTypeId: balance.leaveTypeId,
                                staffIds: [staff.id],
                                totalDays: total,
                                usedDays: used,
                                reason: reasonCtrl.text.trim(),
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
                child: Text(saving ? 'Updating...' : 'Save Adjustment'),
              ),
            ],
          ),
        ),
      ),
    );
    totalCtrl.dispose();
    usedCtrl.dispose();
    reasonCtrl.dispose();
    if (ok == true) {
      await _load();
    }
  }

  Future<void> _openLogsSheet(StaffBalanceRow staff) async {
    final session = context.read<AuthSessionCubit>().state.session;
    if (session == null || _selectedYearId.isEmpty) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => FutureBuilder<List<LeaveAdjustmentLog>>(
        future: context
            .read<LeaveRepository>()
            .fetchBalanceLogs(session, staff.id, academicYearId: _selectedYearId),
        builder: (ctx, snap) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Adjustment Logs · ${staff.fullName}',
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                if (snap.connectionState == ConnectionState.waiting)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (snap.hasError)
                  Text(snap.error.toString())
                else if ((snap.data ?? const []).isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No balance adjustments recorded.'),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 360),
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final log in snap.data!)
                          Card(
                            child: ListTile(
                              title: Text('${log.typeName} · ${log.createdAt}'),
                              subtitle: Text(
                                'Total ${_fmt(log.previousTotal)} → ${_fmt(log.totalDays)} · Used ${_fmt(log.previousUsed)} → ${_fmt(log.usedDays)}\n${log.actorName}: ${log.reason}',
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final profile = context.select((AuthSessionCubit c) => c.state.profile);
    final canManageTeam = profile?.hasPermission('leaves:balances') == true;
    final years = _viewTeam
        ? (_teamData?.years ?? const <AcademicYearOption>[])
        : (_selfData?.academicYears ?? const <AcademicYearOption>[]);

    return Scaffold(
      appBar: AppBar(
        title: Text(_viewTeam && canManageTeam ? 'Leave Balances' : 'My Leave Balance'),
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
          if (canManageTeam)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('My Balance')),
                  ButtonSegment(value: true, label: Text('Staff Balances')),
                ],
                selected: {_viewTeam},
                onSelectionChanged: (val) {
                  setState(() => _viewTeam = val.first);
                  _load();
                },
              ),
            ),
          if (years.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: years.any((y) => y.id == _selectedYearId) ? _selectedYearId : years.first.id,
                decoration: const InputDecoration(isDense: true, labelText: 'Academic Year'),
                items: [
                  for (final y in years) DropdownMenuItem(value: y.id, child: Text(y.name)),
                ],
                onChanged: (val) {
                  if (val == null) return;
                  setState(() => _selectedYearId = val);
                  _load();
                },
              ),
            ),
          if (_viewTeam && canManageTeam)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: TextField(
                controller: _searchCtrl,
                textInputAction: TextInputAction.search,
                onSubmitted: (v) {
                  setState(() => _search = v.trim());
                  _load();
                },
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'Search staff by name or email',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.arrow_forward, size: 18),
                    onPressed: () {
                      setState(() => _search = _searchCtrl.text.trim());
                      _load();
                    },
                  ),
                ),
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
                        child: _viewTeam && canManageTeam
                            ? _buildTeamList(theme, colors)
                            : _buildSelfList(theme, colors),
                      ),
          ),
        ],
      ),
      bottomNavigationBar: SwipeUpBackBar(onBack: () => Navigator.of(context).maybePop()),
    );
  }

  Widget _buildSelfList(ThemeData theme, ColorScheme colors) {
    final balances = _selfData?.balances ?? const [];
    if (balances.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: const [Center(child: Text('No leave quotas configured yet.'))],
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      children: [
        for (final item in balances)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.leaveTypeName,
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: item.isPaid
                                ? Colors.green.withValues(alpha: 0.14)
                                : colors.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            item.isPaid ? 'Paid' : 'Unpaid',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: item.isPaid ? Colors.green.shade800 : colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item.summaryText,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Used ${_fmt(item.usedDays)} · Pending ${_fmt(item.pendingDays)} · Carried ${_fmt(item.carried)} · Accrued ${_fmt(item.accrued)}',
                      style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildTeamList(ThemeData theme, ColorScheme colors) {
    final rows = _teamData?.rows ?? const [];
    if (rows.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: const [Center(child: Text('No matching employees found.'))],
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      children: [
        for (final staff in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            staff.fullName,
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => _openLogsSheet(staff),
                          icon: const Icon(Icons.history, size: 16),
                          label: const Text('History'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    for (final b in staff.balances)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    b.leaveTypeName,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    b.summaryText,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (!b.unlimited)
                              OutlinedButton(
                                onPressed: () => _openAdjustSheet(staff, b),
                                style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
                                child: const Text('Adjust'),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  String _fmt(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
}
