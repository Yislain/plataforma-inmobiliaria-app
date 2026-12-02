import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rentaya/features/properties/domain/entities/property.dart';
import 'package:rentaya/features/properties/presentation/widgets/property_card.dart';

import '../helpers/mock_http_overrides.dart';

void main() {
  const sampleProperty = Property(
    id: 'prop-1',
    title: 'Departamento Centro Histórico',
    description: 'Excelente ubicación',
    monthlyRent: 8500,
    location: 'San Juan del Río, Qro.',
    imageUrl: 'https://example.com/depto.jpg',
    bedrooms: 2,
    latitude: 20.3889,
    longitude: -99.9961,
  );

  setUpAll(() {
    HttpOverrides.global = TestHttpOverrides();
  });

  tearDownAll(() {
    HttpOverrides.global = null;
  });

  group('PropertyCard Widget Tests', () {
    testWidgets('muestra título, precio mensual, ubicación y habitaciones',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PropertyCard(property: sampleProperty),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Departamento Centro Histórico'), findsOneWidget);
      expect(find.text('\$8500/mes'), findsOneWidget);
      expect(find.text('San Juan del Río, Qro.'), findsOneWidget);
      expect(find.text('2 habs'), findsOneWidget);
      expect(find.text('Ver detalles y rentar'), findsOneWidget);
    });

    testWidgets('navega a /property-detail enviando la propiedad en extra',
        (tester) async {
      Property? receivedProperty;

      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const Scaffold(
              body: PropertyCard(property: sampleProperty),
            ),
          ),
          GoRoute(
            path: '/property-detail',
            builder: (context, state) {
              receivedProperty = state.extra as Property?;
              return Scaffold(
                body: Text('Detalle: ${receivedProperty?.title}'),
              );
            },
          ),
        ],
      );

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(InkWell));
      await tester.pumpAndSettle();

      expect(receivedProperty, equals(sampleProperty));
      expect(
        find.text('Detalle: Departamento Centro Histórico'),
        findsOneWidget,
      );
    });
  });
}