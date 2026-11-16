import 'package:cloud_firestore/cloud_firestore.dart';

class ClientModel {
  final String id;
  final String name;
  final String phone;
  final String? email;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const ClientModel({
    required this.id,
    required this.name,
    required this.phone,
    this.email,
    required this.createdAt,
    this.updatedAt,
  });

  factory ClientModel.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data()!;

    return ClientModel(
      id: document.id,
      name: data['name'] ?? '',
      phone: data['phone'] ?? '',
      email: data['email'],
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: data['updatedAt'] is Timestamp
          ? (data['updatedAt'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'phone': phone,
      'email': email,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }
}
