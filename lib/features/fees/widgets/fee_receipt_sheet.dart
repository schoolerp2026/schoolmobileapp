import 'package:flutter/material.dart';
import 'package:school_erp_app/features/fees/data/fee_models.dart';
import 'package:school_erp_app/features/fees/widgets/fee_formatters.dart';

class FeeReceiptSheet extends StatelessWidget {
  const FeeReceiptSheet({
    super.key,
    required this.payment,
    required this.dashboard,
    required this.assignment,
  });

  final FeePaymentRecord payment;
  final MyFeesDashboard dashboard;
  final FeeAssignment assignment;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final schoolName = dashboard.school?.name ?? 'Educript School';
    final studentName = dashboard.student?.name ?? 'Student';
    final admissionNo = dashboard.student?.admissionNo ?? '';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: colors.primaryContainer,
                foregroundColor: colors.primary,
                child: const Icon(Icons.receipt_long_outlined),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Fee Payment Receipt',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      schoolName,
                      style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              Text(
                formatInr(payment.amount),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: colors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  _ReceiptRow('Receipt #', payment.receiptNumber, mono: true),
                  _ReceiptRow('Payment Date', formatFeeDate(payment.paymentDate)),
                  _ReceiptRow('Student', studentName),
                  if (admissionNo.isNotEmpty) _ReceiptRow('Admission No', admissionNo),
                  if (assignment.classLabel.isNotEmpty)
                    _ReceiptRow('Class', assignment.classLabel),
                  _ReceiptRow('Method', paymentMethodLabel(payment.paymentMethod)),
                  if (payment.transactionRef.isNotEmpty)
                    _ReceiptRow('Reference', payment.transactionRef, mono: true),
                  if (payment.remarks.isNotEmpty) _ReceiptRow('Remarks', payment.remarks),
                  const Divider(height: 16),
                  _ReceiptRow('Amount Paid', formatInr(payment.amount), bold: true),
                  _ReceiptRow(
                    'Current Outstanding',
                    formatInr(assignment.outstandingAmount),
                    bold: true,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow(this.label, this.value, {this.mono = false, this.bold = false});

  final String label;
  final String value;
  final bool mono;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodySmall?.copyWith(
                fontFamily: mono ? 'monospace' : null,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
