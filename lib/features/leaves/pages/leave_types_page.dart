import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:school_erp_app/core/network/api_exception.dart';
import 'package:school_erp_app/core/session/auth_session_cubit.dart';
import 'package:school_erp_app/core/widgets/swipe_up_back_bar.dart';
import 'package:school_erp_app/features/leaves/data/leave_models.dart';
import 'package:school_erp_app/features/leaves/repository/leave_repository.dart';

class LeaveTypesPage extends StatefulWidget {
  const LeaveTypesPage({super.key});

  @override
  State<LeaveTypesPage> createState() => _LeaveTypesPageState();
}

class _LeaveTypesPageState extends State<LeaveTypesPage> {
  bool _loading = true;
  String? _error;
  LeaveConfigData? _config;
  String _selectedYearId = '';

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
      final res = await context.read<LeaveRepository>().fetchConfig(session);
      if (!mounted) return;
      setState(() {
        _config = res;
        if (_selectedYearId.isEmpty) {
          _selectedYearId = res.policy.defaultAcademicYearId ??
              (res.academicYears.isNotEmpty ? res.academicYears.first.id : '');
        }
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
        _error = 'Unable to load leave configuration.';
        _loading = false;
      });
    }
  }

  Future<void> _openPolicySheet(LeavePolicyConfig current) async {
    final session = context.read<AuthSessionCubit>().state.session;
    if (session == null) return;

    String quota = current.quotaEnforcement;
    bool allowHalf = current.allowHalfDay;
    bool allowPast = current.allowPastDates;
    bool requireReason = current.requireReason;
    bool countWeekends = current.countWeekends;
    bool sandwich = current.sandwichRule;
    bool saving = false;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (modalCtx, setModalState) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Edit School Leave Policy',
                  style: Theme.of(modalCtx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: quota,
                  decoration: const InputDecoration(isDense: true, labelText: 'Quota Enforcement'),
                  items: const [
                    DropdownMenuItem(value: 'WARN', child: Text('Warn on Exceeded Quota')),
                    DropdownMenuItem(value: 'BLOCK', child: Text('Block Over-Quota Applications')),
                    DropdownMenuItem(value: 'UNLIMITED', child: Text('Unlimited (No Quota Limit)')),
                  ],
                  onChanged: saving ? null : (v) => setModalState(() => quota = v ?? quota),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Allow half-day leaves'),
                  value: allowHalf,
                  onChanged: saving ? null : (v) => setModalState(() => allowHalf = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Allow backdated applications'),
                  value: allowPast,
                  onChanged: saving ? null : (v) => setModalState(() => allowPast = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Require reason'),
                  value: requireReason,
                  onChanged: saving ? null : (v) => setModalState(() => requireReason = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Count weekly offs inside range'),
                  value: countWeekends,
                  onChanged: saving ? null : (v) => setModalState(() => countWeekends = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Sandwich rule'),
                  value: sandwich,
                  onChanged: saving ? null : (v) => setModalState(() => sandwich = v),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          setModalState(() => saving = true);
                          try {
                            await context.read<LeaveRepository>().updatePolicy(
                                  session,
                                  LeavePolicyConfig(
                                    defaultAcademicYearId: current.defaultAcademicYearId,
                                    quotaEnforcement: quota,
                                    allowHalfDay: allowHalf,
                                    allowPastDates: allowPast,
                                    maxAdvanceDays: current.maxAdvanceDays,
                                    requireReason: requireReason,
                                    countWeekends: countWeekends,
                                    sandwichRule: sandwich,
                                    withdrawalMode: current.withdrawalMode,
                                    withdrawalNoticeDays: current.withdrawalNoticeDays,
                                    adminWithdrawalDays: current.adminWithdrawalDays,
                                    weekendDays: current.weekendDays,
                                    autoSyncAttendance: current.autoSyncAttendance,
                                  ),
                                );
                            if (modalCtx.mounted) Navigator.of(modalCtx).pop(true);
                          } on ApiException catch (err) {
                            setModalState(() => saving = false);
                            if (modalCtx.mounted) {
                              ScaffoldMessenger.of(modalCtx)
                                  .showSnackBar(SnackBar(content: Text(err.message)));
                            }
                          }
                        },
                  child: Text(saving ? 'Saving...' : 'Save Policy'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (saved == true) await _load();
  }

  Future<void> _openTypeSheet({LeaveTypeConfig? existing}) async {
    final session = context.read<AuthSessionCubit>().state.session;
    if (session == null) return;

    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final codeCtrl = TextEditingController(text: existing?.code ?? '');
    final limitCtrl = TextEditingController(
      text: (existing?.annualLimit ?? 10).toString(),
    );
    bool isPaid = existing?.isPaid ?? true;
    bool allowHalf = existing?.allowHalfDay ?? true;
    bool requiresDoc = existing?.requiresDocument ?? false;
    bool isActive = existing?.isActive ?? true;
    bool saving = false;

    final saved = await showModalBottomSheet<bool>(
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
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  existing == null ? 'Add Leave Type' : 'Edit ${existing.name}',
                  style: Theme.of(modalCtx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Leave Type Name'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: codeCtrl,
                        decoration: const InputDecoration(labelText: 'Code (e.g. CASUAL)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: limitCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Default Days / Yr'),
                      ),
                    ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Paid leave'),
                  value: isPaid,
                  onChanged: saving ? null : (v) => setModalState(() => isPaid = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Allow half day'),
                  value: allowHalf,
                  onChanged: saving ? null : (v) => setModalState(() => allowHalf = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Supporting document required'),
                  value: requiresDoc,
                  onChanged: saving ? null : (v) => setModalState(() => requiresDoc = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active'),
                  value: isActive,
                  onChanged: saving ? null : (v) => setModalState(() => isActive = v),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final limit = double.tryParse(limitCtrl.text.trim()) ?? 0;
                          if (nameCtrl.text.trim().isEmpty || codeCtrl.text.trim().isEmpty) {
                            return;
                          }
                          setModalState(() => saving = true);
                          try {
                            await context.read<LeaveRepository>().saveLeaveType(
                                  session,
                                  typeId: existing?.id,
                                  name: nameCtrl.text,
                                  code: codeCtrl.text,
                                  annualLimit: limit,
                                  isPaid: isPaid,
                                  allowHalfDay: allowHalf,
                                  requiresDocument: requiresDoc,
                                  isActive: isActive,
                                );
                            if (modalCtx.mounted) Navigator.of(modalCtx).pop(true);
                          } on ApiException catch (err) {
                            setModalState(() => saving = false);
                            if (modalCtx.mounted) {
                              ScaffoldMessenger.of(modalCtx)
                                  .showSnackBar(SnackBar(content: Text(err.message)));
                            }
                          }
                        },
                  child: Text(saving ? 'Saving...' : 'Save Leave Type'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    nameCtrl.dispose();
    codeCtrl.dispose();
    limitCtrl.dispose();
    if (saved == true) await _load();
  }

  Future<void> _deleteType(LeaveTypeConfig type) async {
    final session = context.read<AuthSessionCubit>().state.session;
    if (session == null) return;
    final repo = context.read<LeaveRepository>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove leave type?'),
        content: Text('Delete or deactivate "${type.name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Confirm')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await repo.deleteLeaveType(session, type.id);
      await _load();
    } on ApiException catch (err) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(err.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final config = _config;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Leave Types & Policies'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: config == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _openTypeSheet(),
              icon: const Icon(Icons.add),
              label: const Text('Add Leave Type'),
            ),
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
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
                    children: [
                      if (config!.academicYears.isNotEmpty) ...[
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: config.academicYears.any((y) => y.id == _selectedYearId)
                              ? _selectedYearId
                              : config.academicYears.first.id,
                          decoration: const InputDecoration(
                            isDense: true,
                            labelText: 'Academic Year Policy View',
                          ),
                          items: [
                            for (final y in config.academicYears)
                              DropdownMenuItem(value: y.id, child: Text(y.name)),
                          ],
                          onChanged: (val) => setState(() => _selectedYearId = val ?? ''),
                        ),
                        const SizedBox(height: 12),
                      ],
                      Card(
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
                                      'School Leave Policy',
                                      style: theme.textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  TextButton.icon(
                                    onPressed: () => _openPolicySheet(config.policy),
                                    icon: const Icon(Icons.tune, size: 16),
                                    label: const Text('Edit'),
                                  ),
                                ],
                              ),
                              Text(
                                'Quota: ${config.policy.quotaEnforcement} · Weekends off: ${config.policy.weekendDays.join(', ')}',
                                style: theme.textTheme.bodySmall,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Half day: ${config.policy.allowHalfDay ? 'Yes' : 'No'} · Sandwich rule: ${config.policy.sandwichRule ? 'On' : 'Off'} · Withdrawal: ${config.policy.withdrawalMode}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'LEAVE TYPES (${config.leaveTypes.length})',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final t in config.leaveTypes) ...[
                        _buildTypeCard(theme, colors, config, t),
                        const SizedBox(height: 10),
                      ],
                    ],
                  ),
                ),
      bottomNavigationBar: SwipeUpBackBar(onBack: () => Navigator.of(context).maybePop()),
    );
  }

  Widget _buildTypeCard(
    ThemeData theme,
    ColorScheme colors,
    LeaveConfigData config,
    LeaveTypeConfig type,
  ) {
    final yearRule = config.annualPolicies
        .where((p) => p.leaveTypeId == type.id && p.academicYearId == _selectedYearId)
        .firstOrNull;
    final limitText = yearRule?.unlimited == true
        ? 'Unlimited'
        : '${_fmt(yearRule?.annualLimit ?? type.annualLimit)} days/yr';

    return Card(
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
                    '${type.name} (${type.code})',
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  tooltip: 'Edit type',
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  onPressed: () => _openTypeSheet(existing: type),
                ),
                IconButton(
                  tooltip: 'Delete type',
                  icon: Icon(Icons.delete_outline, size: 18, color: colors.error),
                  onPressed: () => _deleteType(type),
                ),
              ],
            ),
            Text(
              '${type.isPaid ? 'Paid' : 'Unpaid'} · $limitText · Half-day: ${type.allowHalfDay ? 'Allowed' : 'No'}',
              style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
            if (yearRule != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Year Rule (${yearRule.startMonth}): ${yearRule.monthly ? 'Monthly accrual' : 'Upfront'}${yearRule.prorate ? ' · Prorated' : ''} · Carry: ${_fmt(yearRule.carryLimit)}',
                  style: theme.textTheme.labelSmall?.copyWith(color: colors.primary),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _fmt(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
}
