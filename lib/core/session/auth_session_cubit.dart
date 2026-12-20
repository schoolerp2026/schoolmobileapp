import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:school_erp_app/core/network/api_exception.dart';
import 'package:school_erp_app/core/session/auth_session_state.dart';
import 'package:school_erp_app/core/session/session.dart';
import 'package:school_erp_app/features/auth/data/user_profile.dart';
import 'package:school_erp_app/features/auth/repository/auth_repository.dart';

/// App-wide sign-in state. The router listens to it (app/router.dart).
class AuthSessionCubit extends Cubit<AuthSessionState> {
  AuthSessionCubit(this._auth) : super(const AuthSessionState.unknown());

  final AuthRepository _auth;

  Session? get session => state.session;

  /// Runs once at launch: reads the saved session and decides which screen to show.
  Future<void> restore() async {
    final saved = await _auth.restoreSession();
    emit(
      saved == null
          ? const AuthSessionState.unauthenticated()
          : AuthSessionState.authenticated(saved.session, saved.profile),
    );
  }

  void signedIn(Session session, UserProfile profile) =>
      emit(AuthSessionState.authenticated(session, profile));

  /// Reloads `/auth/me` so role, permission, designation and location updates appear at once.
  Future<String?> refreshProfile() async {
    final current = state.session;
    if (current == null) return null;
    try {
      final profile = await _auth.loadProfile(current);
      emit(AuthSessionState.authenticated(current, profile));
      return null;
    } on ApiException catch (error) {
      if (error.kind == ApiErrorKind.unauthorized || error.kind == ApiErrorKind.rejected) {
        await expire();
      }
      return error.message;
    }
  }

  Future<void> signOut() async {
    final current = state.session;
    if (current != null) await _auth.logout(current);
    emit(const AuthSessionState.unauthenticated());
  }

  /// Called by ApiClient on a 401.
  Future<void> expire() async {
    if (state.status != AuthStatus.authenticated) return;
    await _auth.clearSession();
    emit(const AuthSessionState.unauthenticated(notice: ApiException.sessionExpiredMessage));
  }
}
