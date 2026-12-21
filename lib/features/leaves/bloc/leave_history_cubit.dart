import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:school_erp_app/core/network/api_exception.dart';
import 'package:school_erp_app/core/session/auth_session_cubit.dart';
import 'package:school_erp_app/features/leaves/data/leave_models.dart';
import 'package:school_erp_app/features/leaves/repository/leave_repository.dart';

class LeaveHistoryState extends Equatable {
  const LeaveHistoryState({
    this.loading = true,
    this.error,
    this.actionError,
    this.cancellingId,
    this.statusFilter = 'ALL',
    this.items = const [],
  });

  final bool loading;
  final String? error;
  final String? actionError;
  final String? cancellingId;
  final String statusFilter;
  final List<LeaveApplicationRecord> items;

  LeaveHistoryState copyWith({
    bool? loading,
    String? error,
    bool clearError = false,
    String? actionError,
    bool clearActionError = false,
    String? cancellingId,
    bool clearCancellingId = false,
    String? statusFilter,
    List<LeaveApplicationRecord>? items,
  }) {
    return LeaveHistoryState(
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
      actionError: clearActionError ? null : (actionError ?? this.actionError),
      cancellingId: clearCancellingId ? null : (cancellingId ?? this.cancellingId),
      statusFilter: statusFilter ?? this.statusFilter,
      items: items ?? this.items,
    );
  }

  @override
  List<Object?> get props => [
        loading,
        error,
        actionError,
        cancellingId,
        statusFilter,
        items,
      ];
}

class LeaveHistoryCubit extends Cubit<LeaveHistoryState> {
  LeaveHistoryCubit(this._repo, this._session, {this.team = false})
      : super(const LeaveHistoryState());

  final LeaveRepository _repo;
  final AuthSessionCubit _session;
  final bool team;

  Future<void> load({String? statusFilter}) async {
    final session = _session.state.session;
    if (session == null) return;

    final nextFilter = statusFilter ?? state.statusFilter;
    emit(
      state.copyWith(
        loading: state.items.isEmpty,
        statusFilter: nextFilter,
        clearError: true,
        clearActionError: true,
      ),
    );
    try {
      final items = team
          ? await _repo.fetchTeamLeaves(session, status: nextFilter)
          : await _repo.fetchMyLeaves(session, status: nextFilter);
      emit(state.copyWith(loading: false, items: items));
    } on ApiException catch (error) {
      emit(state.copyWith(loading: false, error: error.message));
    }
  }

  Future<bool> cancelLeave(String leaveId) async {
    final session = _session.state.session;
    if (session == null || state.cancellingId != null) return false;

    emit(state.copyWith(cancellingId: leaveId, clearActionError: true));
    try {
      await _repo.cancelLeave(session, leaveId);
      emit(state.copyWith(clearCancellingId: true));
      await load();
      return true;
    } on ApiException catch (error) {
      emit(state.copyWith(clearCancellingId: true, actionError: error.message));
      return false;
    }
  }
}
