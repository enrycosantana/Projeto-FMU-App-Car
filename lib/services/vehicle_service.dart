import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/vehicle_model.dart';
import 'firestore_count.dart';

class VehicleService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _vehiclesCollection {
    return _firestore.collection('vehicles');
  }

  Future<int> countVehicles() => countDocuments(_vehiclesCollection);

  // Cadastrar veículo
  Future<String> createVehicle(VehicleModel vehicle) async {
    final document = await _vehiclesCollection.add({
      'clientId': vehicle.clientId,
      'brand': vehicle.brand,
      'model': vehicle.model,
      'year': vehicle.year,
      'plate': vehicle.plate,
      'color': vehicle.color,
      'fuelType': vehicle.fuelType,
      'chassis': vehicle.chassis,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': null,
    });

    return document.id;
  }

  // Listar todos os veículos
  Stream<List<VehicleModel>> getVehicles() {
    return _vehiclesCollection.orderBy('brand').snapshots().map((snapshot) {
      return snapshot.docs.map((document) {
        return VehicleModel.fromDocument(document);
      }).toList();
    });
  }

  // Listar veículos de um cliente específico
  Stream<List<VehicleModel>> getVehiclesByClient(String clientId) {
    return _vehiclesCollection
        .where('clientId', isEqualTo: clientId)
        .orderBy('brand')
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((document) {
            return VehicleModel.fromDocument(document);
          }).toList();
        });
  }

  // Buscar veículo pelo ID
  Future<VehicleModel?> getVehicleById(String id) async {
    final document = await _vehiclesCollection.doc(id).get();

    if (!document.exists) {
      return null;
    }

    return VehicleModel.fromDocument(document);
  }

  // Atualiza os dados do veículo e preserva o vínculo com o cliente.
  Future<void> updateVehicle(String id, VehicleModel vehicle) async {
    await _vehiclesCollection.doc(id).update({
      'brand': vehicle.brand,
      'model': vehicle.model,
      'year': vehicle.year,
      'plate': vehicle.plate,
      'color': vehicle.color,
      'fuelType': vehicle.fuelType,
      'chassis': vehicle.chassis,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Excluir veículo
  Future<void> deleteVehicle(String id) async {
    throw StateError(
      'Exclusão indisponível para preservar os vínculos com ordens de serviço.',
    );
  }
}
