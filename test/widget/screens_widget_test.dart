import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:orbit_mutual_fund/core/constants/app_strings.dart';
import 'package:orbit_mutual_fund/core/errors/failures.dart';
import 'package:orbit_mutual_fund/core/theme/app_theme.dart';
import 'package:orbit_mutual_fund/features/authentication/domain/entities/auth_session.dart';
import 'package:orbit_mutual_fund/features/authentication/domain/repositories/auth_repository.dart';
import 'package:orbit_mutual_fund/features/authentication/presentation/bloc/login_cubit.dart';
import 'package:orbit_mutual_fund/features/authentication/presentation/pages/login_page.dart';
import 'package:orbit_mutual_fund/features/calculator/presentation/cubit/calculator_cubit.dart';
import 'package:orbit_mutual_fund/features/calculator/presentation/pages/calculator_page.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  final getIt = GetIt.instance;

  tearDown(() async {
    await getIt.reset();
  });

  testWidgets('LoginPage validates inputs and toggles password visibility',
      (tester) async {
    final mockRepo = MockAuthRepository();
    when(() => mockRepo.login(
          username: any(named: 'username'),
          password: any(named: 'password'),
        )).thenAnswer(
      (_) async => const Err<AuthSession>(UnauthorizedFailure()),
    );

    getIt.registerFactory<LoginCubit>(() => LoginCubit(mockRepo));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const LoginPage(),
      ),
    );

    await tester.tap(find.text(AppStrings.loginButton));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.usernameEmptyError), findsOneWidget);
    expect(find.text(AppStrings.passwordEmptyError), findsOneWidget);

    // Toggle password visibility icon.
    await tester.tap(find.byIcon(Icons.visibility_outlined));
    await tester.pump();
    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
  });

  testWidgets('CalculatorPage shows default SIP estimate and exact disclaimer',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: BlocProvider<CalculatorCubit>(
          create: (_) => CalculatorCubit(),
          child: const CalculatorPage(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Default PDF case: SIP 10,000, 12%, 10 years -> ₹23,23,391
    expect(find.text('₹23,23,391'), findsOneWidget);
    expect(find.text('₹12,00,000'), findsOneWidget);
    expect(find.text('₹11,23,391'), findsOneWidget);
    expect(find.text(AppStrings.calculatorDisclaimer), findsOneWidget);
  });
}
