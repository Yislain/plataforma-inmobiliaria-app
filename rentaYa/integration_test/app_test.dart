import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rentaya/app/di/injection.dart';
import 'package:rentaya/features/auth/data/auth_repository.dart';
import 'package:rentaya/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:rentaya/features/properties/domain/entities/property.dart';
import 'package:rentaya/features/properties/domain/repositories/property_repository.dart';
import 'package:rentaya/features/properties/presentation/bloc/property_bloc.dart';
import 'package:rentaya/main.dart';

import '../test/helpers/mock_http_overrides.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockPropertyRepository extends Mock implements PropertyRepository {}

class MockUser extends Mock implements User {}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthRepository mockAuthRepository;
  late MockPropertyRepository mockPropertyRepository;
  late MockUser mockUser;

  const sampleProperties = [
    Property(
      id: '1',
      title: 'Departamento Centro',
      description: 'Amplio departamento amueblado cerca del centro.',
      monthlyRent: 7500,
      location: 'San Juan del Río, Qro.',
      imageUrl: 'https://example.com/depto1.jpg',
      bedrooms: 2,
      latitude: 20.3889,
      longitude: -99.9961,
    ),
    Property(
      id: '2',
      title: 'Casa Residencial',
      description: 'Casa con jardín y cochera doble.',
      monthlyRent: 14500,
      location: 'Querétaro, Qro.',
      imageUrl: 'https://example.com/casa2.jpg',
      bedrooms: 3,
      latitude: 20.5888,
      longitude: -100.3899,
    ),
  ];

  setUpAll(() {
    HttpOverrides.global = TestHttpOverrides();
  });

  tearDownAll(() {
    HttpOverrides.global = null;
  });

  setUp(() async {
    await getIt.reset();
    mockAuthRepository = MockAuthRepository();
    mockPropertyRepository = MockPropertyRepository();
    mockUser = MockUser();

    when(() => mockAuthRepository.currentRole).thenReturn('inquilino');
    when(
      () => mockAuthRepository.signInWithEmailAndPassword(
        'inquilino@rentaya.com',
        '123456',
      ),
    ).thenAnswer((_) async => mockUser);
    when(() => mockAuthRepository.signOut()).thenAnswer((_) async {});
    when(() => mockPropertyRepository.getProperties())
        .thenAnswer((_) async => sampleProperties);

    getIt.registerLazySingleton<AuthRepository>(() => mockAuthRepository);
    getIt.registerLazySingleton<PropertyRepository>(
      () => mockPropertyRepository,
    );
    getIt.registerFactory<AuthBloc>(
      () => AuthBloc(authRepository: getIt<AuthRepository>()),
    );
    getIt.registerFactory<PropertyBloc>(
      () => PropertyBloc(repository: getIt<PropertyRepository>()),
    );
  });

  tearDown(() async {
    await getIt.reset();
  });

  testWidgets(
      'Flujo E2E: login, búsqueda de propiedad, detalle, solicitud de renta y logout',
      (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    // 1. Iniciar sesión en LoginScreen
    expect(find.text('RentaFácil'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Correo electrónico'),
      'inquilino@rentaya.com',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Contraseña'),
      '123456',
    );
    await tester.tap(find.text('Ingresar'));
    await tester.pumpAndSettle();

    // 2. Validar HomeScreen en modo Inquilino y listado inicial
    expect(
      find.text('Modo Inquilino • Explora, paga renta y reporta fallas'),
      findsOneWidget,
    );
    expect(find.text('Departamento Centro'), findsOneWidget);
    expect(find.text('Casa Residencial'), findsOneWidget);

    // 3. Filtrar propiedades por ubicación
    await tester.enterText(find.byType(TextField), 'San Juan');
    await tester.pumpAndSettle();

    expect(find.text('Departamento Centro'), findsOneWidget);
    expect(find.text('Casa Residencial'), findsNothing);

    // 4. Entrar al detalle de la propiedad
    await tester.tap(find.text('Departamento Centro'));
    await tester.pumpAndSettle();

    expect(find.text('Detalles generales'), findsOneWidget);
    expect(find.text('\$7500 MXN'), findsOneWidget);
    expect(find.text('Solicitar Renta'), findsOneWidget);

    // 5. Navegar a Solicitud de Renta y validar formulario
    await tester.tap(find.text('Solicitar Renta'));
    await tester.pumpAndSettle();

    expect(find.text('Solicitud de Renta'), findsOneWidget);
    await tester.tap(find.text('Enviar Solicitud'));
    await tester.pump();
    expect(
      find.text('Adjunta tu comprobante de ingresos para continuar'),
      findsOneWidget,
    );

    await tester.tap(find.text('Subir'));
    await tester.pumpAndSettle();
    expect(find.text('Subir'), findsNothing);

    await tester.enterText(
      find.byType(TextField),
      'Me interesa rentar el próximo mes.',
    );

    // 6. Regresar a Home y cerrar sesión
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.logout));
    await tester.pumpAndSettle();

    expect(find.text('Ingresar'), findsOneWidget);
  });
}