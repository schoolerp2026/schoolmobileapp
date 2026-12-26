import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

enum RazorpayCheckoutOutcome { success, failed, cancelled, unsupported }

class RazorpayCheckoutResult {
  const RazorpayCheckoutResult({
    required this.outcome,
    this.paymentId = '',
    this.orderId = '',
    this.signature = '',
    this.errorMessage = '',
  });

  final RazorpayCheckoutOutcome outcome;
  final String paymentId;
  final String orderId;
  final String signature;
  final String errorMessage;
}

/// Thin wrapper over `razorpay_flutter` so mobile native checkout can be swapped or mocked in tests
/// and gracefully reports `unsupported` on Flutter Web.
class RazorpayCheckoutLauncher {
  bool get isSupported => !kIsWeb;

  Future<RazorpayCheckoutResult> openCheckout({
    required String keyId,
    required String orderId,
    required int amountPaise,
    required String currency,
    required String schoolName,
    required String description,
    String customerName = '',
    String customerEmail = '',
    String customerPhone = '',
  }) async {
    if (!isSupported) {
      return const RazorpayCheckoutResult(
        outcome: RazorpayCheckoutOutcome.unsupported,
        errorMessage: 'Native Razorpay checkout is available on Android/iOS devices.',
      );
    }

    final completer = Completer<RazorpayCheckoutResult>();
    final razorpay = Razorpay();

    void finish(RazorpayCheckoutResult result) {
      if (!completer.isCompleted) {
        completer.complete(result);
      }
      razorpay.clear();
    }

    razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, (PaymentSuccessResponse response) {
      finish(
        RazorpayCheckoutResult(
          outcome: RazorpayCheckoutOutcome.success,
          paymentId: response.paymentId ?? '',
          orderId: (response.orderId?.isNotEmpty ?? false) ? response.orderId! : orderId,
          signature: response.signature ?? '',
        ),
      );
    });

    razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, (PaymentFailureResponse response) {
      final isCancelled = response.code == Razorpay.PAYMENT_CANCELLED;
      finish(
        RazorpayCheckoutResult(
          outcome: isCancelled
              ? RazorpayCheckoutOutcome.cancelled
              : RazorpayCheckoutOutcome.failed,
          orderId: orderId,
          errorMessage: response.message?.trim().isNotEmpty == true
              ? response.message!.trim()
              : (isCancelled ? 'Payment cancelled by user.' : 'Razorpay payment failed.'),
        ),
      );
    });

    razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, (ExternalWalletResponse response) {
      // External wallet flow completes asynchronously or falls back to cancellation if dismissed.
    });

    try {
      razorpay.open({
        'key': keyId,
        'amount': amountPaise,
        'order_id': orderId,
        'name': schoolName.isEmpty ? 'Educript School' : schoolName,
        'description': description,
        'currency': currency.isEmpty ? 'INR' : currency,
        'prefill': {
          if (customerName.isNotEmpty) 'name': customerName,
          if (customerEmail.isNotEmpty) 'email': customerEmail,
          if (customerPhone.isNotEmpty) 'contact': customerPhone,
        },
        'theme': {'color': '#0D9488'},
      });
    } catch (err) {
      finish(
        RazorpayCheckoutResult(
          outcome: RazorpayCheckoutOutcome.failed,
          orderId: orderId,
          errorMessage: err.toString(),
        ),
      );
    }

    return completer.future;
  }
}
