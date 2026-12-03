import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/service_order_model.dart';

class ServiceOrderService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _ordersCollection {
    return _firestore.collection('service_orders');
  }

  Future<String> createServiceOrder(ServiceOrderModel order) async {
    final document = _ordersCollection.doc();
    await _firestore.runTransaction((transaction) async {
      await _validate(transaction, order);
      transaction.set(document, {
        ..._fields(order),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': null,
      });
    });
    return document.id;
  }

  Map<String, dynamic> _fields(ServiceOrderModel order) {
    return {
      'clientId': order.clientId,
      'vehicleId': order.vehicleId,
      'description': order.description.trim(),
      'diagnosis': order.diagnosis.trim(),
      'servicesPerformed': order.servicesPerformed.trim(),
      'mechanic': order.mechanic.trim(),
      'status': order.status,
    };
  }

  Future<void> _validate(
    Transaction transaction,
    ServiceOrderModel order,
  ) async {
    if (order.clientId.trim().isEmpty ||
        order.clientId.contains('/') ||
        order.vehicleId.trim().isEmpty ||
        order.vehicleId.contains('/') ||
        order.description.trim().isEmpty ||
        order.mechanic.trim().isEmpty) {
      throw ArgumentError('Preencha os campos obrigatórios da ordem.');
    }
    final client = await transaction.get(
      _firestore.collection('clients').doc(order.clientId),
    );
    final vehicle = await transaction.get(
      _firestore.collection('vehicles').doc(order.vehicleId),
    );
    validateServiceOrder(
      order,
      clientExists: client.exists,
      vehicleClientId: vehicle.data()?['clientId'],
    );
  }

  // Listar todas as ordens de serviço
  Stream<List<ServiceOrderModel>> getServiceOrders() {
    return _ordersCollection
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((document) {
            return ServiceOrderModel.fromDocument(document);
          }).toList();
        });
  }

  // Listar ordens de serviço de um cliente
  Stream<List<ServiceOrderModel>> getServiceOrdersByClient(String clientId) {
    return _ordersCollection
        .where('clientId', isEqualTo: clientId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((document) {
            return ServiceOrderModel.fromDocument(document);
          }).toList();
        });
  }

  Stream<List<ServiceOrderModel>> getServiceOrdersByVehicle(String vehicleId) {
    return _ordersCollection
        .where('vehicleId', isEqualTo: vehicleId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map(ServiceOrderModel.fromDocument).toList(),
        );
  }

  // Buscar ordem de serviço pelo ID
  Future<ServiceOrderModel?> getServiceOrderById(String id) async {
    final document = await _ordersCollection.doc(id).get();

    if (!document.exists) return null;

    return ServiceOrderModel.fromDocument(document);
  }

  // Atualizar ordem de serviço
  Future<void> updateServiceOrder(String id, ServiceOrderModel order) async {
    await _firestore.runTransaction((transaction) async {
      await _validate(transaction, order);
      transaction.update(_ordersCollection.doc(id), {
        ..._fields(order),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // Excluir ordem de serviço
  Future<void> deleteServiceOrder(String id) async {
    await _ordersCollection.doc(id).delete();
  }
}

void validateServiceOrder(
  ServiceOrderModel order, {
  required bool clientExists,
  required Object? vehicleClientId,
}) {
  if (!ServiceOrderModel.statuses.contains(order.status)) {
    throw ArgumentError('Selecione um status válido.');
  }
  if (!clientExists || vehicleClientId != order.clientId) {
    throw ArgumentError('Selecione um veículo vinculado ao cliente.');
  }
}
