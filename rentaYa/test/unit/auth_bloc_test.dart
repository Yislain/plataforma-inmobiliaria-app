import 'package:bloc_test/bloc_test.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rentaya/features/auth/data/auth_repository.dart';
import 'package:rentaya/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:rentaya/features/auth/presentation/bloc/auth_event.dart';
import 'package:rentaya/features/auth/presentation/bloc/auth_state.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockUser extends Mock implements User {}

void main() {
  late MockAuthRepository mockAuthRepository;
  late MockUser mockUser;

  setUp(() {
    mockAuthRepository = MockAuthRepository();
    mockUser = MockUser();
    when(() => mockAuthRepository.currentRole).thenReturn('inquilino');
  });

  group('AuthBloc', () {
    test('el estado inicial es AuthInitial', () {
      final bloc = AuthBloc(authRepository: mockAuthRepository);
      expect(bloc.state, AuthInitial());
      bloc.close();
    });

    blocTest<AuthBloc, AuthState>(
      'emite [AuthLoading, AuthAuthenticated] cuando LoginRequested tiene éxito',
      build: () {
        when(
          () => mockAuthRepository.signInWithEmailAndPassword(
            'test@rentaya.com',
            '123456',
          ),
        ).thenAnswer((_) async => mockUser);
        when(() => mockAuthRepository.currentRole).thenReturn('inquilino');
        return AuthBloc(authRepository: mockAuthRepository);
      },
      act: (bloc) =>
          bloc.add(const LoginRequested('test@rentaya.com', '123456')),
      expect: () => [
        AuthLoading(),
        AuthAuthenticated(user: mockUser, role: 'inquilino'),
      ],
      verify: (_) {
        verify(
          () => mockAuthRepository.signInWithEmailAndPassword(
            'test@rentaya.com',
            '123456',
          ),
        ).called(1);
      },
    );

    blocTest<AuthBloc, AuthState>(
      'emite [AuthLoading, AuthError] cuando signIn devuelve null',
      build: () {
        when(
          () => mockAuthRepository.signInWithEmailAndPassword(any(), any()),
        ).thenAnswer((_) async => null);
        return AuthBloc(authRepository: mockAuthRepository);
      },
      act: (bloc) =>
          bloc.add(const LoginRequested('test@rentaya.com', '123456')),
      expect: () => [
        AuthLoading(),
        const AuthError('No se pudo iniciar sesión.'),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emite [AuthLoading, AuthError] cuando LoginRequested lanza una excepción',
      build: () {
        when(
          () => mockAuthRepository.signInWithEmailAndPassword(any(), any()),
        ).thenThrow(Exception('Correo o contraseña incorrectos.'));
        return AuthBloc(authRepository: mockAuthRepository);
      },
      act: (bloc) =>
          bloc.add(const LoginRequested('mal@rentaya.com', 'wrong')),
      expect: () => [
        AuthLoading(),
        const AuthError('Correo o contraseña incorrectos.'),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emite [AuthLoading, AuthAuthenticated] cuando RegisterRequested crea un propietario',
      build: () {
        when(
          () => mockAuthRepository.createUserWithEmailAndPassword(
            'owner@rentaya.com',
            '123456',
            role: 'propietario',
            name: 'Carlos',
          ),
        ).thenAnswer((_) async => mockUser);
        when(() => mockAuthRepository.currentRole).thenReturn('propietario');
        return AuthBloc(authRepository: mockAuthRepository);
      },
      act: (bloc) => bloc.add(
        const RegisterRequested(
          'owner@rentaya.com',
          '123456',
          role: 'propietario',
          name: 'Carlos',
        ),
      ),
      expect: () => [
        AuthLoading(),
        AuthAuthenticated(user: mockUser, role: 'propietario'),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emite [AuthLoading, AuthError] cuando RegisterRequested falla',
      build: () {
        when(
          () => mockAuthRepository.createUserWithEmailAndPassword(
            any(),
            any(),
            role: any(named: 'role'),
            name: any(named: 'name'),
          ),
        ).thenThrow(Exception('El correo ya está registrado.'));
        return AuthBloc(authRepository: mockAuthRepository);
      },
      act: (bloc) =>
          bloc.add(const RegisterRequested('duplicado@rentaya.com', '123456')),
      expect: () => [
        AuthLoading(),
        const AuthError('El correo ya está registrado.'),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emite [AuthInitial] y llama signOut cuando se dispara LogoutRequested',
      build: () {
        when(() => mockAuthRepository.signOut()).thenAnswer((_) async {});
        return AuthBloc(authRepository: mockAuthRepository);
      },
      act: (bloc) => bloc.add(LogoutRequested()),
      expect: () => [AuthInitial()],
      verify: (_) {
        verify(() => mockAuthRepository.signOut()).called(1);
      },
    );
  });
}