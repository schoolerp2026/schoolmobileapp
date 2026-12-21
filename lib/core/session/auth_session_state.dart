import 'package:equatable/equatable.dart';
import 'package:school_erp_app/core/session/session.dart';
import 'package:school_erp_app/features/auth/data/user_profile.dart';

/// `unknown` only while the saved session is being read at launch (splash screen).
enum AuthStatus { unknown, unauthenticated, authenticated }

class AuthSessionState extends Equatable {
  const AuthSessionState.unknown()
      : status = AuthStatus.unknown,
        session = null,
        profile = null,
        notice = null;

  /// [notice] is a message for the sign-in screen, for example "session expired".
  const AuthSessionState.unauthenticated({this.notice})
      : status = AuthStatus.unauthenticated,
        session = null,
        profile = null;

  const AuthSessionState.authenticated(Session this.session, UserProfile this.profile)
      : status = AuthStatus.authenticated,
        notice = null;

  final AuthStatus status;
  final Session? session;
  final UserProfile? profile;
  final String? notice;

  @override
  List<Object?> get props => [status, session, profile, notice];
}
