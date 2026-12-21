import 'package:flutter_test/flutter_test.dart';
import 'package:school_erp_app/app/router.dart';
import 'package:school_erp_app/app/routes.dart';
import 'package:school_erp_app/core/session/auth_session_state.dart';

void main() {
  group('authRedirect', () {
    test('keeps the splash screen while the saved session is being read', () {
      expect(authRedirect(AuthStatus.unknown, AppRoutes.splash), isNull);
      expect(authRedirect(AuthStatus.unknown, AppRoutes.home), AppRoutes.splash);
    });

    test('sends signed-out users to the login page', () {
      expect(authRedirect(AuthStatus.unauthenticated, AppRoutes.home), AppRoutes.login);
      expect(authRedirect(AuthStatus.unauthenticated, AppRoutes.login), isNull);
    });

    test('sends signed-in users away from the splash and login pages', () {
      expect(authRedirect(AuthStatus.authenticated, AppRoutes.splash), AppRoutes.home);
      expect(authRedirect(AuthStatus.authenticated, AppRoutes.login), AppRoutes.home);
      expect(authRedirect(AuthStatus.authenticated, AppRoutes.home), isNull);
    });
  });
}
