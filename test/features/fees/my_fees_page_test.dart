import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:school_erp_app/core/session/auth_session_cubit.dart';
import 'package:school_erp_app/core/session/session.dart';
import 'package:school_erp_app/features/auth/data/user_profile.dart';
import 'package:school_erp_app/features/auth/repository/auth_repository.dart';
import 'package:school_erp_app/features/fees/data/fee_models.dart';
import 'package:school_erp_app/features/fees/pages/my_fees_page.dart';
import 'package:school_erp_app/features/fees/repository/fee_repository.dart';
import 'package:school_erp_app/features/fees/services/razorpay_checkout_launcher.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockFeeRepository extends Mock implements FeeRepository {}

class _MockRazorpayLauncher extends Mock implements RazorpayCheckoutLauncher {}

void main() {
  const session = Session(accessToken: 'token', refreshToken: 'refresh');
  const studentProfile = UserProfile(
    userId: 'student-1',
    firstName: 'Ananya',
    lastName: 'Chatterjee',
    email: 'ananya@subvid.edu.in',
    userType: 'STUDENT',
    schoolName: 'Subhasgram Vidyalaya',
    schoolCode: 'SCH0021',
    permissions: ['homework:read', 'syllabus:read', 'exams:read'],
  );

  MyFeesDashboard buildDashboard({double paidAmount = 2000, double outstanding = 4000, bool hasGateway = true}) {
    return MyFeesDashboard(
      school: const FeeSchoolInfo(
        id: 'sch-1',
        name: 'Subhasgram Vidyalaya',
        code: 'SCH0021',
      ),
      student: const FeeStudentInfo(
        id: 'student-1',
        name: 'Ananya Chatterjee',
        email: 'ananya@subvid.edu.in',
        phone: '+919830510001',
        admissionNo: 'ADM-001',
      ),
      activeGateway: hasGateway
          ? const ActivePaymentGateway(
              id: 'gw-1',
              provider: 'RAZORPAY',
              label: 'Razorpay',
              displayName: 'Razorpay',
              environment: 'TEST',
              keyId: 'rzp_test_demo123',
              connectionStatus: 'CONNECTED',
            )
          : null,
      assignments: [
        FeeAssignment(
          id: 'assign-1',
          netPayable: 6000,
          paidAmount: paidAmount,
          outstandingAmount: outstanding,
          paymentStatus: outstanding <= 0 ? 'PAID' : 'PARTIAL',
          academicYearName: '2026-27',
          className: 'Class 8',
          section: 'A',
          installments: [
            const FeeInstallment(
              id: 'inst-1',
              title: 'November Monthly Fee',
              sequenceNo: 1,
              amount: 2000,
              paidAmount: 2000,
              dueDate: '2026-11-10T00:00:00.000Z',
              status: 'PAID',
            ),
            FeeInstallment(
              id: 'inst-2',
              title: 'December Monthly Fee',
              sequenceNo: 2,
              amount: 2000,
              paidAmount: outstanding <= 2000 ? 2000 : 0,
              dueDate: '2026-12-10T00:00:00.000Z',
              status: outstanding <= 2000 ? 'PAID' : 'OVERDUE',
            ),
            const FeeInstallment(
              id: 'inst-3',
              title: 'January Monthly Fee',
              sequenceNo: 3,
              amount: 2000,
              paidAmount: 0,
              dueDate: '2027-01-10T00:00:00.000Z',
              status: 'PENDING',
            ),
          ],
          items: const [
            FeeHeadItem(
              id: 'item-1',
              title: 'Monthly Tuition Fee',
              itemType: 'BASE_HEAD',
              amount: 6000,
              paidAmount: 2000,
            ),
          ],
          payments: [
            const FeePaymentRecord(
              id: 'pay-1',
              receiptNumber: 'RCPT-0001',
              amount: 2000,
              paymentDate: '2026-11-05T10:00:00.000Z',
              paymentMethod: 'ONLINE',
              transactionRef: 'pay_nov_001',
              remarks: 'Online payment via RAZORPAY (TEST)',
            ),
            if (paidAmount >= 4000)
              const FeePaymentRecord(
                id: 'pay-2',
                receiptNumber: 'RCPT-0002',
                amount: 2000,
                paymentDate: '2026-12-25T10:00:00.000Z',
                paymentMethod: 'ONLINE',
                transactionRef: 'razorpay_pay_dec002',
                remarks: 'Online payment via RAZORPAY (TEST)',
              ),
          ],
        ),
      ],
    );
  }

  Widget wrapPage({
    required FeeRepository feeRepo,
    RazorpayCheckoutLauncher? launcher,
  }) {
    final authRepo = _MockAuthRepository();
    final authCubit = AuthSessionCubit(authRepo);
    authCubit.signedIn(session, studentProfile);
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<FeeRepository>.value(value: feeRepo),
        BlocProvider.value(value: authCubit),
      ],
      child: MaterialApp(home: MyFeesPage(razorpayLauncher: launcher)),
    );
  }

  testWidgets('student selects monthly installment and pays via Razorpay TEST_SANDBOX', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final feeRepo = _MockFeeRepository();
    var calls = 0;
    when(() => feeRepo.fetchMyFees(session)).thenAnswer((_) async {
      calls++;
      return calls == 1
          ? buildDashboard(paidAmount: 2000, outstanding: 4000)
          : buildDashboard(paidAmount: 4000, outstanding: 2000);
    });
    when(
      () => feeRepo.initiateOnlinePayment(
        session,
        assignmentId: 'assign-1',
        amount: 2000,
        selectedInstallmentIds: ['inst-2'],
        selectedItemIds: [],
      ),
    ).thenAnswer(
      (_) async => const OnlineCheckoutSession(
        transactionId: 'tx-1',
        merchantOrderId: 'ORD-123',
        gatewayOrderId: 'razorpay_order_demo1',
        provider: 'RAZORPAY',
        environment: 'TEST',
        amount: 2000,
        currency: 'INR',
        checkoutMode: 'TEST_SANDBOX',
        keyId: 'rzp_test_demo123',
        amountPaise: 200000,
      ),
    );
    when(
      () => feeRepo.authorizeSandboxPayment(
        session,
        transactionId: 'tx-1',
        outcome: 'SUCCESS',
      ),
    ).thenAnswer(
      (_) async => const SandboxAuthResult(
        transactionId: 'tx-1',
        gatewayOrderId: 'razorpay_order_demo1',
        gatewayPaymentId: 'razorpay_pay_dec002',
        gatewaySignature: 'sig_abc',
        outcome: 'SUCCESS',
      ),
    );
    when(
      () => feeRepo.verifyOnlinePayment(
        session,
        transactionId: 'tx-1',
        gatewayOrderId: 'razorpay_order_demo1',
        gatewayPaymentId: 'razorpay_pay_dec002',
        gatewaySignature: 'sig_abc',
        outcome: 'SUCCESS',
      ),
    ).thenAnswer(
      (_) async => const VerifiedPaymentResult(
        verified: true,
        payment: FeePaymentRecord(
          id: 'pay-2',
          receiptNumber: 'RCPT-0002',
          amount: 2000,
          paymentDate: '2026-12-25T10:00:00.000Z',
          paymentMethod: 'ONLINE',
          transactionRef: 'razorpay_pay_dec002',
        ),
        updatedOutstandingAmount: 2000,
      ),
    );

    await tester.pumpWidget(wrapPage(feeRepo: feeRepo));
    await tester.pumpAndSettle();

    expect(find.text('Razorpay active (TEST mode)'), findsOneWidget);
    expect(find.text('December Monthly Fee'), findsOneWidget);
    expect(find.text('Full outstanding balance'), findsOneWidget);

    await tester.tap(find.text('December Monthly Fee'));
    await tester.pumpAndSettle();
    expect(find.text('1 installment selected'), findsOneWidget);

    await tester.tap(find.text('Pay via Razorpay'));
    await tester.pumpAndSettle();

    expect(find.text('RAZORPAY · TEST Checkout'), findsOneWidget);
    expect(find.text('Pay ₹2,000.00 & Verify'), findsOneWidget);

    await tester.tap(find.text('Pay ₹2,000.00 & Verify'));
    await tester.pumpAndSettle();

    expect(find.text('Fee Payment Verified'), findsOneWidget);
    expect(find.text('RCPT-0002'), findsOneWidget);
  });

  testWidgets('launches native Razorpay checkout when backend returns PROVIDER_HOSTED', (
    tester,
  ) async {
    final feeRepo = _MockFeeRepository();
    final launcher = _MockRazorpayLauncher();
    when(() => launcher.isSupported).thenReturn(true);
    when(
      () => launcher.openCheckout(
        keyId: 'rzp_test_livekey',
        orderId: 'order_rzp_001',
        amountPaise: 400000,
        currency: 'INR',
        schoolName: 'Subhasgram Vidyalaya',
        description: 'Fee Payment (ORD-999)',
        customerName: 'Ananya Chatterjee',
        customerEmail: 'ananya@subvid.edu.in',
        customerPhone: '+919830510001',
      ),
    ).thenAnswer(
      (_) async => const RazorpayCheckoutResult(
        outcome: RazorpayCheckoutOutcome.success,
        paymentId: 'pay_native_001',
        orderId: 'order_rzp_001',
        signature: 'sig_native_001',
      ),
    );

    when(() => feeRepo.fetchMyFees(session))
        .thenAnswer((_) async => buildDashboard(paidAmount: 2000, outstanding: 4000));
    when(
      () => feeRepo.initiateOnlinePayment(
        session,
        assignmentId: 'assign-1',
        amount: 4000,
        selectedInstallmentIds: [],
        selectedItemIds: [],
      ),
    ).thenAnswer(
      (_) async => const OnlineCheckoutSession(
        transactionId: 'tx-hosted',
        merchantOrderId: 'ORD-999',
        gatewayOrderId: 'order_rzp_001',
        provider: 'RAZORPAY',
        environment: 'TEST',
        amount: 4000,
        currency: 'INR',
        checkoutMode: 'PROVIDER_HOSTED',
        keyId: 'rzp_test_livekey',
        amountPaise: 400000,
      ),
    );
    when(
      () => feeRepo.verifyOnlinePayment(
        session,
        transactionId: 'tx-hosted',
        gatewayOrderId: 'order_rzp_001',
        gatewayPaymentId: 'pay_native_001',
        gatewaySignature: 'sig_native_001',
        outcome: 'SUCCESS',
      ),
    ).thenAnswer(
      (_) async => const VerifiedPaymentResult(
        verified: true,
        payment: FeePaymentRecord(
          id: 'pay-3',
          receiptNumber: 'RCPT-0003',
          amount: 4000,
          paymentDate: '2026-12-25T10:00:00.000Z',
          paymentMethod: 'ONLINE',
          transactionRef: 'pay_native_001',
        ),
        updatedOutstandingAmount: 0,
      ),
    );

    await tester.pumpWidget(wrapPage(feeRepo: feeRepo, launcher: launcher));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pay via Razorpay'));
    await tester.pumpAndSettle();

    verify(
      () => feeRepo.verifyOnlinePayment(
        session,
        transactionId: 'tx-hosted',
        gatewayOrderId: 'order_rzp_001',
        gatewayPaymentId: 'pay_native_001',
        gatewaySignature: 'sig_native_001',
        outcome: 'SUCCESS',
      ),
    ).called(1);
    expect(find.text('Fee Payment Verified'), findsOneWidget);
    expect(find.text('RCPT-0003'), findsOneWidget);
  });

  testWidgets('disables pay button when school has no active gateway configured', (
    tester,
  ) async {
    final feeRepo = _MockFeeRepository();
    when(() => feeRepo.fetchMyFees(session))
        .thenAnswer((_) async => buildDashboard(hasGateway: false));

    await tester.pumpWidget(wrapPage(feeRepo: feeRepo));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Online payment is not configured yet. Ask your school admin to enable Razorpay in Settings.',
      ),
      findsOneWidget,
    );
    expect(find.text('Gateway Unavailable'), findsOneWidget);
  });
}
