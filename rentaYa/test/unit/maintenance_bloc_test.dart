import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rentaya/features/maintenance/data/models/maintenance_issue_model.dart';
import 'package:rentaya/features/maintenance/data/repositories/maintenance_repository_impl.dart';
import 'package:rentaya/features/maintenance/domain/entities/maintenance_issue.dart';
import 'package:rentaya/features/maintenance/domain/repositories/maintenance_repository.dart';
import 'package:rentaya/features/maintenance/domain/usecases/report_issue_usecase.dart';
import 'package:rentaya/features/maintenance/presentation/bloc/maintenance_bloc.dart';
import 'package:rentaya/features/maintenance/presentation/bloc/maintenance_event.dart';
import 'package:rentaya/features/maintenance/presentation/bloc/maintenance_state.dart';

class MockMaintenanceRepositoryImpl extends Mock
    implements MaintenanceRepositoryImpl {}

class MockMaintenanceRepository extends Mock implements MaintenanceRepository {}

class MockReportIssueUseCase extends Mock implements ReportIssueUseCase {}

class FakeMaintenanceIssue extends Fake implements MaintenanceIssue {}

void main() {
  late MockMaintenanceRepositoryImpl mockRepoImpl;
  late MockReportIssueUseCase mockReportUseCase;

  final sampleIssues = [
    MaintenanceIssue(
      id: 'm1',
      title: 'Fuga de agua',
      description: 'Llave de la cocina gotea',
      status: 'Pendiente',
    ),
  ];

  setUpAll(() {
    registerFallbackValue(FakeMaintenanceIssue());
  });

  setUp(() {
    mockRepoImpl = MockMaintenanceRepositoryImpl();
    mockReportUseCase = MockReportIssueUseCase();
  });

  group('MaintenanceIssueModel & ReportIssueUseCase', () {
    test('serializa y deserializa correctamente JSON', () {
      final json = {
        'id': '10',
        'title': 'Corto eléctrico',
        'description': 'Enchufe de recámara',
        'status': 'En proceso',
        'urgency': 'Alta',
        'date': '2026-12-01',
      };

      final model = MaintenanceIssueModel.fromJson(json);

      expect(model.id, '10');
      expect(model.urgency, 'Alta');
      expect(model.toJson(), equals(json));
    });

    test('ReportIssueUseCase delega el reporte al repositorio', () async {
      final repo = MockMaintenanceRepository();
      final useCase = ReportIssueUseCase(repo);
      final issue = sampleIssues.first;

      when(() => repo.reportIssue(issue)).thenAnswer((_) async {});

      await useCase(issue);

      verify(() => repo.reportIssue(issue)).called(1);
    });
  });

  group('MaintenanceBloc', () {
    test('el estado inicial es MaintenanceInitial', () {
      final bloc = MaintenanceBloc(
        repository: mockRepoImpl,
        reportIssueUseCase: mockReportUseCase,
      );
      expect(bloc.state, isA<MaintenanceInitial>());
      bloc.close();
    });

    blocTest<MaintenanceBloc, MaintenanceState>(
      'emite [MaintenanceLoading, MaintenanceLoaded] al cargar incidencias',
      build: () {
        when(() => mockRepoImpl.getIssues())
            .thenAnswer((_) async => sampleIssues);
        return MaintenanceBloc(
          repository: mockRepoImpl,
          reportIssueUseCase: mockReportUseCase,
        );
      },
      act: (bloc) => bloc.add(LoadIssuesEvent()),
      expect: () => [
        isA<MaintenanceLoading>(),
        isA<MaintenanceLoaded>().having(
          (state) => state.issues.length,
          'cantidad de incidencias',
          1,
        ),
      ],
    );

    blocTest<MaintenanceBloc, MaintenanceState>(
      'emite [MaintenanceLoading, MaintenanceError] si falla getIssues',
      build: () {
        when(() => mockRepoImpl.getIssues()).thenThrow(Exception('Error'));
        return MaintenanceBloc(
          repository: mockRepoImpl,
          reportIssueUseCase: mockReportUseCase,
        );
      },
      act: (bloc) => bloc.add(LoadIssuesEvent()),
      expect: () => [
        isA<MaintenanceLoading>(),
        isA<MaintenanceError>(),
      ],
    );

    blocTest<MaintenanceBloc, MaintenanceState>(
      'emite [MaintenanceLoading, MaintenanceSuccess] al enviar un reporte válido',
      build: () {
        when(() => mockReportUseCase(any())).thenAnswer((_) async {});
        return MaintenanceBloc(
          repository: mockRepoImpl,
          reportIssueUseCase: mockReportUseCase,
        );
      },
      act: (bloc) => bloc.add(
        SubmitReportEvent(
          title: 'Fuga',
          description: 'Fuga en lavabo del baño',
          urgency: 'Alta',
        ),
      ),
      expect: () => [
        isA<MaintenanceLoading>(),
        isA<MaintenanceSuccess>(),
      ],
      verify: (_) {
        verify(() => mockReportUseCase(any())).called(1);
      },
    );

    blocTest<MaintenanceBloc, MaintenanceState>(
      'emite [MaintenanceLoading, MaintenanceError] si falla el envío del reporte',
      build: () {
        when(() => mockReportUseCase(any())).thenThrow(Exception('Fallo'));
        return MaintenanceBloc(
          repository: mockRepoImpl,
          reportIssueUseCase: mockReportUseCase,
        );
      },
      act: (bloc) => bloc.add(
        SubmitReportEvent(
          title: 'Fuga',
          description: 'Fuga en lavabo',
        ),
      ),
      expect: () => [
        isA<MaintenanceLoading>(),
        isA<MaintenanceError>(),
      ],
    );
  });
}