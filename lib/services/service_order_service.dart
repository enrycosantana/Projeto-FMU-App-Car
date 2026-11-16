import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/service_order_model.dart';

class ServiceOrderService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _ordersCollection {
    return _firestore.collection('service_orders');
  }

  // Cadastrar ordem de serviço
  Future<String> createServiceOrder(ServiceOrderModel order) async {
    final document = await _ordersCollection.add({
      'clientId': order.clientId,
      'vehicleId': order.vehicleId,
      'description': order.description,
      'diagnosis': order.diagnosis,
      'servicesPerformed': order.servicesPerformed,
      'mechanic': order.mechanic,
      'status': order.status,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': null,
    });

    return document.id;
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

  // Buscar ordem de serviço pelo ID
  Future<ServiceOrderModel?> getServiceOrderById(String id) async {
    final document = await _ordersCollection.doc(id).get();

    if (!document.exists) return null;

    return ServiceOrderModel.fromDocument(document);
  }

  // Atualizar ordem de serviço
  Future<void> updateServiceOrder(String id, ServiceOrderModel order) async {
    await _ordersCollection.doc(id).update({
      'clientId': order.clientId,
      'vehicleId': order.vehicleId,
      'description': order.description,
      'diagnosis': order.diagnosis,
      'servicesPerformed': order.servicesPerformed,
      'mechanic': order.mechanic,
      'status': order.status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Excluir ordem de serviço
  Future<void> deleteServiceOrder(String id) async {
    await _ordersCollection.doc(id).delete();
  }
}
