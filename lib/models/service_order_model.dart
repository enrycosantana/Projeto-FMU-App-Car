import 'package:cloud_firestore/cloud_firestore.dart';

class ServiceOrderModel {
  final String id;
  final String clientId;
  final String vehicleId;
  final String description;
  final String diagnosis;
  final String servicesPerformed;
  final String mechanic;
  final String status;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? budgetId;

  const ServiceOrderModel({
    required this.id,
    required this.clientId,
    required this.vehicleId,
    required this.description,
    this.diagnosis = '',
    this.servicesPerformed = '',
    required this.mechanic,
    this.status = 'Aberta',
    required this.createdAt,
    this.updatedAt,
    this.budgetId,
  });

  static const List<String> activeStatuses = [
    'Aberta',
    'Em andamento',
    'Aguardando peças',
  ];

  static const List<String> statuses = [
    ...activeStatuses,
    'Concluída',
    'Cancelada',
  ];

  factory ServiceOrderModel.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data()!;

    return ServiceOrderModel(
      id: document.id,
      budgetId: data['budgetId'] as String?,
      clientId: data['clientId'] ?? '',
      vehicleId: data['vehicleId'] ?? '',
      description: data['description'] ?? '',
      diagnosis: data['diagnosis'] ?? '',
      servicesPerformed: data['servicesPerformed'] ?? '',
      mechanic: data['mechanic'] ?? '',
      status: data['status'] ?? 'Aberta',
      createdAt: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      updatedAt: data['updatedAt'] is Timestamp
          ? (data['updatedAt'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'clientId': clientId,
      if (budgetId != null) 'budgetId': budgetId,
      'vehicleId': vehicleId,
      'description': description,
      'diagnosis': diagnosis,
      'servicesPerformed': servicesPerformed,
      'mechanic': mechanic,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }
}
