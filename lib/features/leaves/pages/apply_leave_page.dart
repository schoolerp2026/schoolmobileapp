import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:school_erp_app/app/routes.dart';
import 'package:school_erp_app/core/session/auth_session_cubit.dart';
import 'package:school_erp_app/core/widgets/swipe_up_back_bar.dart';
import 'package:school_erp_app/features/leaves/bloc/apply_leave_cubit.dart';
import 'package:school_erp_app/features/leaves/repository/leave_repository.dart';

class ApplyLeavePage extends StatelessWidget {
  const ApplyLeavePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ApplyLeaveCubit(
        context.read<LeaveRepository>(),
        context.read<AuthSessionCubit>(),
      )..load(),
      child: const _ApplyLeaveView(),
    );
  }
}

class _ApplyLeaveView extends StatefulWidget {
  const _ApplyLeaveView();

  @override
  State<_ApplyLeaveView> createState() => _ApplyLeaveViewState();
}

class _ApplyLeaveViewState extends State<_ApplyLeaveView> {
  final _formKey = GlobalKey<FormState>();
  final _reason = TextEditingController();
  final _attachmentNote = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    _attachmentNote.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart, required ApplyLeaveState state}) async {
    final current = DateTime.tryParse(isStart ? state.startDate : state.endDate) ?? DateTime.now();
    final minDate = isStart
        ? DateTime(DateTime.now().year - 1)
        : (DateTime.tryParse(state.startDate) ?? DateTime(DateTime.now().year - 1));
    final picked = await showDatePicker(
      context: context,
      initialDate: current.isBefore(minDate) ? minDate : current,
      firstDate: minDate,
      lastDate: DateTime(DateTime.now().year + 2, 12, 31),
    );
    if (picked == null || !mounted) return;
    final iso =
        '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    final cubit = context.read<ApplyLeaveCubit>();
    if (isStart) {
      cubit.setDateRange(iso, state.endDate);
    } else {
      cubit.setDateRange(state.startDate, iso);
    }
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<ApplyLeaveCubit>().submit(
          reason: _reason.text,
          attachmentNote: _attachmentNote.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final profile = context.select((AuthSessionCubit cubit) => cubit.state.profile);

    return BlocConsumer<ApplyLeaveCubit, ApplyLeaveState>(
      listenWhen: (prev, next) => !prev.submitted && next.submitted,
      listener: (context, state) {
        final message = state.quotaWarning != null
            ? 'Leave submitted (Warning: ${state.quotaWarning})'
            : 'Leave application submitted.';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
        final appliedForSelf =
            (profile?.userId.isNotEmpty ?? false) && state.applicantId == profile!.userId;
        if (appliedForSelf && profile.hasPermission('leaves:self')) {
          context.pushReplacement(AppRoutes.leaveHistory);
        } else if (!appliedForSelf &&
            (profile?.hasAnyPermission(const ['leaves:read', 'leaves:approve']) ?? false)) {
          context.pushReplacement(AppRoutes.leaveRequests);
        } else {
          context.pop(true);
        }
      },
      builder: (context, state) {
        final cubit = context.read<ApplyLeaveCubit>();
        final leaveTypes = state.options.leaveTypes;
        final years = state.options.academicYears;
        final applicants = state.options.applicants;
        final selectedType = state.selectedLeaveType;
        final selectedBalance = state.selectedBalance;

        return Scaffold(
          appBar: AppBar(title: const Text('Apply Leave')),
          body: state.loading
              ? const Center(child: CircularProgressIndicator())
              : state.loadError != null
                  ? _ErrorView(
                      message: state.loadError!,
                      onRetry: cubit.load,
                    )
                  : applicants.isEmpty || leaveTypes.isEmpty
                      ? _EmptyView(
                          title: 'Leave form unavailable',
                          description:
                              'Ask your School Administrator to configure active leave types for your account.',
                          onRetry: cubit.load,
                        )
                      : SingleChildScrollView(
                          padding: const EdgeInsets.all(16),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (state.submitError != null)
                                  Container(
                                    margin: const EdgeInsets.only(bottom: 16),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: colors.errorContainer,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      state.submitError!,
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: colors.onErrorContainer,
                                      ),
                                    ),
                                  ),
                                if (applicants.length > 1) ...[
                                  DropdownButtonFormField<String>(
                                    initialValue: state.applicantId.isEmpty ? null : state.applicantId,
                                    decoration: const InputDecoration(labelText: 'Applying For'),
                                    items: [
                                      for (final person in applicants)
                                        DropdownMenuItem(
                                          value: person.id,
                                          child: Text(
                                            [
                                              person.fullName,
                                              if (person.id == profile?.userId) '(You)',
                                              if (person.designation?.isNotEmpty ?? false)
                                                '· ${person.designation}',
                                            ].join(' '),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                    ],
                                    onChanged: state.submitting
                                        ? null
                                        : (val) {
                                            if (val != null) cubit.selectApplicant(val);
                                          },
                                  ),
                                  if ((profile?.userId.isNotEmpty ?? false) &&
                                      state.applicantId != profile!.userId) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      'Applying on behalf of another staff member (shown under Leave Requests).',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 16),
                                ] else if (state.selectedApplicant != null) ...[
                                  Card(
                                    child: ListTile(
                                      leading: CircleAvatar(
                                        backgroundColor: colors.primaryContainer,
                                        foregroundColor: colors.onPrimaryContainer,
                                        child: Text(profile?.initials ?? '?'),
                                      ),
                                      title: Text(state.selectedApplicant!.fullName),
                                      subtitle: Text(
                                        state.selectedApplicant!.designation ??
                                            (profile?.designation.isNotEmpty ?? false
                                                ? profile!.designation
                                                : 'Staff'),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                ],
                                if (years.isNotEmpty) ...[
                                  DropdownButtonFormField<String>(
                                    initialValue:
                                        years.any((y) => y.id == state.academicYearId) ? state.academicYearId : null,
                                    decoration: const InputDecoration(labelText: 'Academic Year'),
                                    items: [
                                      for (final year in years)
                                        DropdownMenuItem(
                                          value: year.id,
                                          child: Text(year.isCurrent ? '${year.name} (Current)' : year.name),
                                        ),
                                    ],
                                    onChanged: state.submitting
                                        ? null
                                        : (val) {
                                            if (val != null) cubit.selectAcademicYear(val);
                                          },
                                  ),
                                  const SizedBox(height: 16),
                                ],
                                DropdownButtonFormField<String>(
                                  initialValue:
                                      leaveTypes.any((t) => t.id == state.leaveTypeId) ? state.leaveTypeId : null,
                                  decoration: const InputDecoration(labelText: 'Leave Type'),
                                  items: [
                                    for (final type in leaveTypes)
                                      DropdownMenuItem(
                                        value: type.id,
                                        child: Text('${type.name} (${type.isPaid ? 'Paid' : 'Unpaid'})'),
                                      ),
                                  ],
                                  validator: (val) => val == null || val.isEmpty ? 'Select a leave type' : null,
                                  onChanged: state.submitting
                                      ? null
                                      : (val) {
                                          if (val != null) cubit.selectLeaveType(val);
                                        },
                                ),
                                const SizedBox(height: 8),
                                if (state.loadingBalances)
                                  const LinearProgressIndicator()
                                else if (selectedBalance != null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: colors.surfaceContainerHighest,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(Icons.event_available_outlined, size: 18, color: colors.primary),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'Balance: ${selectedBalance.summaryText}',
                                            style: theme.textTheme.bodySmall,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _DateField(
                                        label: 'Start Date',
                                        value: state.startDate,
                                        onTap: state.submitting
                                            ? null
                                            : () => _pickDate(isStart: true, state: state),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: _DateField(
                                        label: 'End Date',
                                        value: state.endDate,
                                        onTap: state.submitting
                                            ? null
                                            : () => _pickDate(isStart: false, state: state),
                                      ),
                                    ),
                                  ],
                                ),
                                if (state.allowHalfDay) ...[
                                  const SizedBox(height: 16),
                                  DropdownButtonFormField<String>(
                                    initialValue: state.durationType,
                                    decoration: const InputDecoration(labelText: 'Duration'),
                                    items: const [
                                      DropdownMenuItem(value: 'FULL_DAY', child: Text('Full Day (1 day)')),
                                      DropdownMenuItem(value: 'HALF_DAY_FIRST', child: Text('First Half (0.5 day)')),
                                      DropdownMenuItem(value: 'HALF_DAY_SECOND', child: Text('Second Half (0.5 day)')),
                                    ],
                                    onChanged: state.submitting
                                        ? null
                                        : (val) {
                                            if (val != null) cubit.setDurationType(val);
                                          },
                                  ),
                                ],
                                const SizedBox(height: 16),
                                TextFormField(
                                  controller: _reason,
                                  enabled: !state.submitting,
                                  maxLines: 3,
                                  maxLength: 1000,
                                  decoration: const InputDecoration(
                                    labelText: 'Reason',
                                    hintText: 'Briefly explain why you need leave',
                                    alignLabelWithHint: true,
                                  ),
                                  validator: (value) {
                                    if ((value ?? '').trim().isEmpty) {
                                      return 'Enter a reason for your leave request';
                                    }
                                    return null;
                                  },
                                ),
                                if (selectedType?.requiresDocument ?? false) ...[
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: _attachmentNote,
                                    enabled: !state.submitting,
                                    maxLength: 500,
                                    decoration: const InputDecoration(
                                      labelText: 'Supporting Document Note',
                                      hintText: 'Reference number or note for required document',
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 20),
                                FilledButton.icon(
                                  onPressed: state.submitting ? null : _submit,
                                  icon: state.submitting
                                      ? const SizedBox.square(
                                          dimension: 18,
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        )
                                      : const Icon(Icons.send_outlined),
                                  label: Text(state.submitting ? 'Submitting...' : 'Submit Leave Request'),
                                ),
                              ],
                            ),
                          ),
                        ),
          bottomNavigationBar: SwipeUpBackBar(
            onBack: () => Navigator.of(context).maybePop(),
          ),
        );
      },
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
        ),
        child: Text(value),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 40, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView({
    required this.title,
    required this.description,
    required this.onRetry,
  });

  final String title;
  final String description;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.event_busy_outlined, size: 40, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(title, style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(
              description,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Reload'),
            ),
          ],
        ),
      ),
    );
  }
}
