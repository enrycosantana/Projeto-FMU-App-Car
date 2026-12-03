import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/client_model.dart';
import 'firestore_count.dart';

class ClientService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _clientsCollection {
    return _firestore.collection('clients');
  }

  Future<int> countClients() => countDocuments(_clientsCollection);

  // Cadastrar cliente
  Future<String> createClient(ClientModel client) async {
    final document = await _clientsCollection.add({
      'name': client.name,
      'phone': client.phone,
      'email': client.email,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': null,
    });

    return document.id;
  }

  // Listar clientes em tempo real
  Stream<List<ClientModel>> getClients() {
    return _clientsCollection.orderBy('name').snapshots().map((snapshot) {
      return snapshot.docs.map((document) {
        return ClientModel.fromDocument(document);
      }).toList();
    });
  }

  // Buscar cliente pelo ID
  Future<ClientModel?> getClientById(String id) async {
    final document = await _clientsCollection.doc(id).get();

    if (!document.exists) {
      return null;
    }

    return ClientModel.fromDocument(document);
  }

  // Atualizar cliente
  Future<void> updateClient(String id, ClientModel client) async {
    await _clientsCollection.doc(id).update({
      'name': client.name,
      'phone': client.phone,
      'email': client.email,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Excluir cliente
  Future<void> deleteClient(String id) async {
    throw StateError(
      'Exclusão indisponível para preservar os vínculos com ordens de serviço.',
    );
  }
}
