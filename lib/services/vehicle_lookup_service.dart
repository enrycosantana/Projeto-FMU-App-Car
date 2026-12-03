import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../core/config/emulator_config.dart';

class VehicleLookupService {
  static const String _functionUrl =
      'https://xaoikkxcvdpyvglwlajg.supabase.co/functions/v1/consultar-placa';

  Future<Map<String, dynamic>> searchByPlate(String plate) async {
    if (useFirebaseEmulators) {
      throw StateError(
        'Consulta de placa desativada no emulador. Preencha os dados manualmente.',
      );
    }
    // 1. Verifica se existe um usuário autenticado.
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception(
        'Você precisa estar autenticado para consultar uma placa.',
      );
    }

    // 2. Recupera o token de autenticação do Firebase.
    final idToken = await user.getIdToken();

    if (idToken == null || idToken.isEmpty) {
      throw Exception('Não foi possível validar sua sessão.');
    }

    // 3. Normaliza a placa.
    final normalizedPlate = plate
        .replaceAll('-', '')
        .replaceAll(' ', '')
        .trim()
        .toUpperCase();

    // 4. Envia a requisição para o Supabase.
    final response = await http
        .post(
          Uri.parse(_functionUrl),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $idToken',
            'apikey': 'sb_publishable_g5D1NW-t6HFSqK6rq9x55g_M2W_OuCv',
          },
          body: jsonEncode({'plate': normalizedPlate}),
        )
        .timeout(const Duration(seconds: 30));

    // 5. Converte a resposta recebida.
    final dynamic decodedResponse = jsonDecode(response.body);

    if (decodedResponse is! Map<String, dynamic>) {
      throw Exception('Resposta inválida do serviço de consulta.');
    }

    // 6. Trata possíveis erros.
    if (response.statusCode != 200) {
      final message =
          decodedResponse['message'] ?? 'Não foi possível consultar o veículo.';

      throw Exception(message);
    }

    // 7. Retorna os dados encontrados.
    return decodedResponse;
  }
}
