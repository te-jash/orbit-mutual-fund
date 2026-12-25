import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:orbit_mutual_fund/core/errors/failures.dart';
import 'package:orbit_mutual_fund/features/authentication/domain/entities/auth_session.dart';
import 'package:orbit_mutual_fund/features/authentication/domain/repositories/auth_repository.dart';
import 'package:orbit_mutual_fund/features/authentication/presentation/bloc/login_cubit.dart';
import 'package:orbit_mutual_fund/features/calculator/domain/returns_calculator.dart';
import 'package:orbit_mutual_fund/features/calculator/presentation/cubit/calculator_cubit.dart';
import 'package:orbit_mutual_fund/features/transactions/domain/repositories/transactions_repository.dart';
import 'package:orbit_mutual_fund/features/transactions/presentation/bloc/transaction_history_bloc.dart';
import 'package:orbit_mutual_fund/shared/models/transaction_summary.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockTransactionsRepository extends Mock
    implements TransactionsRepository {}

void main() {
  group('LoginCubit', () {
    late MockAuthRepository authRepository;

    setUp(() {
      authRepository = MockAuthRepository();
    });

    blocTest<LoginCubit, LoginState>(
      'emits field validation errors without calling repository',
      build: () => LoginCubit(authRepository),
      act: (cubit) => cubit.submit(rawUsername: 'ab', rawPassword: '123'),
      expect: () => <LoginState>[
        const LoginState(
          usernameError: 'Username must be 4–30 characters',
          passwordError: 'Password must be at least 8 characters',
        ),
      ],
      verify: (_) {
        verifyNever(() => authRepository.login(
              username: any(named: 'username'),
              password: any(named: 'password'),
            ));
      },
    );

    blocTest<LoginCubit, LoginState>(
      'clears password flag on UnauthorizedFailure',
      setUp: () {
        when(() => authRepository.login(
              username: 'demo.investor',
              password: 'WrongPassword1',
            )).thenAnswer(
          (_) async => const Err<AuthSession>(UnauthorizedFailure()),
        );
      },
      build: () => LoginCubit(authRepository),
      act: (cubit) => cubit.submit(
        rawUsername: ' demo.investor ',
        rawPassword: 'WrongPassword1',
      ),
      expect: () => <dynamic>[
        isA<LoginState>().having((s) => s.isSubmitting, 'isSubmitting', true),
        isA<LoginState>()
            .having((s) => s.isSubmitting, 'isSubmitting', false)
            .having((s) => s.shouldClearPassword, 'shouldClearPassword', true)
            .having((s) => s.authError, 'authError', 'Invalid username or password'),
      ],
    );
  });

  group('TransactionHistoryBloc', () {
    late MockTransactionsRepository txnRepository;

    final page1 = List<TransactionSummary>.generate(
      10,
      (i) => TransactionSummary(
        transactionId: 'TXN_$i',
        schemeCode: 'S101',
        schemeName: 'Orbit Large Cap Fund',
        folioNumber: '1023456789',
        transactionType: 'SIP',
        transactionDate: '2026-11-${(20 - i).toString().padLeft(2, '0')}',
        amount: 5000,
        status: 'SUCCESS',
      ),
    );

    setUp(() {
      txnRepository = MockTransactionsRepository();
    });

    blocTest<TransactionHistoryBloc, TransactionHistoryState>(
      'preserves page 1 rows and emits PaginationError when page 2 fails',
      setUp: () {
        when(() => txnRepository.getTransactions(
              page: 1,
              pageSize: 10,
              typeFilter: null,
              statusFilter: null,
            )).thenAnswer(
          (_) async => Success<PaginatedTransactions>(
            PaginatedTransactions(
              page: 1,
              pageSize: 10,
              totalCount: 20,
              hasMore: true,
              items: page1,
            ),
          ),
        );
        when(() => txnRepository.getTransactions(
              page: 2,
              pageSize: 10,
              typeFilter: null,
              statusFilter: null,
            )).thenAnswer(
          (_) async => const Err<PaginatedTransactions>(ServerFailure()),
        );
      },
      build: () => TransactionHistoryBloc(txnRepository),
      act: (bloc) async {
        bloc.add(const TransactionHistoryRequested());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const TransactionNextPageRequested());
      },
      wait: const Duration(milliseconds: 20),
      expect: () => <dynamic>[
        isA<TransactionHistoryLoading>(),
        isA<TransactionHistoryLoaded>()
            .having((s) => s.items.length, 'items.length', 10)
            .having((s) => s.hasMore, 'hasMore', true),
        isA<TransactionHistoryLoadingMore>()
            .having((s) => s.items.length, 'items.length', 10),
        isA<TransactionHistoryPaginationError>()
            .having((s) => s.items.length, 'items.length', 10),
      ],
    );
  });

  group('CalculatorCubit', () {
    test('keeps SIP and Lumpsum inputs independent across mode switches', () {
      final cubit = CalculatorCubit();
      cubit.updateAmount('15000');
      cubit.selectMode(CalculatorMode.lumpsum);
      expect(cubit.state.active.rawAmount, '100000');
      cubit.updateAmount('250000');
      cubit.selectMode(CalculatorMode.sip);
      expect(cubit.state.active.rawAmount, '15000');
      cubit.close();
    });

    test('hides result when any input becomes invalid', () {
      final cubit = CalculatorCubit();
      expect(cubit.state.active.result, isNotNull);
      cubit.updateAmount('100');
      expect(cubit.state.active.result, isNull);
      expect(cubit.state.active.amountError, isNotNull);
      cubit.close();
    });
  });
}
