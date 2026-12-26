import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:school_erp_app/core/network/api_exception.dart';
import 'package:school_erp_app/core/session/session.dart';
import 'package:school_erp_app/features/fees/data/fee_models.dart';
import 'package:school_erp_app/features/fees/repository/fee_repository.dart';
import 'package:school_erp_app/features/fees/services/razorpay_checkout_launcher.dart';

enum MyFeesTab { installments, heads, invoices, receipts }

class MyFeesState extends Equatable {
  const MyFeesState({
    this.loading = false,
    this.submitting = false,
    this.error = '',
    this.noticeMessage = '',
    this.dashboard,
    this.activeTab = MyFeesTab.installments,
    this.selectedInstallmentIds = const {},
    this.selectedItemIds = const {},
    this.customAmountText = '',
    this.checkoutSession,
    this.verifiedReceipt,
  });

  final bool loading;
  final bool submitting;
  final String error;
  final String noticeMessage;
  final MyFeesDashboard? dashboard;
  final MyFeesTab activeTab;
  final Set<String> selectedInstallmentIds;
  final Set<String> selectedItemIds;
  final String customAmountText;
  final OnlineCheckoutSession? checkoutSession;
  final VerifiedPaymentResult? verifiedReceipt;

  FeeAssignment? get assignment => dashboard?.primaryAssignment;
  ActivePaymentGateway? get activeGateway => dashboard?.activeGateway;

  double get computedPayable {
    final current = assignment;
    if (current == null || current.outstandingAmount <= 0) return 0;

    final custom = double.tryParse(customAmountText.trim());
    if (custom != null && custom > 0) {
      return roundCurrency(math.min(current.outstandingAmount, custom));
    }

    if (selectedInstallmentIds.isNotEmpty) {
      final sum = current.installments
          .where((inst) => selectedInstallmentIds.contains(inst.id))
          .fold<double>(0, (acc, inst) => acc + inst.remainingAmount);
      return roundCurrency(math.min(current.outstandingAmount, sum));
    }

    if (selectedItemIds.isNotEmpty) {
      final sum = current.items
          .where((item) => selectedItemIds.contains(item.id))
          .fold<double>(0, (acc, item) => acc + item.remainingAmount);
      return roundCurrency(math.min(current.outstandingAmount, sum));
    }

    return roundCurrency(current.outstandingAmount);
  }

  String get selectionSummary {
    if (customAmountText.trim().isNotEmpty &&
        (double.tryParse(customAmountText.trim()) ?? 0) > 0) {
      return 'Custom amount entered';
    }
    if (selectedInstallmentIds.isNotEmpty) {
      final count = selectedInstallmentIds.length;
      return '$count installment${count == 1 ? '' : 's'} selected';
    }
    if (selectedItemIds.isNotEmpty) {
      final count = selectedItemIds.length;
      return '$count fee head${count == 1 ? '' : 's'} selected';
    }
    return 'Full outstanding balance';
  }

  MyFeesState copyWith({
    bool? loading,
    bool? submitting,
    String? error,
    String? noticeMessage,
    MyFeesDashboard? dashboard,
    MyFeesTab? activeTab,
    Set<String>? selectedInstallmentIds,
    Set<String>? selectedItemIds,
    String? customAmountText,
    OnlineCheckoutSession? checkoutSession,
    bool clearCheckoutSession = false,
    VerifiedPaymentResult? verifiedReceipt,
    bool clearVerifiedReceipt = false,
  }) {
    return MyFeesState(
      loading: loading ?? this.loading,
      submitting: submitting ?? this.submitting,
      error: error ?? this.error,
      noticeMessage: noticeMessage ?? this.noticeMessage,
      dashboard: dashboard ?? this.dashboard,
      activeTab: activeTab ?? this.activeTab,
      selectedInstallmentIds: selectedInstallmentIds ?? this.selectedInstallmentIds,
      selectedItemIds: selectedItemIds ?? this.selectedItemIds,
      customAmountText: customAmountText ?? this.customAmountText,
      checkoutSession: clearCheckoutSession ? null : (checkoutSession ?? this.checkoutSession),
      verifiedReceipt: clearVerifiedReceipt ? null : (verifiedReceipt ?? this.verifiedReceipt),
    );
  }

  @override
  List<Object?> get props => [
        loading,
        submitting,
        error,
        noticeMessage,
        dashboard,
        activeTab,
        selectedInstallmentIds,
        selectedItemIds,
        customAmountText,
        checkoutSession,
        verifiedReceipt,
      ];
}

class MyFeesCubit extends Cubit<MyFeesState> {
  MyFeesCubit({
    required FeeRepository repository,
    required Session session,
    RazorpayCheckoutLauncher? razorpayLauncher,
  }) : this._internal(
          repository: repository,
          session: session,
          razorpayLauncher: razorpayLauncher,
        );

  MyFeesCubit._internal({
    required this._repository,
    required this._session,
    RazorpayCheckoutLauncher? razorpayLauncher,
  })  : _launcher = razorpayLauncher ?? RazorpayCheckoutLauncher(),
        super(const MyFeesState());

  final FeeRepository _repository;
  final Session _session;
  final RazorpayCheckoutLauncher _launcher;

  Future<void> load({bool silent = false}) async {
    if (!silent) {
      emit(state.copyWith(loading: true, error: ''));
    }
    try {
      final dashboard = await _repository.fetchMyFees(_session);
      emit(state.copyWith(loading: false, error: '', dashboard: dashboard));
    } catch (err) {
      emit(
        state.copyWith(
          loading: false,
          error: err is ApiException ? err.message : 'Unable to load your fee account.',
        ),
      );
    }
  }

  void selectTab(MyFeesTab tab) {
    emit(state.copyWith(activeTab: tab));
  }

  void toggleInstallment(String id) {
    final next = Set<String>.from(state.selectedInstallmentIds);
    if (!next.remove(id)) next.add(id);
    emit(
      state.copyWith(
        selectedInstallmentIds: next,
        selectedItemIds: const {},
        customAmountText: '',
        noticeMessage: '',
      ),
    );
  }

  void toggleHeadItem(String id) {
    final next = Set<String>.from(state.selectedItemIds);
    if (!next.remove(id)) next.add(id);
    emit(
      state.copyWith(
        selectedItemIds: next,
        selectedInstallmentIds: const {},
        customAmountText: '',
        noticeMessage: '',
      ),
    );
  }

  void updateCustomAmount(String value) {
    emit(
      state.copyWith(
        customAmountText: value,
        selectedInstallmentIds: const {},
        selectedItemIds: const {},
        noticeMessage: '',
      ),
    );
  }

  void clearSelection() {
    emit(
      state.copyWith(
        selectedInstallmentIds: const {},
        selectedItemIds: const {},
        customAmountText: '',
      ),
    );
  }

  void dismissCheckoutModal() {
    if (state.submitting) return;
    emit(state.copyWith(clearCheckoutSession: true, clearVerifiedReceipt: true));
  }

  void clearNotice() {
    if (state.noticeMessage.isEmpty) return;
    emit(state.copyWith(noticeMessage: ''));
  }

  Future<void> startOnlinePayment() async {
    final assignment = state.assignment;
    final amount = state.computedPayable;
    if (assignment == null || amount <= 0) {
      emit(state.copyWith(noticeMessage: 'Select a pending installment or enter a valid amount.'));
      return;
    }

    emit(
      state.copyWith(
        submitting: true,
        noticeMessage: '',
        clearVerifiedReceipt: true,
        clearCheckoutSession: true,
      ),
    );

    try {
      final checkout = await _repository.initiateOnlinePayment(
        _session,
        assignmentId: assignment.id,
        amount: amount,
        selectedInstallmentIds: state.selectedInstallmentIds.toList(growable: false),
        selectedItemIds: state.selectedItemIds.toList(growable: false),
      );

      // If backend created a real Razorpay order (PROVIDER_HOSTED) on a mobile device,
      // launch the native Razorpay Checkout sheet and verify signature server-side.
      if (checkout.isProviderHosted &&
          checkout.provider.toUpperCase() == 'RAZORPAY' &&
          _launcher.isSupported) {
        final dashboard = state.dashboard;
        final result = await _launcher.openCheckout(
          keyId: checkout.keyId,
          orderId: checkout.gatewayOrderId,
          amountPaise: checkout.amountPaise,
          currency: checkout.currency,
          schoolName: dashboard?.school?.name ?? 'Educript School',
          description: 'Fee Payment (${checkout.merchantOrderId})',
          customerName: dashboard?.student?.name ?? checkout.customerName,
          customerEmail: dashboard?.student?.email ?? checkout.customerEmail,
          customerPhone: dashboard?.student?.phone ?? '',
        );

        if (result.outcome == RazorpayCheckoutOutcome.success) {
          final verified = await _repository.verifyOnlinePayment(
            _session,
            transactionId: checkout.transactionId,
            gatewayOrderId: result.orderId.isNotEmpty ? result.orderId : checkout.gatewayOrderId,
            gatewayPaymentId: result.paymentId,
            gatewaySignature: result.signature,
            outcome: 'SUCCESS',
          );
          if (verified.verified) {
            emit(
              state.copyWith(
                submitting: false,
                verifiedReceipt: verified,
                selectedInstallmentIds: const {},
                selectedItemIds: const {},
                customAmountText: '',
                noticeMessage: 'Payment verified and receipt generated!',
              ),
            );
            await load(silent: true);
            return;
          }
        } else if (result.outcome == RazorpayCheckoutOutcome.failed ||
            result.outcome == RazorpayCheckoutOutcome.cancelled) {
          final outcomeCode =
              result.outcome == RazorpayCheckoutOutcome.cancelled ? 'CANCELLED' : 'FAILED';
          await _repository.verifyOnlinePayment(
            _session,
            transactionId: checkout.transactionId,
            gatewayOrderId: checkout.gatewayOrderId,
            outcome: outcomeCode,
            failureReason: result.errorMessage,
          );
          emit(
            state.copyWith(
              submitting: false,
              noticeMessage: result.errorMessage.isNotEmpty
                  ? result.errorMessage
                  : 'Payment ${outcomeCode.toLowerCase()}.',
            ),
          );
          await load(silent: true);
          return;
        }
      }

      // TEST_SANDBOX (Razorpay demo account) or web/manual fallback opens our interactive checkout sheet.
      emit(state.copyWith(submitting: false, checkoutSession: checkout));
    } catch (err) {
      emit(
        state.copyWith(
          submitting: false,
          noticeMessage:
              err is ApiException ? err.message : 'Unable to initiate online fee payment.',
        ),
      );
    }
  }

  Future<void> completeSandboxCheckout(String outcome) async {
    final session = state.checkoutSession;
    if (session == null || state.submitting) return;

    emit(state.copyWith(submitting: true, noticeMessage: ''));
    try {
      if (outcome != 'SUCCESS') {
        await _repository.verifyOnlinePayment(
          _session,
          transactionId: session.transactionId,
          gatewayOrderId: session.gatewayOrderId,
          outcome: outcome,
          failureReason: 'Student ${outcome.toLowerCase()} test checkout in mobile app.',
        );
        emit(
          state.copyWith(
            submitting: false,
            clearCheckoutSession: true,
            noticeMessage: 'Online payment marked ${outcome.toLowerCase()}.',
          ),
        );
        await load(silent: true);
        return;
      }

      final authRes = await _repository.authorizeSandboxPayment(
        _session,
        transactionId: session.transactionId,
        outcome: 'SUCCESS',
      );

      final verifyRes = await _repository.verifyOnlinePayment(
        _session,
        transactionId: session.transactionId,
        gatewayOrderId: authRes.gatewayOrderId,
        gatewayPaymentId: authRes.gatewayPaymentId,
        gatewaySignature: authRes.gatewaySignature,
        outcome: 'SUCCESS',
      );

      if (verifyRes.verified) {
        emit(
          state.copyWith(
            submitting: false,
            clearCheckoutSession: true,
            verifiedReceipt: verifyRes,
            selectedInstallmentIds: const {},
            selectedItemIds: const {},
            customAmountText: '',
            noticeMessage: 'Payment verified and receipt generated!',
          ),
        );
        await load(silent: true);
      } else {
        emit(
          state.copyWith(
            submitting: false,
            noticeMessage: 'Payment could not be verified.',
          ),
        );
      }
    } catch (err) {
      emit(
        state.copyWith(
          submitting: false,
          noticeMessage: err is ApiException ? err.message : 'Payment verification failed.',
        ),
      );
    }
  }

  Future<void> submitManualVerification({
    required String paymentId,
    required String signature,
  }) async {
    final session = state.checkoutSession;
    if (session == null || state.submitting) return;

    emit(state.copyWith(submitting: true, noticeMessage: ''));
    try {
      final verifyRes = await _repository.verifyOnlinePayment(
        _session,
        transactionId: session.transactionId,
        gatewayOrderId: session.gatewayOrderId,
        gatewayPaymentId: paymentId.trim(),
        gatewaySignature: signature.trim(),
        outcome: 'SUCCESS',
      );
      if (verifyRes.verified) {
        emit(
          state.copyWith(
            submitting: false,
            clearCheckoutSession: true,
            verifiedReceipt: verifyRes,
            selectedInstallmentIds: const {},
            selectedItemIds: const {},
            customAmountText: '',
            noticeMessage: 'Payment verified and receipt generated!',
          ),
        );
        await load(silent: true);
      }
    } catch (err) {
      emit(
        state.copyWith(
          submitting: false,
          noticeMessage:
              err is ApiException ? err.message : 'Server-side signature verification failed.',
        ),
      );
    }
  }
}
