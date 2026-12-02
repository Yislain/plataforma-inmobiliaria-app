import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/property.dart';
import '../../domain/repositories/property_repository.dart';
import 'property_event.dart';
import 'property_state.dart';

class PropertyBloc extends Bloc<PropertyEvent, PropertyState> {
  final PropertyRepository repository;
  List<Property> _cachedProperties = [];

  PropertyBloc({required this.repository}) : super(PropertyInitial()) {
    on<LoadProperties>((event, emit) async {
      emit(PropertyLoading());
      try {
        _cachedProperties = await repository.getProperties();
        emit(PropertyLoaded(_cachedProperties));
      } catch (e) {
        emit(PropertyError('Error al cargar propiedades: ${e.toString()}'));
      }
    });

    on<AddPropertyEvent>((event, emit) async {
      emit(PropertyLoading());
      try {
        await repository.addProperty(
          title: event.title,
          description: event.description,
          monthlyRent: event.monthlyRent,
          location: event.location,
          bedrooms: event.bedrooms,
          imageFile: event.imageFile,
        );
        emit(PropertyAddedSuccess());
        add(LoadProperties());
      } catch (e) {
        emit(PropertyError('Error al publicar propiedad: ${e.toString()}'));
      }
    });

    on<FilterProperties>((event, emit) async {
      try {
        if (_cachedProperties.isEmpty) {
          _cachedProperties = await repository.getProperties();
        }

        final query = event.location?.trim().toLowerCase() ?? '';
        final numericQuery = double.tryParse(query);

        final filtered = _cachedProperties.where((p) {
          final matchesPrice =
              event.maxPrice == null || p.monthlyRent <= event.maxPrice!;

          if (query.isEmpty) return matchesPrice;

          final matchesText = p.location.toLowerCase().contains(query) ||
              p.title.toLowerCase().contains(query) ||
              p.description.toLowerCase().contains(query) ||
              '${p.bedrooms}'.contains(query) ||
              p.monthlyRent.toStringAsFixed(0).contains(query);

          final matchesNumeric = numericQuery != null &&
              (p.monthlyRent <= numericQuery || p.bedrooms == numericQuery.toInt());

          return matchesPrice && (matchesText || matchesNumeric);
        }).toList();

        emit(PropertyLoaded(filtered));
      } catch (e) {
        emit(PropertyError('Error al filtrar propiedades: ${e.toString()}'));
      }
    });
  }
}