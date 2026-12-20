import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:school_erp_app/core/network/api_exception.dart';
import 'package:school_erp_app/core/session/auth_session_cubit.dart';
import 'package:school_erp_app/core/session/auth_session_state.dart';
import 'package:school_erp_app/core/session/session.dart';
import 'package:school_erp_app/features/auth/bloc/login_cubit.dart';
import 'package:school_erp_app/features/auth/data/user_profile.dart';
import 'package:school_erp_app/features/auth/repository/auth_repository.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  const session = Session(accessToken: 'access', refreshToken: 'refresh');
  const profile = UserProfile(
    firstName: 'Asha',
    lastName: 'Rao',
    email: 'asha@school.edu',
    userType: 'STAFF',
    schoolName: 'Sunrise School',
    roleNames: ['School Admin'],
  );

  late _MockAuthRepository auth;
  late AuthSessionCubit sessionCubit;

  setUp(() {
    auth = _MockAuthRepository();
    sessionCubit = AuthSessionCubit(auth);
  });

  tearDown(() => sessionCubit.close());

  blocTest<LoginCubit, LoginState>(
    'signs in and hands the session to the app-wide cubit',
    build: () {
      when(
        () => auth.login(
          email: any(named: 'email'),
          password: any(named: 'password'),
          schoolCode: any(named: 'schoolCode'),
        ),
      ).thenAnswer((_) async => (session: session, profile: profile));
      return LoginCubit(auth, sessionCubit);
    },
    act: (cubit) => cubit.submit(schoolCode: 'SCH1', email: 'asha@school.edu', password: 'Secret123'),
    expect: () => [const LoginState(submitting: true), const LoginState()],
    verify: (_) {
      expect(sessionCubit.state.status, AuthStatus.authenticated);
      expect(sessionCubit.state.profile, profile);
    },
  );

  blocTest<LoginCubit, LoginState>(
    'shows the server message when sign in is rejected',
    build: () {
      when(
        () => auth.login(
          email: any(named: 'email'),
          password: any(named: 'password'),
          schoolCode: any(named: 'schoolCode'),
        ),
      ).thenThrow(const ApiException('Invalid email or password', kind: ApiErrorKind.rejected));
      return LoginCubit(auth, sessionCubit);
    },
    act: (cubit) => cubit.submit(schoolCode: 'SCH1', email: 'asha@school.edu', password: 'wrong'),
    expect: () => [const LoginState(submitting: true), const LoginState(error: 'Invalid email or password')],
    verify: (_) => expect(sessionCubit.state.status, AuthStatus.unknown),
  );
}
