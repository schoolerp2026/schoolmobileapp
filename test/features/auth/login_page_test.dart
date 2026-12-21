import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:school_erp_app/core/session/auth_session_cubit.dart';
import 'package:school_erp_app/core/session/session.dart';
import 'package:school_erp_app/features/auth/data/user_profile.dart';
import 'package:school_erp_app/features/auth/pages/login_page.dart';
import 'package:school_erp_app/features/auth/repository/auth_repository.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  testWidgets('allows signing in without entering School Code', (tester) async {
    final repo = _MockAuthRepository();
    final sessionCubit = AuthSessionCubit(repo);
    const session = Session(accessToken: 'access', refreshToken: 'refresh');
    const profile = UserProfile(
      firstName: 'Riya',
      lastName: 'Sen',
      email: 'teacher.sch0021@educript.local',
      userType: 'STAFF',
      schoolName: 'Subhasgram Vidyalaya',
    );

    when(
      () => repo.login(
        email: 'teacher.sch0021@educript.local',
        password: 'Teacher@1234',
        schoolCode: '',
      ),
    ).thenAnswer((_) async => (session: session, profile: profile));

    await tester.pumpWidget(
      MaterialApp(
        home: RepositoryProvider<AuthRepository>.value(
          value: repo,
          child: BlocProvider<AuthSessionCubit>.value(
            value: sessionCubit,
            child: const LoginPage(),
          ),
        ),
      ),
    );

    expect(find.text('School Code (Optional)'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'teacher.sch0021@educript.local');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'Teacher@1234');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();

    verify(
      () => repo.login(
        email: 'teacher.sch0021@educript.local',
        password: 'Teacher@1234',
        schoolCode: '',
      ),
    ).called(1);

    await sessionCubit.close();
  });
}
