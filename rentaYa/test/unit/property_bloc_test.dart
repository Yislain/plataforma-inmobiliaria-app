import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rentaya/features/properties/data/models/property_model.dart';
import 'package:rentaya/features/properties/domain/entities/property.dart';
import 'package:rentaya/features/properties/domain/repositories/property_repository.dart';
import 'package:rentaya/features/properties/presentation/bloc/property_bloc.dart';
import 'package:rentaya/features/properties/presentation/bloc/property_event.dart';
import 'package:rentaya/features/properties/presentation/bloc/property_state.dart';

class MockPropertyRepository extends Mock implements PropertyRepository {}

void main() {
  late MockPropertyRepository mockRepository;

  const sampleProperties = [
    Property(
      id: '1',
      title: 'Departamento Centro',
      description: 'Cerca de plaza principal',
      monthlyRent: 7500,
      location: 'San Juan del Río',
      imageUrl: 'https://example.com/1.jpg',
      bedrooms: 2,
      latitude: 20.3889,
      longitude: -99.9961,
    ),
    Property(
      id: '2',
      title: 'Casa Residencial',
      description: 'Con jardín amplio',
      monthlyRent: 14000,
      location: 'Querétaro',
      imageUrl: 'https://example.com/2.jpg',
      bedrooms: 3,
      latitude: 20.5888,
      longitude: -100.3899,
    ),
  ];

  setUpAll(() {
    registerFallbackValue(File('dummy.jpg'));
  });

  setUp(() {
    mockRepository = MockPropertyRepository();
  });

  group('PropertyModel', () {
    test('convierte correctamente desde y hacia JSON', () {
      final json = {
        'id': 'p1',
        'title': 'Loft Moderno',
        'description': 'Amueblado',
        'monthly_rent': 9500.0,
        'location': 'Juriquilla',
        'bedrooms': 1,
        'image_url': 'https://example.com/loft.jpg',
        'latitude': 20.7,
        'longitude': -100.4,
      };

      final model = PropertyModel.fromJson(json);

      expect(model.id, 'p1');
      expect(model.title, 'Loft Moderno');
      expect(model.monthlyRent, 9500.0);
      expect(model.bedrooms, 1);
      expect(model.toJson(), equals(json));
    });
  });

  group('PropertyBloc', () {
    test('el estado inicial es PropertyInitial', () {
      final bloc = PropertyBloc(repository: mockRepository);
      expect(bloc.state, PropertyInitial());
      bloc.close();
    });

    blocTest<PropertyBloc, PropertyState>(
      'emite [PropertyLoading, PropertyLoaded] al cargar propiedades',
      build: () {
        when(() => mockRepository.getProperties())
            .thenAnswer((_) async => sampleProperties);
        return PropertyBloc(repository: mockRepository);
      },
      act: (bloc) => bloc.add(LoadProperties()),
      expect: () => [
        PropertyLoading(),
        const PropertyLoaded(sampleProperties),
      ],
    );

    blocTest<PropertyBloc, PropertyState>(
      'emite [PropertyLoading, PropertyError] si falla getProperties',
      build: () {
        when(() => mockRepository.getProperties())
            .thenThrow(Exception('Sin conexión'));
        return PropertyBloc(repository: mockRepository);
      },
      act: (bloc) => bloc.add(LoadProperties()),
      expect: () => [
        PropertyLoading(),
        isA<PropertyError>(),
      ],
    );

    blocTest<PropertyBloc, PropertyState>(
      'filtra propiedades por ubicación y precio máximo correctamente',
      build: () {
        when(() => mockRepository.getProperties())
            .thenAnswer((_) async => sampleProperties);
        return PropertyBloc(repository: mockRepository);
      },
      act: (bloc) => bloc.add(
        const FilterProperties(maxPrice: 10000, location: 'San Juan'),
      ),
      expect: () => [
        PropertyLoaded([sampleProperties.first]),
      ],
    );

    blocTest<PropertyBloc, PropertyState>(
      'filtra propiedades por consulta numérica de renta',
      build: () {
        when(() => mockRepository.getProperties())
            .thenAnswer((_) async => sampleProperties);
        return PropertyBloc(repository: mockRepository);
      },
      act: (bloc) => bloc.add(const FilterProperties(location: '8000')),
      expect: () => [
        PropertyLoaded([sampleProperties.first]),
      ],
    );

    blocTest<PropertyBloc, PropertyState>(
      'publica propiedad y recarga la lista en AddPropertyEvent',
      build: () {
        when(
          () => mockRepository.addProperty(
            title: any(named: 'title'),
            description: any(named: 'description'),
            monthlyRent: any(named: 'monthlyRent'),
            location: any(named: 'location'),
            bedrooms: any(named: 'bedrooms'),
            imageFile: any(named: 'imageFile'),
          ),
        ).thenAnswer((_) async {});
        when(() => mockRepository.getProperties())
            .thenAnswer((_) async => sampleProperties);
        return PropertyBloc(repository: mockRepository);
      },
      act: (bloc) => bloc.add(
        AddPropertyEvent(
          title: 'Nueva Casa',
          description: 'Recién remodelada',
          monthlyRent: 8500,
          location: 'Centro',
          bedrooms: 2,
          imageFile: File('casa.jpg'),
        ),
      ),
      expect: () => [
        PropertyLoading(),
        PropertyAddedSuccess(),
        PropertyLoading(),
        const PropertyLoaded(sampleProperties),
      ],
    );

    blocTest<PropertyBloc, PropertyState>(
      'emite [PropertyLoading, PropertyError] cuando falla AddPropertyEvent',
      build: () {
        when(
          () => mockRepository.addProperty(
            title: any(named: 'title'),
            description: any(named: 'description'),
            monthlyRent: any(named: 'monthlyRent'),
            location: any(named: 'location'),
            bedrooms: any(named: 'bedrooms'),
            imageFile: any(named: 'imageFile'),
          ),
        ).thenThrow(Exception('Error en servidor'));
        return PropertyBloc(repository: mockRepository);
      },
      act: (bloc) => bloc.add(
        AddPropertyEvent(
          title: 'Nueva Casa',
          description: 'Desc',
          monthlyRent: 8500,
          location: 'Centro',
          bedrooms: 2,
          imageFile: File('casa.jpg'),
        ),
      ),
      expect: () => [
        PropertyLoading(),
        isA<PropertyError>(),
      ],
    );
  });
}