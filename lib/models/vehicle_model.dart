import 'package:cloud_firestore/cloud_firestore.dart';

class VehicleModel {
  final String id;
  final String clientId;
  final String brand;
  final String model;
  final int year;
  final String plate;
  final String color;
  final String fuelType;
  final String? chassis;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const VehicleModel({
    required this.id,
    required this.clientId,
    required this.brand,
    required this.model,
    required this.year,
    required this.plate,
    required this.color,
    required this.fuelType,
    this.chassis,
    required this.createdAt,
    this.updatedAt,
  });

  factory VehicleModel.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data()!;

    return VehicleModel(
      id: document.id,
      clientId: data['clientId'] ?? '',
      brand: data['brand'] ?? '',
      model: data['model'] ?? '',
      year: data['year'] ?? 0,
      plate: data['plate'] ?? '',
      color: data['color'] ?? '',
      fuelType: data['fuelType'] ?? '',
      chassis: data['chassis'],
      createdAt: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : null,
      updatedAt: data['updatedAt'] is Timestamp
          ? (data['updatedAt'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'clientId': clientId,
      'brand': brand,
      'model': model,
      'year': year,
      'plate': plate,
      'color': color,
      'fuelType': fuelType,
      'chassis': chassis,
      'createdAt': createdAt == null ? null : Timestamp.fromDate(createdAt!),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }
}
