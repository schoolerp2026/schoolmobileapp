import 'package:school_erp_app/features/academics/repository/academics_repository.dart';
import 'package:school_erp_app/features/academics/repository/teaching_materials_repository.dart';
import 'package:school_erp_app/features/employee_attendance/repository/attendance_repository.dart';
import 'package:school_erp_app/features/fees/repository/fee_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:school_erp_app/app/router.dart';
import 'package:school_erp_app/core/config/app_config.dart';
import 'package:school_erp_app/core/network/api_client.dart';
import 'package:school_erp_app/core/session/auth_session_cubit.dart';
import 'package:school_erp_app/core/storage/session_store.dart';
import 'package:school_erp_app/core/theme/app_theme.dart';
import 'package:school_erp_app/features/auth/repository/auth_repository.dart';
import 'package:school_erp_app/features/leaves/repository/leave_repository.dart';

/// Everything the app talks to, so tests can pass fakes.
class AppDependencies {
  AppDependencies({required this.api, required this.sessionStore});

  factory AppDependencies.create() =>
      AppDependencies(api: ApiClient(), sessionStore: SecureSessionStore());

  final ApiClient api;
  final SessionStore sessionStore;
}

class SchoolErpApp extends StatefulWidget {
  const SchoolErpApp({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<SchoolErpApp> createState() => _SchoolErpAppState();
}

class _SchoolErpAppState extends State<SchoolErpApp> {
  late final AuthRepository _authRepository;
  late final LeaveRepository _leaveRepository;
  late final AuthSessionCubit _authCubit;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    final deps = widget.dependencies;
    _authRepository = AuthRepository(deps.api, deps.sessionStore);
    _leaveRepository = LeaveRepository(deps.api);
    _authCubit = AuthSessionCubit(_authRepository);
    deps.api.onUnauthorized = _authCubit.expire;
    _router = buildRouter(_authCubit);
    // The splash stays until the saved session has been checked.
    _authCubit.restore();
  }

  @override
  void dispose() {
    widget.dependencies.api.onUnauthorized = null;
    _router.dispose();
    _authCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: _authRepository),
        RepositoryProvider.value(value: _leaveRepository),
        RepositoryProvider(create: (_) => AttendanceRepository(widget.dependencies.api)),
        RepositoryProvider(create: (_) => AcademicsRepository(widget.dependencies.api)),
        RepositoryProvider(create: (_) => TeachingMaterialsRepository(widget.dependencies.api)),
        RepositoryProvider(create: (_) => FeeRepository(widget.dependencies.api)),
      ],
      child: MultiBlocProvider(
        providers: [BlocProvider.value(value: _authCubit)],
        child: MaterialApp.router(
          title: AppConfig.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.system,
          routerConfig: _router,
        ),
      ),
    );
  }
}
