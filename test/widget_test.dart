import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_fmu_app_car/models/client_model.dart';
import 'package:projeto_fmu_app_car/models/service_order_model.dart';
import 'package:projeto_fmu_app_car/screens/services/service_order_form_screen.dart';
import 'package:projeto_fmu_app_car/screens/services/services_screen.dart';
import 'package:projeto_fmu_app_car/services/service_order_service.dart';

ServiceOrderModel order(String description, {String status = 'Aberta'}) {
  return ServiceOrderModel(
    id: description,
    clientId: 'cliente',
    vehicleId: 'veiculo',
    description: description,
    mechanic: 'Mecânica',
    status: status,
    createdAt: DateTime(2026, 12, 3),
  );
}

void main() {
  test('aceita os status definidos e recusa status desconhecido', () {
    for (final status in ServiceOrderModel.statuses) {
      expect(
        () => validateServiceOrder(
          order('Freio', status: status),
          clientExists: true,
          vehicleClientId: 'cliente',
        ),
        returnsNormally,
      );
    }
    expect(
      () => validateServiceOrder(
        order('Freio', status: 'Inválido'),
        clientExists: true,
        vehicleClientId: 'cliente',
      ),
      throwsArgumentError,
    );
  });

  test('recusa cliente inexistente e veículo ausente ou de outro cliente', () {
    for (final (clientExists, vehicleClientId) in [
      (false, 'cliente'),
      (true, null),
      (true, 'outro-cliente'),
    ]) {
      expect(
        () => validateServiceOrder(
          order('Freio'),
          clientExists: clientExists,
          vehicleClientId: vehicleClientId,
        ),
        throwsArgumentError,
      );
    }
  });

  testWidgets('lista ordens e combina busca com filtro de status', (
    tester,
  ) async {
    final orders = Stream.value([
      order('Freio dianteiro'),
      order('Freio traseiro', status: 'Concluída'),
      order('Troca de óleo', status: 'Concluída'),
    ]);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ServicesScreen(orders: orders)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Freio dianteiro'), findsOneWidget);
    expect(find.text('Troca de óleo'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'FREIO');
    await tester.pumpAndSettle();
    expect(find.text('Troca de óleo'), findsNothing);

    await tester.tap(find.text('Todos os status'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Concluída').last);
    await tester.pumpAndSettle();
    expect(find.text('Freio dianteiro'), findsNothing);
    expect(find.text('Freio traseiro'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'alinhamento');
    await tester.pumpAndSettle();
    expect(find.text('Nenhuma ordem corresponde aos filtros.'), findsOneWidget);
    expect(find.text('Nova ordem de serviço'), findsOneWidget);
  });

  testWidgets('exibe erro de listagem sem ocultar o cadastro', (tester) async {
    final orders = Stream<List<ServiceOrderModel>>.error(StateError('Falha'));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ServicesScreen(orders: orders)),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Não foi possível carregar as ordens de serviço.'),
      findsOneWidget,
    );
    expect(find.text('Nova ordem de serviço'), findsOneWidget);
  });

  testWidgets('formulário mantém cadastro disponível sem sugestões', (
    tester,
  ) async {
    final clients = Stream<List<ClientModel>>.value([]);
    await tester.pumpWidget(
      MaterialApp(home: ServiceOrderFormScreen(clients: clients)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cadastrar novo cliente'), findsOneWidget);
    expect(find.text('Cadastrar novo veículo'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'sem resultados');
    await tester.pumpAndSettle();

    expect(find.text('Nenhum cliente encontrado.'), findsOneWidget);
    expect(find.text('Cadastrar novo cliente'), findsOneWidget);
    expect(find.text('Cadastrar novo veículo'), findsOneWidget);
    await tester.ensureVisible(find.text('Cadastrar novo veículo'));
    await tester.tap(find.text('Cadastrar novo veículo'));
    await tester.pump();
    expect(
      find.text('Selecione ou cadastre um cliente primeiro.'),
      findsOneWidget,
    );
  });
}
