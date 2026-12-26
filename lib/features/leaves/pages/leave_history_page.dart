import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:school_erp_app/app/routes.dart';
import 'package:school_erp_app/core/session/auth_session_cubit.dart';
import 'package:school_erp_app/core/widgets/swipe_up_back_bar.dart';
import 'package:school_erp_app/features/leaves/bloc/leave_history_cubit.dart';
import 'package:school_erp_app/features/leaves/data/leave_models.dart';
import 'package:school_erp_app/features/leaves/repository/leave_repository.dart';

class LeaveHistoryPage extends StatelessWidget {
  const LeaveHistoryPage({super.key, this.team = false});

  final bool team;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => LeaveHistoryCubit(
        context.read<LeaveRepository>(),
        context.read<AuthSessionCubit>(),
        team: team,
      )..load(),
      child: _LeaveHistoryView(team: team),
    );
  }
}

class _LeaveHistoryView extends StatelessWidget {
  const _LeaveHistoryView({required this.team});

  final bool team;

  static const _filters = [
    (key: 'ALL', label: 'All'),
    (key: 'PENDING', label: 'Pending'),
    (key: 'APPROVED', label: 'Approved'),
    (key: 'REJECTED', label: 'Rejected'),
  ];

  Future<void> _confirmCancel(BuildContext context, LeaveApplicationRecord item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel leave request?'),
        content: Text('Cancel your ${item.leaveTypeName} request (${item.dateRangeLabel})?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Cancel request')),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final ok = await context.read<LeaveHistoryCubit>().cancelLeave(item.id);
    if (ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Leave request cancelled.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final profile = context.select((AuthSessionCubit cubit) => cubit.state.profile);
    final canApply = profile?.hasAnyPermission(const ['leaves:apply', 'leaves:create']) ?? false;

    return BlocConsumer<LeaveHistoryCubit, LeaveHistoryState>(
      listenWhen: (prev, next) => prev.actionError != next.actionError && next.actionError != null,
      listener: (context, state) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(state.actionError!)),
        );
      },
      builder: (context, state) {
        final cubit = context.read<LeaveHistoryCubit>();

        return Scaffold(
          appBar: AppBar(
            title: Text(team ? 'Leave Requests' : 'My Leave History'),
            actions: [
              if (!team && !(profile?.isStudent ?? false))
                IconButton(
                  tooltip: 'My Leave Balance',
                  icon: const Icon(Icons.balance_outlined),
                  onPressed: () => context.push(AppRoutes.leaveBalances),
                ),
              IconButton(
                tooltip: 'Refresh status',
                icon: const Icon(Icons.refresh),
                onPressed: state.loading ? null : () => cubit.load(),
              ),
            ],
          ),
          floatingActionButton: canApply
              ? FloatingActionButton.extended(
                  onPressed: () async {
                    final created = await context.push<bool>(AppRoutes.leaveApply);
                    if (created == true && context.mounted) {
                      await cubit.load();
                    }
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Apply Leave'),
                )
              : null,
          body: Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    for (final filter in _filters) ...[
                      ChoiceChip(
                        label: Text(filter.label),
                        selected: state.statusFilter == filter.key,
                        onSelected: (_) => cubit.load(statusFilter: filter.key),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: state.loading
                    ? const Center(child: CircularProgressIndicator())
                    : state.error != null
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.error_outline, size: 40, color: colors.error),
                                  const SizedBox(height: 12),
                                  Text(state.error!, textAlign: TextAlign.center),
                                  const SizedBox(height: 16),
                                  OutlinedButton.icon(
                                    onPressed: () => cubit.load(),
                                    icon: const Icon(Icons.refresh),
                                    label: const Text('Retry'),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: () => cubit.load(),
                            child: state.items.isEmpty
                                ? ListView(
                                    physics: const AlwaysScrollableScrollPhysics(),
                                    padding: const EdgeInsets.all(32),
                                    children: [
                                      Icon(
                                        Icons.event_note_outlined,
                                        size: 44,
                                        color: colors.onSurfaceVariant,
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        'No leave applications found',
                                        style: theme.textTheme.titleMedium,
                                        textAlign: TextAlign.center,
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Pull down to refresh status after your School reviews a request.',
                                        style: theme.textTheme.bodySmall?.copyWith(
                                          color: colors.onSurfaceVariant,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  )
                                : ListView.separated(
                                    physics: const AlwaysScrollableScrollPhysics(),
                                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                                    itemCount: state.items.length,
                                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                                    itemBuilder: (context, index) {
                                      final item = state.items[index];
                                      return _LeaveCard(
                                        item: item,
                                        showApplicant: team,
                                        cancelling: state.cancellingId == item.id,
                                        onCancel: item.isPending &&
                                                (!team || item.applicantId == profile?.userId)
                                            ? () => _confirmCancel(context, item)
                                            : null,
                                      );
                                    },
                                  ),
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
}

class _LeaveCard extends StatelessWidget {
  const _LeaveCard({
    required this.item,
    this.showApplicant = false,
    required this.cancelling,
    required this.onCancel,
  });

  final LeaveApplicationRecord item;
  final bool showApplicant;
  final bool cancelling;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final (statusBg, statusFg, statusIcon) = switch (item.status) {
      'APPROVED' => (colors.primaryContainer, colors.onPrimaryContainer, Icons.check_circle_outline),
      'REJECTED' => (colors.errorContainer, colors.onErrorContainer, Icons.cancel_outlined),
      'PENDING' || 'WITHDRAW_REQUESTED' => (
          colors.tertiaryContainer,
          colors.onTertiaryContainer,
          Icons.hourglass_top_outlined,
        ),
      _ => (colors.surfaceContainerHighest, colors.onSurfaceVariant, Icons.info_outline),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (showApplicant && item.applicantName.isNotEmpty)
                        Text(
                          item.applicantDesignation.isNotEmpty
                              ? '${item.applicantName} · ${item.applicantDesignation}'
                              : item.applicantName,
                          style: theme.textTheme.labelMedium?.copyWith(color: colors.primary),
                        ),
                      Text(
                        item.leaveTypeName,
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, size: 14, color: statusFg),
                      const SizedBox(width: 4),
                      Text(
                        item.statusLabel,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: statusFg,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${item.dateRangeLabel} · ${item.daysLabel} · ${item.durationLabel}',
              style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
            if (item.reason.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(item.reason, style: theme.textTheme.bodyMedium),
            ],
            if (item.reviewedByName.isNotEmpty || item.reviewNote.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (item.reviewedByName.isNotEmpty)
                      Text(
                        'Reviewed by ${item.reviewedByName}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    if (item.reviewNote.isNotEmpty) ...[
                      if (item.reviewedByName.isNotEmpty) const SizedBox(height: 2),
                      Text(item.reviewNote, style: theme.textTheme.bodySmall),
                    ],
                  ],
                ),
              ),
            ],
            if (onCancel != null) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: cancelling ? null : onCancel,
                  icon: cancelling
                      ? const SizedBox.square(
                          dimension: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.close, size: 16),
                  label: Text(cancelling ? 'Cancelling...' : 'Cancel Request'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
