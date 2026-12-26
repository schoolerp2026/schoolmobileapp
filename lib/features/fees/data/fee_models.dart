import 'package:equatable/equatable.dart';

double _asDouble(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

int _asInt(Object? value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

String _asString(Object? value) => value?.toString() ?? '';

Map<String, Object?> _asMap(Object? value) =>
    value is Map<String, Object?> ? value : const {};

List<Map<String, Object?>> _asMapList(Object? value) {
  if (value is! List<Object?>) return const [];
  return [
    for (final item in value)
      if (item is Map<String, Object?>) item,
  ];
}

double roundCurrency(double value) => (value * 100).roundToDouble() / 100;

/// School contact metadata returned by `GET /fees/my`.
class FeeSchoolInfo extends Equatable {
  const FeeSchoolInfo({
    required this.id,
    required this.name,
    this.code = '',
    this.phone = '',
    this.email = '',
    this.address = '',
  });

  factory FeeSchoolInfo.fromJson(Map<String, Object?> json) {
    return FeeSchoolInfo(
      id: _asString(json['id']),
      name: _asString(json['name']),
      code: _asString(json['code']),
      phone: _asString(json['phone']),
      email: _asString(json['email']),
      address: _asString(json['address']),
    );
  }

  final String id;
  final String name;
  final String code;
  final String phone;
  final String email;
  final String address;

  @override
  List<Object?> get props => [id, name, code, phone, email, address];
}

/// Student summary returned by `GET /fees/my`.
class FeeStudentInfo extends Equatable {
  const FeeStudentInfo({
    required this.id,
    required this.name,
    this.email = '',
    this.phone = '',
    this.admissionNo = '',
    this.guardianName = '',
  });

  factory FeeStudentInfo.fromJson(Map<String, Object?> json) {
    return FeeStudentInfo(
      id: _asString(json['id']),
      name: _asString(json['name']),
      email: _asString(json['email']),
      phone: _asString(json['phone']),
      admissionNo: _asString(json['admissionNo']),
      guardianName: _asString(json['guardianName']),
    );
  }

  final String id;
  final String name;
  final String email;
  final String phone;
  final String admissionNo;
  final String guardianName;

  @override
  List<Object?> get props => [id, name, email, phone, admissionNo, guardianName];
}

/// Active payment gateway configured for the school in Settings -> Payment Gateways.
class ActivePaymentGateway extends Equatable {
  const ActivePaymentGateway({
    required this.id,
    required this.provider,
    required this.label,
    required this.displayName,
    required this.environment,
    this.keyId = '',
    this.connectionStatus = '',
  });

  factory ActivePaymentGateway.fromJson(Map<String, Object?> json) {
    final provider = _asString(json['provider']);
    final label = _asString(json['label']);
    return ActivePaymentGateway(
      id: _asString(json['id']),
      provider: provider,
      label: label.isEmpty ? provider : label,
      displayName: _asString(json['displayName']).isEmpty
          ? (label.isEmpty ? provider : label)
          : _asString(json['displayName']),
      environment: _asString(json['environment']),
      keyId: _asString(json['keyId']),
      connectionStatus: _asString(json['connectionStatus']),
    );
  }

  final String id;
  final String provider;
  final String label;
  final String displayName;
  final String environment;
  final String keyId;
  final String connectionStatus;

  bool get isRazorpay => provider.toUpperCase() == 'RAZORPAY';
  bool get isTestMode => environment.toUpperCase() == 'TEST';

  @override
  List<Object?> get props => [
        id,
        provider,
        label,
        displayName,
        environment,
        keyId,
        connectionStatus,
      ];
}

/// One installment (monthly, quarterly, or custom schedule) on the student's fee assignment.
class FeeInstallment extends Equatable {
  const FeeInstallment({
    required this.id,
    required this.title,
    required this.sequenceNo,
    required this.amount,
    required this.paidAmount,
    this.lateFeeAmount = 0,
    this.dueDate = '',
    this.status = 'PENDING',
  });

  factory FeeInstallment.fromJson(Map<String, Object?> json) {
    return FeeInstallment(
      id: _asString(json['id']),
      title: _asString(json['title']),
      sequenceNo: _asInt(json['sequenceNo']),
      amount: _asDouble(json['amount']),
      paidAmount: _asDouble(json['paidAmount']),
      lateFeeAmount: _asDouble(json['lateFeeAmount']),
      dueDate: _asString(json['dueDate']),
      status: _asString(json['status']).isEmpty ? 'PENDING' : _asString(json['status']),
    );
  }

  final String id;
  final String title;
  final int sequenceNo;
  final double amount;
  final double paidAmount;
  final double lateFeeAmount;
  final String dueDate;
  final String status;

  double get totalDue => roundCurrency(amount + lateFeeAmount);

  double get remainingAmount {
    final rem = roundCurrency(totalDue - paidAmount);
    return rem > 0 ? rem : 0;
  }

  bool get isPaid => status.toUpperCase() == 'PAID' || remainingAmount <= 0.01;

  @override
  List<Object?> get props => [
        id,
        title,
        sequenceNo,
        amount,
        paidAmount,
        lateFeeAmount,
        dueDate,
        status,
      ];
}

/// Individual fee head line item (Tuition Fee, Transport Fee, Computer Fee, etc.).
class FeeHeadItem extends Equatable {
  const FeeHeadItem({
    required this.id,
    required this.title,
    required this.itemType,
    required this.amount,
    required this.paidAmount,
    this.dueDate = '',
    this.isOptional = false,
  });

  factory FeeHeadItem.fromJson(Map<String, Object?> json) {
    return FeeHeadItem(
      id: _asString(json['id']),
      title: _asString(json['title']),
      itemType: _asString(json['itemType']),
      amount: _asDouble(json['amount']),
      paidAmount: _asDouble(json['paidAmount']),
      dueDate: _asString(json['dueDate']),
      isOptional: json['isOptional'] == true,
    );
  }

  final String id;
  final String title;
  final String itemType;
  final double amount;
  final double paidAmount;
  final String dueDate;
  final bool isOptional;

  double get remainingAmount {
    final rem = roundCurrency(amount - paidAmount);
    return rem > 0 ? rem : 0;
  }

  bool get isPaid => remainingAmount <= 0.01;

  @override
  List<Object?> get props => [id, title, itemType, amount, paidAmount, dueDate, isOptional];
}

/// Generated fee invoice on the student's assignment.
class FeeInvoice extends Equatable {
  const FeeInvoice({
    required this.id,
    required this.invoiceNumber,
    required this.status,
    required this.issueDate,
    required this.dueDate,
    required this.totalPayable,
    required this.paidAmount,
    required this.remainingAmount,
  });

  factory FeeInvoice.fromJson(Map<String, Object?> json) {
    return FeeInvoice(
      id: _asString(json['id']),
      invoiceNumber: _asString(json['invoiceNumber']),
      status: _asString(json['status']),
      issueDate: _asString(json['issueDate']),
      dueDate: _asString(json['dueDate']),
      totalPayable: _asDouble(json['totalPayable']),
      paidAmount: _asDouble(json['paidAmount']),
      remainingAmount: _asDouble(json['remainingAmount']),
    );
  }

  final String id;
  final String invoiceNumber;
  final String status;
  final String issueDate;
  final String dueDate;
  final double totalPayable;
  final double paidAmount;
  final double remainingAmount;

  @override
  List<Object?> get props => [
        id,
        invoiceNumber,
        status,
        issueDate,
        dueDate,
        totalPayable,
        paidAmount,
        remainingAmount,
      ];
}

/// Recorded fee payment / receipt entry.
class FeePaymentRecord extends Equatable {
  const FeePaymentRecord({
    required this.id,
    required this.receiptNumber,
    required this.amount,
    required this.paymentDate,
    required this.paymentMethod,
    this.transactionRef = '',
    this.remarks = '',
    this.isReversal = false,
  });

  factory FeePaymentRecord.fromJson(Map<String, Object?> json) {
    return FeePaymentRecord(
      id: _asString(json['id']),
      receiptNumber: _asString(json['receiptNumber']),
      amount: _asDouble(json['amount']),
      paymentDate: _asString(json['paymentDate']),
      paymentMethod: _asString(json['paymentMethod']),
      transactionRef: _asString(json['transactionRef']),
      remarks: _asString(json['remarks']),
      isReversal: json['isReversal'] == true,
    );
  }

  final String id;
  final String receiptNumber;
  final double amount;
  final String paymentDate;
  final String paymentMethod;
  final String transactionRef;
  final String remarks;
  final bool isReversal;

  @override
  List<Object?> get props => [
        id,
        receiptNumber,
        amount,
        paymentDate,
        paymentMethod,
        transactionRef,
        remarks,
        isReversal,
      ];
}

/// One student fee assignment containing installments, fee heads, invoices, and payments.
class FeeAssignment extends Equatable {
  const FeeAssignment({
    required this.id,
    required this.netPayable,
    required this.paidAmount,
    required this.outstandingAmount,
    required this.paymentStatus,
    this.academicYearName = '',
    this.className = '',
    this.section = '',
    this.installments = const [],
    this.items = const [],
    this.invoices = const [],
    this.payments = const [],
  });

  factory FeeAssignment.fromJson(Map<String, Object?> json) {
    final year = _asMap(json['academicYear']);
    final cls = _asMap(json['schoolClass']);
    return FeeAssignment(
      id: _asString(json['id']),
      netPayable: _asDouble(json['netPayable']),
      paidAmount: _asDouble(json['paidAmount']),
      outstandingAmount: _asDouble(json['outstandingAmount']),
      paymentStatus: _asString(json['paymentStatus']),
      academicYearName: _asString(year['name']),
      className: _asString(cls['name']),
      section: _asString(cls['section']),
      installments: [
        for (final row in _asMapList(json['installments'])) FeeInstallment.fromJson(row),
      ],
      items: [
        for (final row in _asMapList(json['items'])) FeeHeadItem.fromJson(row),
      ],
      invoices: [
        for (final row in _asMapList(json['invoices'])) FeeInvoice.fromJson(row),
      ],
      payments: [
        for (final row in _asMapList(json['payments'])) FeePaymentRecord.fromJson(row),
      ],
    );
  }

  final String id;
  final double netPayable;
  final double paidAmount;
  final double outstandingAmount;
  final String paymentStatus;
  final String academicYearName;
  final String className;
  final String section;
  final List<FeeInstallment> installments;
  final List<FeeHeadItem> items;
  final List<FeeInvoice> invoices;
  final List<FeePaymentRecord> payments;

  String get classLabel => section.isEmpty ? className : '$className - $section';

  @override
  List<Object?> get props => [
        id,
        netPayable,
        paidAmount,
        outstandingAmount,
        paymentStatus,
        academicYearName,
        className,
        section,
        installments,
        items,
        invoices,
        payments,
      ];
}

/// Complete response from `GET /fees/my`.
class MyFeesDashboard extends Equatable {
  const MyFeesDashboard({
    this.school,
    this.student,
    this.activeGateway,
    this.assignments = const [],
  });

  factory MyFeesDashboard.fromJson(Map<String, Object?> json) {
    final schoolMap = _asMap(json['school']);
    final studentMap = _asMap(json['student']);
    final gatewayMap = _asMap(json['activeGateway']);
    return MyFeesDashboard(
      school: schoolMap.isNotEmpty ? FeeSchoolInfo.fromJson(schoolMap) : null,
      student: studentMap.isNotEmpty ? FeeStudentInfo.fromJson(studentMap) : null,
      activeGateway:
          gatewayMap.isNotEmpty ? ActivePaymentGateway.fromJson(gatewayMap) : null,
      assignments: [
        for (final row in _asMapList(json['assignments'])) FeeAssignment.fromJson(row),
      ],
    );
  }

  final FeeSchoolInfo? school;
  final FeeStudentInfo? student;
  final ActivePaymentGateway? activeGateway;
  final List<FeeAssignment> assignments;

  FeeAssignment? get primaryAssignment => assignments.isNotEmpty ? assignments.first : null;

  @override
  List<Object?> get props => [school, student, activeGateway, assignments];
}

/// Checkout session created by `POST /fees/online/initiate`.
class OnlineCheckoutSession extends Equatable {
  const OnlineCheckoutSession({
    required this.transactionId,
    required this.merchantOrderId,
    required this.gatewayOrderId,
    required this.provider,
    required this.environment,
    required this.amount,
    required this.currency,
    required this.checkoutMode,
    this.keyId = '',
    this.amountPaise = 0,
    this.customerName = '',
    this.customerEmail = '',
  });

  factory OnlineCheckoutSession.fromJson(Map<String, Object?> json) {
    final payload = _asMap(json['checkoutPayload']);
    final amount = _asDouble(json['amount']);
    final parsedPaise = _asInt(payload['amountPaise']);
    return OnlineCheckoutSession(
      transactionId: _asString(json['transactionId']),
      merchantOrderId: _asString(json['merchantOrderId']),
      gatewayOrderId: _asString(json['gatewayOrderId']),
      provider: _asString(json['provider']),
      environment: _asString(json['environment']),
      amount: amount,
      currency: _asString(json['currency']).isEmpty ? 'INR' : _asString(json['currency']),
      checkoutMode: _asString(json['checkoutMode']),
      keyId: _asString(payload['keyId']),
      amountPaise: parsedPaise > 0 ? parsedPaise : (amount * 100).round(),
      customerName: _asString(payload['customerName']),
      customerEmail: _asString(payload['customerEmail']),
    );
  }

  final String transactionId;
  final String merchantOrderId;
  final String gatewayOrderId;
  final String provider;
  final String environment;
  final double amount;
  final String currency;
  final String checkoutMode;
  final String keyId;
  final int amountPaise;
  final String customerName;
  final String customerEmail;

  bool get isTestSandbox => checkoutMode == 'TEST_SANDBOX';
  bool get isProviderHosted => checkoutMode == 'PROVIDER_HOSTED';

  @override
  List<Object?> get props => [
        transactionId,
        merchantOrderId,
        gatewayOrderId,
        provider,
        environment,
        amount,
        currency,
        checkoutMode,
        keyId,
        amountPaise,
        customerName,
        customerEmail,
      ];
}

/// Signed callback credentials returned by `POST /fees/online/sandbox-authorize`.
class SandboxAuthResult extends Equatable {
  const SandboxAuthResult({
    required this.transactionId,
    required this.gatewayOrderId,
    required this.gatewayPaymentId,
    required this.gatewaySignature,
    required this.outcome,
  });

  factory SandboxAuthResult.fromJson(Map<String, Object?> json) {
    return SandboxAuthResult(
      transactionId: _asString(json['transactionId']),
      gatewayOrderId: _asString(json['gatewayOrderId']),
      gatewayPaymentId: _asString(json['gatewayPaymentId']),
      gatewaySignature: _asString(json['gatewaySignature']),
      outcome: _asString(json['outcome']),
    );
  }

  final String transactionId;
  final String gatewayOrderId;
  final String gatewayPaymentId;
  final String gatewaySignature;
  final String outcome;

  @override
  List<Object?> get props => [
        transactionId,
        gatewayOrderId,
        gatewayPaymentId,
        gatewaySignature,
        outcome,
      ];
}

/// Server-verified receipt response returned by `POST /fees/online/verify`.
class VerifiedPaymentResult extends Equatable {
  const VerifiedPaymentResult({
    required this.verified,
    this.duplicatePrevented = false,
    this.payment,
    this.updatedOutstandingAmount = 0,
  });

  factory VerifiedPaymentResult.fromJson(Map<String, Object?> json) {
    final paymentMap = _asMap(json['payment']);
    final assignmentMap = _asMap(json['assignment']);
    return VerifiedPaymentResult(
      verified: json['verified'] == true,
      duplicatePrevented: json['duplicatePrevented'] == true,
      payment: paymentMap.isNotEmpty ? FeePaymentRecord.fromJson(paymentMap) : null,
      updatedOutstandingAmount: _asDouble(assignmentMap['outstandingAmount']),
    );
  }

  final bool verified;
  final bool duplicatePrevented;
  final FeePaymentRecord? payment;
  final double updatedOutstandingAmount;

  @override
  List<Object?> get props => [verified, duplicatePrevented, payment, updatedOutstandingAmount];
}
