import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injection.dart';
import '../../domain/entities/property.dart';
import '../bloc/property_bloc.dart';
import '../bloc/property_event.dart';
import '../bloc/property_state.dart';

class PropertyMapScreen extends StatelessWidget {
  const PropertyMapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<PropertyBloc>()..add(LoadProperties()),
      child: const _PropertyMapView(),
    );
  }
}

class _PropertyMapView extends StatefulWidget {
  const _PropertyMapView();

  @override
  State<_PropertyMapView> createState() => _PropertyMapViewState();
}

class _PropertyMapViewState extends State<_PropertyMapView> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  int _selectedIndex = 0;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Property> _filterLocally(List<Property> properties) {
    if (_query.isEmpty) return properties;
    final q = _query.toLowerCase();
    return properties.where((p) {
      return p.location.toLowerCase().contains(q) ||
          p.title.toLowerCase().contains(q) ||
          p.monthlyRent.toStringAsFixed(0).contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Buscar en Mapa'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) context.pop();
          },
        ),
      ),
      body: BlocBuilder<PropertyBloc, PropertyState>(
        builder: (context, state) {
          if (state is PropertyLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is PropertyError) {
            return Center(child: Text(state.message));
          }

          final allProperties =
              state is PropertyLoaded ? state.properties : <Property>[];
          final filtered = _filterLocally(allProperties);

          if (_selectedIndex >= filtered.length) {
            _selectedIndex = 0;
          }

          final Property? selectedProperty =
              filtered.isNotEmpty ? filtered[_selectedIndex] : null;

          return Stack(
            children: [
              // Lienzo interactivo de mapa con pines dinámicos
              Container(
                width: double.infinity,
                height: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFFE8EEF5),
                  image: DecorationImage(
                    image: const NetworkImage(
                      'https://tile.openstreetmap.org/12/908/1813.png',
                    ),
                    fit: BoxFit.cover,
                    colorFilter: ColorFilter.mode(
                      Colors.white.withValues(alpha: 0.35),
                      BlendMode.lighten,
                    ),
                    onError: (_, __) {},
                  ),
                ),
                child: filtered.isEmpty
                    ? Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: const [
                              BoxShadow(color: Colors.black12, blurRadius: 8),
                            ],
                          ),
                          child: const Text(
                            'No se encontraron propiedades en esa ubicación',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      )
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          final maxLeftSpan =
                              (constraints.maxWidth * 0.65).toInt().clamp(1, 10000);
                          final maxTopSpan =
                              (constraints.maxHeight * 0.45).toInt().clamp(1, 10000);

                          return Stack(
                            children: List.generate(filtered.length, (index) {
                              final property = filtered[index];
                              final isSelected = index == _selectedIndex;
                              // Distribución determinista de pines en pantalla
                              final left = (constraints.maxWidth * 0.15) +
                                  ((index * 97) % maxLeftSpan);
                              final top = (constraints.maxHeight * 0.22) +
                                  ((index * 83) % maxTopSpan);

                              return Positioned(
                                left: left,
                                top: top,
                                child: GestureDetector(
                                  onTap: () =>
                                      setState(() => _selectedIndex = index),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? const Color(0xFF4569EC)
                                              : Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(20),
                                          boxShadow: const [
                                            BoxShadow(
                                              color: Colors.black26,
                                              blurRadius: 6,
                                              offset: Offset(0, 3),
                                            ),
                                          ],
                                        ),
                                        child: Text(
                                          '\$${property.monthlyRent.toStringAsFixed(0)}',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                            color: isSelected
                                                ? Colors.white
                                                : Colors.black87,
                                          ),
                                        ),
                                      ),
                                      Icon(
                                        Icons.location_on,
                                        color: isSelected
                                            ? const Color(0xFF4569EC)
                                            : Colors.redAccent,
                                        size: isSelected ? 34 : 28,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          );
                        },
                      ),
              ),

              // Buscador flotante funcional
              Positioned(
                top: 16,
                left: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 10,
                        offset: Offset(0, 5),
                      ),
                    ],
                  ),
                  child: TextField(
                    key: const Key('map_search_field'),
                    controller: _searchController,
                    onChanged: (value) {
                      setState(() {
                        _query = value.trim();
                        _selectedIndex = 0;
                      });
                    },
                    decoration: InputDecoration(
                      hintText: 'Buscar por zona, ciudad o título...',
                      border: InputBorder.none,
                      icon: const Icon(Icons.search, color: Colors.grey),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 20),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _query = '';
                                  _selectedIndex = 0;
                                });
                              },
                            )
                          : null,
                    ),
                  ),
                ),
              ),

              // Tarjeta flotante de la propiedad seleccionada
              if (selectedProperty != null)
                Positioned(
                  bottom: 24,
                  left: 16,
                  right: 16,
                  child: Card(
                    elevation: 8,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(12),
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          selectedProperty.imageUrl,
                          width: 60,
                          height: 60,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            width: 60,
                            height: 60,
                            color: Colors.blue[100],
                            child: const Icon(Icons.home, color: Colors.blue),
                          ),
                        ),
                      ),
                      title: Text(
                        selectedProperty.title,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '${selectedProperty.location} • \$${selectedProperty.monthlyRent.toStringAsFixed(0)} / mes',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () {
                        context.push(
                          '/property-detail',
                          extra: selectedProperty,
                        );
                      },
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}