import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:school_erp_app/core/network/api_exception.dart';
import 'package:school_erp_app/core/session/auth_session_cubit.dart';
import 'package:school_erp_app/features/leaves/data/leave_models.dart';
import 'package:school_erp_app/features/leaves/repository/leave_repository.dart';

class ApplyLeaveState extends Equatable {
  const ApplyLeaveState({
    this.loading = true,
    this.loadingBalances = false,
    this.submitting = false,
    this.loadError,
    this.submitError,
    this.options = const LeaveOptionsData(),
    this.balances = const [],
    this.applicantId = '',
    this.academicYearId = '',
    this.leaveTypeId = '',
    this.durationType = 'FULL_DAY',
    this.startDate = '',
    this.endDate = '',
    this.submitted = false,
    this.quotaWarning,
  });

  final bool loading;
  final bool loadingBalances;
  final bool submitting;
  final String? loadError;
  final String? submitError;
  final LeaveOptionsData options;
  final List<LeaveBalanceItem> balances;
  final String applicantId;
  final String academicYearId;
  final String leaveTypeId;
  final String durationType;
  final String startDate;
  final String endDate;
  final bool submitted;
  final String? quotaWarning;

  LeaveApplicantOption? get selectedApplicant {
    for (final item in options.applicants) {
      if (item.id == applicantId) return item;
    }
    return null;
  }

  LeaveTypeOption? get selectedLeaveType {
    for (final item in options.leaveTypes) {
      if (item.id == leaveTypeId) return item;
    }
    return null;
  }

  LeaveBalanceItem? get selectedBalance {
    for (final item in balances) {
      if (item.leaveTypeId == leaveTypeId) return item;
    }
    return null;
  }

  bool get allowHalfDay =>
      options.allowHalfDay &&
      (selectedLeaveType?.allowHalfDay ?? true) &&
      startDate.isNotEmpty &&
      startDate == endDate;

  ApplyLeaveState copyWith({
    bool? loading,
    bool? loadingBalances,
    bool? submitting,
    String? loadError,
    bool clearLoadError = false,
    String? submitError,
    bool clearSubmitError = false,
    LeaveOptionsData? options,
    List<LeaveBalanceItem>? balances,
    String? applicantId,
    String? academicYearId,
    String? leaveTypeId,
    String? durationType,
    String? startDate,
    String? endDate,
    bool? submitted,
    String? quotaWarning,
  }) {
    return ApplyLeaveState(
      loading: loading ?? this.loading,
      loadingBalances: loadingBalances ?? this.loadingBalances,
      submitting: submitting ?? this.submitting,
      loadError: clearLoadError ? null : (loadError ?? this.loadError),
      submitError: clearSubmitError ? null : (submitError ?? this.submitError),
      options: options ?? this.options,
      balances: balances ?? this.balances,
      applicantId: applicantId ?? this.applicantId,
      academicYearId: academicYearId ?? this.academicYearId,
      leaveTypeId: leaveTypeId ?? this.leaveTypeId,
      durationType: durationType ?? this.durationType,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      submitted: submitted ?? this.submitted,
      quotaWarning: quotaWarning ?? this.quotaWarning,
    );
  }

  @override
  List<Object?> get props => [
        loading,
        loadingBalances,
        submitting,
        loadError,
        submitError,
        options,
        balances,
        applicantId,
        academicYearId,
        leaveTypeId,
        durationType,
        startDate,
        endDate,
        submitted,
        quotaWarning,
      ];
}

class ApplyLeaveCubit extends Cubit<ApplyLeaveState> {
  ApplyLeaveCubit(this._repo, this._session)
      : super(
          ApplyLeaveState(
            startDate: _todayIso(),
            endDate: _todayIso(),
          ),
        );

  final LeaveRepository _repo;
  final AuthSessionCubit _session;

  static String _todayIso() {
    final now = DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<void> load() async {
    final session = _session.state.session;
    final profile = _session.state.profile;
    if (session == null || profile == null) return;

    emit(state.copyWith(loading: true, clearLoadError: true, clearSubmitError: true));
    try {
      final options = await _repo.fetchOptions(session);
      final canApplyForOthers = profile.hasPermission('leaves:create');
      bool isSelf(LeaveApplicantOption a) =>
          (profile.userId.isNotEmpty && a.id == profile.userId) ||
          (profile.email.isNotEmpty &&
              a.email.toLowerCase() == profile.email.toLowerCase());

      final rawEligible = canApplyForOthers
          ? options.applicants
          : options.applicants.where(isSelf).toList(growable: false);

      // Always place the signed-in user first so applying for oneself is the default.
      final selfMatches = rawEligible.where(isSelf).toList(growable: false);
      final others = rawEligible.where((a) => !isSelf(a)).toList(growable: false);
      final eligibleApplicants = [...selfMatches, ...others];

      final defaultApplicantId = selfMatches.isNotEmpty
          ? selfMatches.first.id
          : (eligibleApplicants.isNotEmpty ? eligibleApplicants.first.id : profile.userId);

      final defaultYearId = options.defaultAcademicYearId ??
          (options.academicYears.any((y) => y.isCurrent)
              ? options.academicYears.firstWhere((y) => y.isCurrent).id
              : (options.academicYears.isNotEmpty ? options.academicYears.first.id : ''));

      final defaultLeaveTypeId =
          options.leaveTypes.isNotEmpty ? options.leaveTypes.first.id : '';

      final filteredOptions = LeaveOptionsData(
        defaultAcademicYearId: options.defaultAcademicYearId,
        allowHalfDay: options.allowHalfDay,
        quotaEnforcement: options.quotaEnforcement,
        academicYears: options.academicYears,
        leaveTypes: options.leaveTypes,
        applicants: eligibleApplicants,
      );

      emit(
        state.copyWith(
          loading: false,
          options: filteredOptions,
          applicantId: defaultApplicantId,
          academicYearId: defaultYearId,
          leaveTypeId: defaultLeaveTypeId,
        ),
      );

      if (defaultApplicantId.isNotEmpty) {
        await _loadBalances(defaultApplicantId, defaultYearId);
      }
    } on ApiException catch (error) {
      emit(state.copyWith(loading: false, loadError: error.message));
    }
  }

  Future<void> _loadBalances(String applicantId, String academicYearId) async {
    final session = _session.state.session;
    if (session == null || applicantId.isEmpty) return;

    emit(state.copyWith(loadingBalances: true));
    try {
      final balances = await _repo.fetchApplicantBalance(
        session,
        applicantId,
        academicYearId: academicYearId,
      );
      emit(state.copyWith(loadingBalances: false, balances: balances));
    } on ApiException {
      emit(state.copyWith(loadingBalances: false, balances: const []));
    }
  }

  Future<void> selectApplicant(String applicantId) async {
    emit(state.copyWith(applicantId: applicantId, clearSubmitError: true));
    await _loadBalances(applicantId, state.academicYearId);
  }

  Future<void> selectAcademicYear(String academicYearId) async {
    emit(state.copyWith(academicYearId: academicYearId, clearSubmitError: true));
    await _loadBalances(state.applicantId, academicYearId);
  }

  void selectLeaveType(String leaveTypeId) {
    emit(
      state.copyWith(
        leaveTypeId: leaveTypeId,
        durationType: 'FULL_DAY',
        clearSubmitError: true,
      ),
    );
  }

  void setDateRange(String startDate, String endDate) {
    final nextEnd = endDate.compareTo(startDate) < 0 ? startDate : endDate;
    final keepHalfDay = startDate == nextEnd ? state.durationType : 'FULL_DAY';
    emit(
      state.copyWith(
        startDate: startDate,
        endDate: nextEnd,
        durationType: keepHalfDay,
        clearSubmitError: true,
      ),
    );
  }

  void setDurationType(String durationType) {
    emit(state.copyWith(durationType: durationType, clearSubmitError: true));
  }

  Future<void> submit({required String reason, String attachmentNote = ''}) async {
    if (state.submitting) return;
    final session = _session.state.session;
    if (session == null) return;

    if (state.applicantId.isEmpty) {
      emit(state.copyWith(submitError: 'No eligible staff profile was found for your account.'));
      return;
    }
    if (state.leaveTypeId.isEmpty) {
      emit(state.copyWith(submitError: 'Select a leave type.'));
      return;
    }

    emit(state.copyWith(submitting: true, clearSubmitError: true));
    try {
      final result = await _repo.applyLeave(
        session,
        applicantId: state.applicantId,
        leaveTypeId: state.leaveTypeId,
        academicYearId: state.academicYearId,
        locationId: state.selectedApplicant?.locationId,
        startDate: state.startDate,
        endDate: state.endDate,
        durationType: state.allowHalfDay ? state.durationType : 'FULL_DAY',
        reason: reason,
        attachmentNote: attachmentNote,
      );
      emit(
        state.copyWith(
          submitting: false,
          submitted: true,
          quotaWarning: result.quotaWarning,
        ),
      );
    } on ApiException catch (error) {
      emit(state.copyWith(submitting: false, submitError: error.message));
    }
  }
}
