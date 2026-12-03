import 'package:cloud_firestore/cloud_firestore.dart';

Future<void> validateClientVehicleLink(
  FirebaseFirestore firestore,
  Transaction transaction, {
  required String clientId,
  required String vehicleId,
}) async {
  if (clientId.trim().isEmpty ||
      clientId.contains('/') ||
      vehicleId.trim().isEmpty ||
      vehicleId.contains('/')) {
    throw ArgumentError('Selecione um cliente e um veículo vinculado.');
  }
  final client = await transaction.get(
    firestore.collection('clients').doc(clientId),
  );
  final vehicle = await transaction.get(
    firestore.collection('vehicles').doc(vehicleId),
  );
  checkClientVehicleLink(
    clientId: clientId,
    clientExists: client.exists,
    vehicleClientId: vehicle.data()?['clientId'],
  );
}

void checkClientVehicleLink({
  required String clientId,
  required bool clientExists,
  required Object? vehicleClientId,
}) {
  if (!clientExists || vehicleClientId != clientId) {
    throw ArgumentError('Selecione um veículo vinculado ao cliente.');
  }
}
