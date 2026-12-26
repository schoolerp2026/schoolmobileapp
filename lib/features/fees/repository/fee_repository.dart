import 'package:school_erp_app/core/network/api_client.dart';
import 'package:school_erp_app/core/session/session.dart';
import 'package:school_erp_app/features/fees/data/fee_models.dart';

class FeeRepository {
  FeeRepository(this._api);

  final ApiClient _api;

  Future<MyFeesDashboard> fetchMyFees(Session session) async {
    final data = await _api.get('fees/my', session: session);
    return MyFeesDashboard.fromJson(_asMap(data));
  }

  Future<OnlineCheckoutSession> initiateOnlinePayment(
    Session session, {
    required String assignmentId,
    required double amount,
    List<String> selectedInstallmentIds = const [],
    List<String> selectedItemIds = const [],
  }) async {
    final data = await _api.post(
      'fees/online/initiate',
      session: session,
      body: {
        'assignmentId': assignmentId,
        'amount': roundCurrency(amount),
        'selectedInstallmentIds': selectedInstallmentIds,
        'selectedItemIds': selectedItemIds,
      },
    );
    return OnlineCheckoutSession.fromJson(_asMap(data));
  }

  Future<SandboxAuthResult> authorizeSandboxPayment(
    Session session, {
    required String transactionId,
    String outcome = 'SUCCESS',
  }) async {
    final data = await _api.post(
      'fees/online/sandbox-authorize',
      session: session,
      body: {
        'transactionId': transactionId,
        'outcome': outcome,
      },
    );
    return SandboxAuthResult.fromJson(_asMap(data));
  }

  Future<VerifiedPaymentResult> verifyOnlinePayment(
    Session session, {
    required String transactionId,
    required String gatewayOrderId,
    String? gatewayPaymentId,
    String? gatewaySignature,
    String outcome = 'SUCCESS',
    String? failureReason,
  }) async {
    final data = await _api.post(
      'fees/online/verify',
      session: session,
      body: {
        'transactionId': transactionId,
        'gatewayOrderId': gatewayOrderId,
        'gatewayPaymentId': ?gatewayPaymentId,
        'gatewaySignature': ?gatewaySignature,
        'outcome': outcome,
        if (failureReason != null && failureReason.isNotEmpty)
          'failureReason': failureReason,
      },
    );
    return VerifiedPaymentResult.fromJson(_asMap(data));
  }

  Map<String, Object?> _asMap(Object? value) =>
      value is Map<String, Object?> ? value : const {};
}
