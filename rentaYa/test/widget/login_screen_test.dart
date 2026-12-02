import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rentaya/app/di/injection.dart';
import 'package:rentaya/features/auth/data/auth_repository.dart';
import 'package:rentaya/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:rentaya/features/auth/presentation/screens/login_screen.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockUser extends Mock implements User {}

void main() {
  late MockAuthRepository mockAuthRepository;
  late MockUser mockUser;

  setUp(() async {
    await getIt.reset();
    mockAuthRepository = MockAuthRepository();
    mockUser = MockUser();

    when(() => mockAuthRepository.currentRole).thenReturn('inquilino');

    getIt.registerLazySingleton<AuthRepository>(() => mockAuthRepository);
    getIt.registerFactory<AuthBloc>(
      () => AuthBloc(authRepository: getIt<AuthRepository>()),
    );
  });

  tearDown(() async {
    await getIt.reset();
  });

  Widget buildTestableApp() {
    final router = GoRouter(
      initialLocation: '/login',
      routes: [
        GoRoute(
          path: '/login',
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: '/home',
          builder: (context, state) => const Scaffold(
            body: Center(child: Text('Pantalla Home')),
          ),
        ),
      ],
    );

    return MaterialApp.router(routerConfig: router);
  }

  group('LoginScreen Widget Tests', () {
    testWidgets('renderiza los elementos iniciales en modo inicio de sesión',
        (tester) async {
      await tester.pumpWidget(buildTestableApp());

      expect(find.text('RentaFácil'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Correo electrónico'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Contraseña'), findsOneWidget);
      expect(find.text('Ingresar'), findsOneWidget);
      expect(find.text('Nombre completo'), findsNothing);
    });

    testWidgets('muestra SnackBar si se intenta ingresar con campos vacíos',
        (tester) async {
      await tester.pumpWidget(buildTestableApp());

      await tester.tap(find.text('Ingresar'));
      await tester.pump();

      expect(find.text('Completa correo y contraseña'), findsOneWidget);
      verifyNever(
        () => mockAuthRepository.signInWithEmailAndPassword(any(), any()),
      );
    });

    testWidgets('cambia a modo registro y permite seleccionar rol Propietario',
        (tester) async {
      await tester.pumpWidget(buildTestableApp());

      await tester.tap(find.text('¿No tienes cuenta? Regístrate aquí'));
      await tester.pumpAndSettle();

      expect(find.text('Nombre completo'), findsOneWidget);
      expect(find.text('Inquilino'), findsOneWidget);
      expect(find.text('Propietario'), findsOneWidget);
      expect(find.text('Registrarme'), findsOneWidget);

      await tester.tap(find.text('Propietario'));
      await tester.pumpAndSettle();

      expect(find.text('¿Ya tienes cuenta? Inicia sesión'), findsOneWidget);
    });

    testWidgets('muestra SnackBar de error cuando falla la autenticación',
        (tester) async {
      when(
        () => mockAuthRepository.signInWithEmailAndPassword(
          'error@rentaya.com',
          'wrongpass',
        ),
      ).thenThrow(Exception('Credenciales inválidas'));

      await tester.pumpWidget(buildTestableApp());

      await tester.enterText(
        find.widgetWithText(TextField, 'Correo electrónico'),
        'error@rentaya.com',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Contraseña'),
        'wrongpass',
      );

      await tester.tap(find.text('Ingresar'));
      await tester.pumpAndSettle();

      expect(find.text('Credenciales inválidas'), findsOneWidget);
    });

    testWidgets('navega a /home cuando el inicio de sesión es exitoso',
        (tester) async {
      when(
        () => mockAuthRepository.signInWithEmailAndPassword(
          'ok@rentaya.com',
          '123456',
        ),
      ).thenAnswer((_) async => mockUser);

      await tester.pumpWidget(buildTestableApp());

      await tester.enterText(
        find.widgetWithText(TextField, 'Correo electrónico'),
        'ok@rentaya.com',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Contraseña'),
        '123456',
      );

      await tester.tap(find.text('Ingresar'));
      await tester.pumpAndSettle();

      expect(find.text('Pantalla Home'), findsOneWidget);
    });
  });
}