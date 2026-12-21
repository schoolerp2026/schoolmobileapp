import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:school_erp_app/core/network/api_exception.dart';
import 'package:school_erp_app/core/session/auth_session_cubit.dart';
import 'package:school_erp_app/features/auth/repository/auth_repository.dart';

class LoginState extends Equatable {
  const LoginState({this.submitting = false, this.error});

  final bool submitting;
  final String? error;

  @override
  List<Object?> get props => [submitting, error];
}

/// Drives the sign-in form. On success it hands the session to [AuthSessionCubit], and the
/// router then moves to Home on its own.
class LoginCubit extends Cubit<LoginState> {
  LoginCubit(this._auth, this._session) : super(const LoginState());

  final AuthRepository _auth;
  final AuthSessionCubit _session;

  Future<void> submit({
    String schoolCode = '',
    required String email,
    required String password,
  }) async {
    if (state.submitting) return;
    emit(const LoginState(submitting: true));
    try {
      final user = await _auth.login(email: email, password: password, schoolCode: schoolCode);
      _session.signedIn(user.session, user.profile);
      emit(const LoginState());
    } on ApiException catch (error) {
      emit(LoginState(error: error.message));
    }
  }
}
