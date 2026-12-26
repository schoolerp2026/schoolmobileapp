import 'package:flutter/material.dart';
import 'package:school_erp_app/features/fees/data/fee_models.dart';
import 'package:school_erp_app/features/fees/widgets/fee_formatters.dart';

/// Bottom sheet displaying Razorpay Demo / Sandbox checkout or Payment Verified confirmation.
class FeeCheckoutSheet extends StatefulWidget {
  const FeeCheckoutSheet({
    super.key,
    required this.schoolName,
    required this.submitting,
    this.session,
    this.verifiedReceipt,
    required this.onSandboxComplete,
    required this.onManualVerify,
    required this.onClose,
  });

  final String schoolName;
  final bool submitting;
  final OnlineCheckoutSession? session;
  final VerifiedPaymentResult? verifiedReceipt;
  final ValueChanged<String> onSandboxComplete;
  final void Function(String paymentId, String signature) onManualVerify;
  final VoidCallback onClose;

  @override
  State<FeeCheckoutSheet> createState() => _FeeCheckoutSheetState();
}

class _FeeCheckoutSheetState extends State<FeeCheckoutSheet> {
  final _formKey = GlobalKey<FormState>();
  final _paymentIdController = TextEditingController();
  final _signatureController = TextEditingController();
  String _selectedDemoMethod = 'UPI';

  static const _demoMethods = [
    ('UPI', Icons.qr_code_2_outlined),
    ('Card', Icons.credit_card_outlined),
    ('Netbanking', Icons.account_balance_outlined),
    ('Wallet', Icons.account_balance_wallet_outlined),
  ];

  @override
  void dispose() {
    _paymentIdController.dispose();
    _signatureController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final verified = widget.verifiedReceipt;
    final session = widget.session;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: verified != null
            ? _buildSuccessView(theme, colors, verified)
            : session != null
                ? _buildCheckoutView(theme, colors, session)
                : const SizedBox.shrink(),
      ),
    );
  }

  Widget _buildSuccessView(
    ThemeData theme,
    ColorScheme colors,
    VerifiedPaymentResult verified,
  ) {
    final payment = verified.payment;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.green.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.green.withValues(alpha: 0.35)),
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: Colors.green.shade700,
                foregroundColor: Colors.white,
                child: const Icon(Icons.check_rounded),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Fee Payment Verified',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: Colors.green.shade900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Receipt generated and fee balance updated.',
                      style: theme.textTheme.bodySmall?.copyWith(color: Colors.green.shade800),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                if (payment != null) ...[
                  _MetaRow(label: 'Receipt Number', value: payment.receiptNumber, mono: true),
                  _MetaRow(label: 'Paid Amount', value: formatInr(payment.amount), bold: true),
                  _MetaRow(
                    label: 'Method',
                    value: paymentMethodLabel(payment.paymentMethod),
                  ),
                  if (payment.transactionRef.isNotEmpty)
                    _MetaRow(
                      label: 'Gateway Reference',
                      value: payment.transactionRef,
                      mono: true,
                    ),
                ],
                _MetaRow(
                  label: 'Remaining Balance',
                  value: formatInr(verified.updatedOutstandingAmount),
                  bold: true,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: widget.onClose,
          child: const Text('Done'),
        ),
      ],
    );
  }

  Widget _buildCheckoutView(
    ThemeData theme,
    ColorScheme colors,
    OnlineCheckoutSession session,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colors.primary,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.onPrimary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.lock_outline, color: colors.onPrimary, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.schoolName.isEmpty ? 'Educript School' : widget.schoolName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: colors.onPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${session.provider} · ${session.environment} Checkout',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onPrimary.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                formatInr(session.amount),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: colors.onPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                _MetaRow(label: 'Merchant Order', value: session.merchantOrderId, mono: true),
                _MetaRow(label: 'Gateway Order', value: session.gatewayOrderId, mono: true),
                if (session.keyId.isNotEmpty)
                  _MetaRow(label: 'Gateway Key', value: session.keyId, mono: true),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (session.isTestSandbox) ...[
          Text(
            'Demo Payment Method',
            style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (label, icon) in _demoMethods)
                ChoiceChip(
                  avatar: Icon(icon, size: 16),
                  label: Text(label),
                  selected: _selectedDemoMethod == label,
                  onSelected: widget.submitting
                      ? null
                      : (_) => setState(() => _selectedDemoMethod = label),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.primaryContainer.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.verified_user_outlined, size: 18, color: colors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Test Sandbox Mode ($_selectedDemoMethod): Signs the payment payload with the school’s encrypted test secret and verifies the signature server-side before posting to your fee ledger.',
                    style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: widget.submitting ? null : () => widget.onSandboxComplete('SUCCESS'),
            icon: widget.submitting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.lock_outline, size: 18),
            label: Text('Pay ${formatInr(session.amount)} & Verify'),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed:
                      widget.submitting ? null : () => widget.onSandboxComplete('CANCELLED'),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(foregroundColor: colors.error),
                  onPressed: widget.submitting ? null : () => widget.onSandboxComplete('FAILED'),
                  child: const Text('Simulate Failure'),
                ),
              ),
            ],
          ),
        ] else ...[
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Enter the ${session.provider} payment ID and signature for Order ${session.gatewayOrderId} to verify server-side.',
                  style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _paymentIdController,
                  decoration: const InputDecoration(
                    labelText: 'Gateway Payment ID',
                    hintText: 'pay_xxxxxxxxxxxx',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Enter gateway payment ID' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _signatureController,
                  decoration: const InputDecoration(
                    labelText: 'Gateway Signature',
                    hintText: 'HMAC signature from checkout',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Enter gateway signature' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: widget.submitting ? null : widget.onClose,
                        child: const Text('Close'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        onPressed: widget.submitting
                            ? null
                            : () {
                                if (_formKey.currentState?.validate() == true) {
                                  widget.onManualVerify(
                                    _paymentIdController.text,
                                    _signatureController.text,
                                  );
                                }
                              },
                        child: const Text('Verify & Record'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({
    required this.label,
    required this.value,
    this.mono = false,
    this.bold = false,
  });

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
