import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/services/notification_service.dart';
import '../../domain/entities/property.dart';
import '../../domain/repositories/property_repository.dart';
import '../models/property_model.dart';

class FirestorePropertyRepository implements PropertyRepository {
  final FirebaseFirestore _firestore;

  FirestorePropertyRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference get _propertiesRef =>
      _firestore.collection('properties');

  @override
  Future<List<Property>> getProperties() async {
    final snapshot =
        await _propertiesRef.orderBy('createdAt', descending: true).get();

    return snapshot.docs
        .map((doc) => PropertyModel.fromFirestore(doc))
        .toList();
  }

  @override
  Future<void> addProperty({
    required String title,
    required String description,
    required double monthlyRent,
    required String location,
    required int bedrooms,
    required File imageFile,
  }) async {
    await _propertiesRef.add({
      'title': title,
      'description': description,
      'monthlyRent': monthlyRent,
      'location': location,
      'bedrooms': bedrooms,
      'imageUrl':
          'https://images.unsplash.com/photo-1600596542815-ffad4c1539a9?w=800',
      'localImagePath': imageFile.path,
      'latitude': 20.3889,
      'longitude': -99.9961,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await NotificationService().showLocalNotification(
      title: 'Nueva Propiedad Publicada',
      body: '$title disponible en $location por \$$monthlyRent MXN/mes.',
    );
  }
}