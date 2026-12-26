import 'dart:async';
import 'package:school_erp_app/features/academics/pages/academics_page.dart';
import 'package:school_erp_app/features/employee_attendance/pages/attendance_page.dart';
import 'package:school_erp_app/features/fees/pages/my_fees_page.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:school_erp_app/app/routes.dart';
import 'package:school_erp_app/core/session/auth_session_cubit.dart';
import 'package:school_erp_app/core/session/auth_session_state.dart';
import 'package:school_erp_app/features/auth/pages/login_page.dart';
import 'package:school_erp_app/features/home/pages/home_page.dart';
import 'package:school_erp_app/features/leaves/pages/apply_leave_page.dart';
import 'package:school_erp_app/features/leaves/pages/leave_balance_page.dart';
import 'package:school_erp_app/features/leaves/pages/leave_calendar_page.dart';
import 'package:school_erp_app/features/leaves/pages/leave_history_page.dart';
import 'package:school_erp_app/features/leaves/pages/leave_holidays_page.dart';
import 'package:school_erp_app/features/leaves/pages/leave_types_page.dart';

/// Route graph with the sign-in guard. The guard reads [AuthSessionCubit.state] and runs again
/// whenever the cubit emits (refreshListenable), so sign in, sign out and an expired session all
/// move the user to the right screen from this one place.
GoRouter buildRouter(AuthSessionCubit auth) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: _StreamListenable(auth.stream),
    redirect: (context, state) => authRedirect(auth.state.status, state.matchedLocation),
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (_, _) => const _SplashPage()),
      GoRoute(path: AppRoutes.login, builder: (_, _) => const LoginPage()),
      GoRoute(path: AppRoutes.attendance,
        redirect: (_, _) => auth.state.profile?.isEmployee == true ? null : AppRoutes.home,
        builder: (_, _) => const AttendancePage()),
      GoRoute(path: AppRoutes.home, builder: (_, _) => const HomePage()),
      GoRoute(
        path: AppRoutes.academics,
        builder: (_, state) => AcademicsPage(
          initialTab: AcademicsPage.parseTab(state.uri.queryParameters['tab']),
        ),
      ),
      GoRoute(path: AppRoutes.myFees, builder: (_, _) => const MyFeesPage()),
      GoRoute(path: AppRoutes.leaveApply, builder: (_, _) => const ApplyLeavePage()),
      GoRoute(path: AppRoutes.leaveHistory, builder: (_, _) => const LeaveHistoryPage()),
      GoRoute(
        path: AppRoutes.leaveRequests,
        builder: (_, _) => const LeaveHistoryPage(team: true),
      ),
      GoRoute(
        path: AppRoutes.leaveBalances,
        redirect: (_, _) => auth.state.profile?.isStudent == true ? AppRoutes.home : null,
        builder: (_, _) => const LeaveBalancePage(),
      ),
      GoRoute(
        path: AppRoutes.leaveTypes,
        redirect: (_, _) => auth.state.profile?.isStudent == true ? AppRoutes.home : null,
        builder: (_, _) => const LeaveTypesPage(),
      ),
      GoRoute(
        path: AppRoutes.leaveCalendar,
        redirect: (_, _) => auth.state.profile?.isStudent == true ? AppRoutes.home : null,
        builder: (_, _) => const LeaveCalendarPage(),
      ),
      GoRoute(
        path: AppRoutes.leaveHolidays,
        builder: (_, _) => const LeaveHolidaysPage(),
      ),
    ],
  );
}

/// Pure, so it can be unit tested without building any screen.
String? authRedirect(AuthStatus status, String location) {
  final onLoginPage = location == AppRoutes.login;
  switch (status) {
    case AuthStatus.unknown:
      return location == AppRoutes.splash ? null : AppRoutes.splash;
    case AuthStatus.unauthenticated:
      return onLoginPage ? null : AppRoutes.login;
    case AuthStatus.authenticated:
      return onLoginPage || location == AppRoutes.splash ? AppRoutes.home : null;
  }
}

class _StreamListenable extends ChangeNotifier {
  _StreamListenable(Stream<Object?> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<Object?> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

/// Shown for the moment it takes to read the saved session.
class _SplashPage extends StatelessWidget {
  const _SplashPage();

  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: CircularProgressIndicator()));
}
