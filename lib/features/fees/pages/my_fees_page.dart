import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:school_erp_app/core/session/auth_session_cubit.dart';
import 'package:school_erp_app/core/widgets/swipe_up_back_bar.dart';
import 'package:school_erp_app/features/fees/bloc/my_fees_cubit.dart';
import 'package:school_erp_app/features/fees/data/fee_models.dart';
import 'package:school_erp_app/features/fees/repository/fee_repository.dart';
import 'package:school_erp_app/features/fees/services/razorpay_checkout_launcher.dart';
import 'package:school_erp_app/features/fees/widgets/fee_checkout_sheet.dart';
import 'package:school_erp_app/features/fees/widgets/fee_formatters.dart';
import 'package:school_erp_app/features/fees/widgets/fee_receipt_sheet.dart';

class MyFeesPage extends StatelessWidget {
  const MyFeesPage({super.key, this.razorpayLauncher});

  final RazorpayCheckoutLauncher? razorpayLauncher;

  @override
  Widget build(BuildContext context) {
    final session = context.select((AuthSessionCubit c) => c.state.session);
    if (session == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return BlocProvider(
      create: (context) => MyFeesCubit(
        repository: context.read<FeeRepository>(),
        session: session,
        razorpayLauncher: razorpayLauncher,
      )..load(),
      child: const _MyFeesView(),
    );
  }
}

class _MyFeesView extends StatefulWidget {
  const _MyFeesView();

  @override
  State<_MyFeesView> createState() => _MyFeesViewState();
}

class _MyFeesViewState extends State<_MyFeesView> {
  final _customAmountController = TextEditingController();
  bool _sheetOpen = false;

  @override
  void dispose() {
    _customAmountController.dispose();
    super.dispose();
  }

  Future<void> _syncModalSheet(BuildContext context, MyFeesState state) async {
    final shouldShow = state.checkoutSession != null || state.verifiedReceipt != null;
    if (!shouldShow || _sheetOpen || !mounted) return;

    _sheetOpen = true;
    final cubit = context.read<MyFeesCubit>();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: BlocBuilder<MyFeesCubit, MyFeesState>(
          builder: (sheetContext, liveState) {
            return FeeCheckoutSheet(
              schoolName: liveState.dashboard?.school?.name ?? 'Educript School',
              submitting: liveState.submitting,
              session: liveState.checkoutSession,
              verifiedReceipt: liveState.verifiedReceipt,
              onSandboxComplete: (outcome) => cubit.completeSandboxCheckout(outcome),
              onManualVerify: (paymentId, signature) =>
                  cubit.submitManualVerification(paymentId: paymentId, signature: signature),
              onClose: () => Navigator.of(sheetContext).pop(),
            );
          },
        ),
      ),
    );
    _sheetOpen = false;
    cubit.dismissCheckoutModal();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return BlocConsumer<MyFeesCubit, MyFeesState>(
      listenWhen: (prev, next) =>
          prev.noticeMessage != next.noticeMessage ||
          prev.checkoutSession != next.checkoutSession ||
          prev.verifiedReceipt != next.verifiedReceipt ||
          prev.customAmountText != next.customAmountText,
      listener: (context, state) {
        if (_customAmountController.text != state.customAmountText) {
          _customAmountController.value = TextEditingValue(
            text: state.customAmountText,
            selection: TextSelection.collapsed(offset: state.customAmountText.length),
          );
        }
        if (state.noticeMessage.isNotEmpty) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(state.noticeMessage)));
          context.read<MyFeesCubit>().clearNotice();
        }
        if (state.checkoutSession != null || state.verifiedReceipt != null) {
          _syncModalSheet(context, state);
        }
      },
      builder: (context, state) {
        final cubit = context.read<MyFeesCubit>();
        final dashboard = state.dashboard;
        final assignment = state.assignment;
        final gateway = state.activeGateway;

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('My Fees & Payments'),
                if (assignment != null && assignment.classLabel.isNotEmpty)
                  Text(
                    [
                      assignment.classLabel,
                      if (assignment.academicYearName.isNotEmpty) assignment.academicYearName,
                    ].join(' · '),
                    style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
                  ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Refresh',
                onPressed: state.loading ? null : () => cubit.load(),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          body: _buildBody(context, state, dashboard, assignment, gateway),
          bottomNavigationBar: _BottomPayAndBackBar(
            assignment: assignment,
            gateway: gateway,
            payableAmount: state.computedPayable,
            selectionSummary: state.selectionSummary,
            submitting: state.submitting,
            onPayPressed: (assignment == null ||
                    assignment.outstandingAmount <= 0 ||
                    gateway == null ||
                    state.computedPayable <= 0 ||
                    state.submitting)
                ? null
                : cubit.startOnlinePayment,
          ),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    MyFeesState state,
    MyFeesDashboard? dashboard,
    FeeAssignment? assignment,
    ActivePaymentGateway? gateway,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final cubit = context.read<MyFeesCubit>();

    if (state.loading && dashboard == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.error.isNotEmpty && dashboard == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 36, color: colors.error),
              const SizedBox(height: 10),
              Text(state.error, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: () => cubit.load(), child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    if (assignment == null) {
      return RefreshIndicator(
        onRefresh: () => cubit.load(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 48),
            Icon(Icons.account_balance_wallet_outlined, size: 48, color: colors.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(
              'No fee assignment found',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              'Your school accounts office has not assigned a fee plan for this session yet.',
              style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => cubit.load(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          _GatewayBanner(gateway: gateway),
          const SizedBox(height: 12),
          _SummaryGrid(assignment: assignment),
          if (assignment.outstandingAmount > 0) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Pay Monthly / Installment Fees',
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        if (state.selectedInstallmentIds.isNotEmpty ||
                            state.selectedItemIds.isNotEmpty ||
                            state.customAmountText.isNotEmpty)
                          TextButton(
                            onPressed: cubit.clearSelection,
                            style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                            child: const Text('Clear'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tap installments below to select what you want to pay, or enter a custom amount.',
                      style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _customAmountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      onChanged: cubit.updateCustomAmount,
                      decoration: InputDecoration(
                        isDense: true,
                        labelText: 'Custom Amount (Optional)',
                        hintText: 'Full due: ${formatInr(assignment.outstandingAmount)}',
                        prefixText: '₹ ',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _TabPill(
                  label: 'Installments (${assignment.installments.length})',
                  selected: state.activeTab == MyFeesTab.installments,
                  onTap: () => cubit.selectTab(MyFeesTab.installments),
                ),
                const SizedBox(width: 8),
                _TabPill(
                  label: 'Fee Heads (${assignment.items.length})',
                  selected: state.activeTab == MyFeesTab.heads,
                  onTap: () => cubit.selectTab(MyFeesTab.heads),
                ),
                const SizedBox(width: 8),
                _TabPill(
                  label: 'Invoices (${assignment.invoices.length})',
                  selected: state.activeTab == MyFeesTab.invoices,
                  onTap: () => cubit.selectTab(MyFeesTab.invoices),
                ),
                const SizedBox(width: 8),
                _TabPill(
                  label: 'Receipts (${assignment.payments.length})',
                  selected: state.activeTab == MyFeesTab.receipts,
                  onTap: () => cubit.selectTab(MyFeesTab.receipts),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          switch (state.activeTab) {
            MyFeesTab.installments => _InstallmentsList(
                installments: assignment.installments,
                selectedIds: state.selectedInstallmentIds,
                onToggle: cubit.toggleInstallment,
              ),
            MyFeesTab.heads => _FeeHeadsList(
                items: assignment.items,
                selectedIds: state.selectedItemIds,
                onToggle: cubit.toggleHeadItem,
              ),
            MyFeesTab.invoices => _InvoicesList(invoices: assignment.invoices),
            MyFeesTab.receipts => _ReceiptsList(
                payments: assignment.payments,
                onTapPayment: (payment) {
                  showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    showDragHandle: true,
                    builder: (_) => FeeReceiptSheet(
                      payment: payment,
                      dashboard: dashboard!,
                      assignment: assignment,
                    ),
                  );
                },
              ),
          },
        ],
      ),
    );
  }
}

class _GatewayBanner extends StatelessWidget {
  const _GatewayBanner({required this.gateway});

  final ActivePaymentGateway? gateway;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final gw = gateway;

    if (gw == null) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colors.errorContainer.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(Icons.info_outline, size: 18, color: colors.onErrorContainer),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Online payment is not configured yet. Ask your school admin to enable Razorpay in Settings.',
                style: theme.textTheme.bodySmall?.copyWith(color: colors.onErrorContainer),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colors.primaryContainer.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.primary.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(Icons.verified_user_outlined, size: 18, color: colors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${gw.label} active (${gw.environment} mode)',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.primary,
              ),
            ),
          ),
          if (gw.keyId.isNotEmpty)
            Text(
              gw.keyId,
              style: theme.textTheme.labelSmall?.copyWith(
                fontFamily: 'monospace',
                color: colors.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({required this.assignment});

  final FeeAssignment assignment;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final statusColors = feeStatusVisual(colors, assignment.paymentStatus);

    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        mainAxisExtent: 82,
      ),
      children: [
        _StatCard(label: 'Net Payable', value: formatInr(assignment.netPayable)),
        _StatCard(
          label: 'Total Paid',
          value: formatInr(assignment.paidAmount),
          valueColor: Colors.green.shade700,
        ),
        _StatCard(
          label: 'Outstanding Due',
          value: formatInr(assignment.outstandingAmount),
          valueColor: assignment.outstandingAmount > 0 ? colors.error : Colors.green.shade700,
        ),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Payment Status',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusColors.background,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    assignment.paymentStatus.isEmpty ? 'PENDING' : assignment.paymentStatus,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: statusColors.foreground,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: valueColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}

class _InstallmentsList extends StatelessWidget {
  const _InstallmentsList({
    required this.installments,
    required this.selectedIds,
    required this.onToggle,
  });

  final List<FeeInstallment> installments;
  final Set<String> selectedIds;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    if (installments.isEmpty) {
      return const _EmptySection(message: 'No installments scheduled for this fee plan.');
    }
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      children: [
        for (final inst in installments)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: selectedIds.contains(inst.id)
                      ? colors.primary
                      : colors.outlineVariant.withValues(alpha: 0.7),
                ),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: inst.isPaid ? null : () => onToggle(inst.id),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    children: [
                      if (inst.isPaid)
                        Icon(Icons.check_circle, color: Colors.green.shade700, size: 22)
                      else
                        Checkbox(
                          value: selectedIds.contains(inst.id),
                          onChanged: (_) => onToggle(inst.id),
                        ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              inst.title,
                              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Due ${formatFeeDate(inst.dueDate)} · Paid ${formatInr(inst.paidAmount)}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            if (inst.lateFeeAmount > 0)
                              Text(
                                'Includes late fee ${formatInr(inst.lateFeeAmount)}',
                                style: theme.textTheme.labelSmall?.copyWith(color: colors.error),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            formatInr(inst.isPaid ? inst.totalDue : inst.remainingAmount),
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          _StatusChip(status: inst.status),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _FeeHeadsList extends StatelessWidget {
  const _FeeHeadsList({
    required this.items,
    required this.selectedIds,
    required this.onToggle,
  });

  final List<FeeHeadItem> items;
  final Set<String> selectedIds;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const _EmptySection(message: 'No fee heads found.');
    }
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      children: [
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              margin: EdgeInsets.zero,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: item.isPaid ? null : () => onToggle(item.id),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    children: [
                      if (item.isPaid)
                        Icon(Icons.check_circle, color: Colors.green.shade700, size: 22)
                      else
                        Checkbox(
                          value: selectedIds.contains(item.id),
                          onChanged: (_) => onToggle(item.id),
                        ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              'Paid ${formatInr(item.paidAmount)} of ${formatInr(item.amount)}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        formatInr(item.isPaid ? item.amount : item.remainingAmount),
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _InvoicesList extends StatelessWidget {
  const _InvoicesList({required this.invoices});

  final List<FeeInvoice> invoices;

  @override
  Widget build(BuildContext context) {
    if (invoices.isEmpty) {
      return const _EmptySection(message: 'No fee invoices generated yet.');
    }
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      children: [
        for (final inv in invoices)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                leading: Icon(Icons.description_outlined, color: colors.primary),
                title: Text(
                  inv.invoiceNumber,
                  style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  'Issued ${formatFeeDate(inv.issueDate)} · Due ${formatFeeDate(inv.dueDate)}',
                  style: theme.textTheme.bodySmall,
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatInr(inv.totalPayable),
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    _StatusChip(status: inv.status),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ReceiptsList extends StatelessWidget {
  const _ReceiptsList({
    required this.payments,
    required this.onTapPayment,
  });

  final List<FeePaymentRecord> payments;
  final ValueChanged<FeePaymentRecord> onTapPayment;

  @override
  Widget build(BuildContext context) {
    if (payments.isEmpty) {
      return const _EmptySection(message: 'No fee payments recorded yet.');
    }
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      children: [
        for (final pay in payments)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                onTap: () => onTapPayment(pay),
                leading: CircleAvatar(
                  backgroundColor: colors.primaryContainer,
                  foregroundColor: colors.primary,
                  child: const Icon(Icons.receipt_long_outlined, size: 20),
                ),
                title: Text(
                  pay.receiptNumber,
                  style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${formatFeeDate(pay.paymentDate)} · ${paymentMethodLabel(pay.paymentMethod)}',
                  style: theme.textTheme.bodySmall,
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatInr(pay.amount),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: Colors.green.shade700,
                      ),
                    ),
                    Text(
                      'View Receipt',
                      style: theme.textTheme.labelSmall?.copyWith(color: colors.primary),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final visual = feeStatusVisual(colors, status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: visual.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: visual.foreground),
      ),
    );
  }
}

class _EmptySection extends StatelessWidget {
  const _EmptySection({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: Text(
            message,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ),
      ),
    );
  }
}

class _BottomPayAndBackBar extends StatelessWidget {
  const _BottomPayAndBackBar({
    required this.assignment,
    required this.gateway,
    required this.payableAmount,
    required this.selectionSummary,
    required this.submitting,
    required this.onPayPressed,
  });

  final FeeAssignment? assignment;
  final ActivePaymentGateway? gateway;
  final double payableAmount;
  final String selectionSummary;
  final bool submitting;
  final VoidCallback? onPayPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final showPayBar = assignment != null && assignment!.outstandingAmount > 0;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.7))),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SwipeUpBackHandle(onBack: () => Navigator.of(context).maybePop()),
            if (showPayBar)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            selectionSummary,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            formatInr(payableAmount),
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: colors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton.icon(
                      onPressed: onPayPressed,
                      icon: submitting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.credit_card_outlined, size: 18),
                      label: Text(
                        gateway != null ? 'Pay via ${gateway!.label}' : 'Gateway Unavailable',
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
