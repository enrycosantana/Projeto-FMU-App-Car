import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/service_order_model.dart';
import 'client_vehicle_link.dart';
import 'firestore_count.dart';

class ServiceOrderService {
  ServiceOrderService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _ordersCollection {
    return _firestore.collection('service_orders');
  }

  Future<String> createServiceOrder(ServiceOrderModel order) async {
    if (order.budgetId != null) {
      throw ArgumentError(
        'Use a conversão do orçamento para criar esta ordem.',
      );
    }
    return _firestore.runTransaction(
      (transaction) => createInTransaction(transaction, order),
    );
  }

  Future<String> createInTransaction(
    Transaction transaction,
    ServiceOrderModel order,
  ) async {
    await _validate(transaction, order);
    final document = _ordersCollection.doc();
    transaction.set(document, {
      ..._fields(order),
      if (order.budgetId != null) 'budgetId': order.budgetId,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': null,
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
    if (order.description.trim().isEmpty || order.mechanic.trim().isEmpty) {
      throw ArgumentError('Preencha os campos obrigatórios da ordem.');
    }
    validateServiceOrderStatus(order);
    await validateClientVehicleLink(
      _firestore,
      transaction,
      clientId: order.clientId,
      vehicleId: order.vehicleId,
    );
  }

  Future<int> countActiveOrders() => countDocuments(
    _ordersCollection.where(
      'status',
      whereIn: ServiceOrderModel.activeStatuses,
    ),
  );

  Query<Map<String, dynamic>> get _recentFirst =>
      _ordersCollection.orderBy('createdAt', descending: true);

  Future<List<ServiceOrderModel>> getRecentOrders({required int limit}) async {
    final snapshot = await _recentFirst
        .limit(limit)
        .get(const GetOptions(source: Source.server));
    return snapshot.docs.map(ServiceOrderModel.fromDocument).toList();
  }

  Stream<List<ServiceOrderModel>> getServiceOrders() =>
      _recentFirst.snapshots().map(
        (snapshot) =>
            snapshot.docs.map(ServiceOrderModel.fromDocument).toList(),
      );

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
      final ref = _ordersCollection.doc(id);
      final current = await transaction.get(ref);
      _checkBudgetReference(current, replacement: order);
      await _validate(transaction, order);
      transaction.update(ref, {
        ..._fields(order),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // Excluir ordem de serviço
  Future<void> deleteServiceOrder(String id) async {
    await _firestore.runTransaction((transaction) async {
      final ref = _ordersCollection.doc(id);
      final current = await transaction.get(ref);
      if (!current.exists) return;
      _checkBudgetReference(current);
      transaction.delete(ref);
    });
  }

  void _checkBudgetReference(
    DocumentSnapshot<Map<String, dynamic>> current, {
    ServiceOrderModel? replacement,
  }) {
    final data = current.data();
    if (data == null) throw StateError('Ordem de serviço indisponível.');
    if (data['budgetId'] != null &&
        (replacement == null ||
            replacement.clientId != data['clientId'] ||
            replacement.vehicleId != data['vehicleId'])) {
      throw StateError(
        'Esta ordem está vinculada a um orçamento. Preserve o vínculo.',
      );
    }
  }
}

void validateServiceOrder(
  ServiceOrderModel order, {
  required bool clientExists,
  required Object? vehicleClientId,
}) {
  validateServiceOrderStatus(order);
  checkClientVehicleLink(
    clientId: order.clientId,
    clientExists: clientExists,
    vehicleClientId: vehicleClientId,
  );
}

void validateServiceOrderStatus(ServiceOrderModel order) {
  if (!ServiceOrderModel.statuses.contains(order.status)) {
    throw ArgumentError('Selecione um status válido.');
  }
}
