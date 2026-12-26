import 'package:flutter/material.dart';

String formatInr(double amount) {
  final negative = amount < 0;
  final fixed = amount.abs().toStringAsFixed(2);
  final parts = fixed.split('.');
  final whole = parts[0];
  final dec = parts[1];

  // Indian numbering system grouping (e.g. 1,23,456.00)
  final formattedWhole = whole.length <= 3
      ? whole
      : '${_groupIndianHundreds(whole.substring(0, whole.length - 3))},${whole.substring(whole.length - 3)}';

  return '${negative ? '-' : ''}₹$formattedWhole.$dec';
}

String _groupIndianHundreds(String prefix) {
  final buffer = StringBuffer();
  var count = 0;
  for (var i = prefix.length - 1; i >= 0; i--) {
    buffer.write(prefix[i]);
    count++;
    if (count == 2 && i != 0) {
      buffer.write(',');
      count = 0;
    }
  }
  return buffer.toString().split('').reversed.join();
}

String formatFeeDate(String iso) {
  if (iso.trim().isEmpty) return '—';
  final parsed = DateTime.tryParse(iso);
  if (parsed == null) return iso;
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final local = parsed.toLocal();
  return '${local.day.toString().padLeft(2, '0')} ${months[local.month - 1]} ${local.year}';
}

String paymentMethodLabel(String method) {
  return switch (method.toUpperCase()) {
    'ONLINE' => 'Online Gateway',
    'UPI' => 'UPI',
    'CARD' => 'Card',
    'NET_BANKING' => 'Net Banking',
    'CASH' => 'Cash',
    'CHEQUE' => 'Cheque',
    'BANK_TRANSFER' => 'Bank Transfer',
    _ => method.isEmpty ? 'Online' : method,
  };
}

class FeeStatusVisual {
  const FeeStatusVisual(this.background, this.foreground);

  final Color background;
  final Color foreground;
}

FeeStatusVisual feeStatusVisual(ColorScheme colors, String status) {
  return switch (status.toUpperCase()) {
    'PAID' || 'SUCCESS' || 'VERIFIED' => FeeStatusVisual(
        Colors.green.withValues(alpha: 0.14),
        Colors.green.shade800,
      ),
    'OVERDUE' || 'FAILED' => FeeStatusVisual(
        colors.errorContainer,
        colors.onErrorContainer,
      ),
    'PARTIAL' || 'PENDING' => FeeStatusVisual(
        Colors.amber.withValues(alpha: 0.18),
        Colors.amber.shade900,
      ),
    _ => FeeStatusVisual(
        colors.surfaceContainerHighest,
        colors.onSurfaceVariant,
      ),
  };
}
