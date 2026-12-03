import 'package:cloud_firestore/cloud_firestore.dart';

Future<int> countDocuments(Query<Map<String, dynamic>> query) async {
  final result = await query.count().get();
  return result.count ?? (throw StateError('Contagem indisponível.'));
}
