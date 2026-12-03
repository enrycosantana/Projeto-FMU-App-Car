import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_fmu_app_car/models/appointment_model.dart';
import 'package:projeto_fmu_app_car/models/service_order_model.dart';
import 'package:projeto_fmu_app_car/screens/dashboard/home_tab.dart';
import 'package:projeto_fmu_app_car/services/dashboard_service.dart';

final _asOf = DateTime(2026, 12, 3, 9);
final _order = ServiceOrderModel(
  id: 'ordem',
  clientId: 'cliente',
  vehicleId: 'veiculo',
  description: 'Revisão de freios',
  mechanic: 'Mecânico',
  status: 'Aguardando peças',
  createdAt: _asOf,
);
final _appointment = AppointmentModel(
  id: 'horario',
  clientId: 'cliente',
  vehicleId: 'veiculo',
  description: 'Diagnóstico',
  startsAt: DateTime(2026, 12, 3, 11),
  endsAt: DateTime(2026, 12, 3, 12),
);

DashboardData _data({
  Future<int>? active,
  Future<List<ServiceOrderModel>>? orders,
  Future<List<AppointmentModel>>? appointments,
}) => DashboardData(
  asOf: _asOf,
  clients: Future.value(8),
  vehicles: Future.value(12),
  activeOrders: active ?? Future.value(3),
  pendingBudgets: Future.value(2),
  appointmentsToday: Future.value(0),
  recentOrders: orders ?? Future.value([_order]),
  upcomingAppointments: appointments ?? Future.value([_appointment]),
);

Widget _screen(
  DashboardData Function() load, {
  VoidCallback? clients,
  VoidCallback? orders,
  VoidCallback? schedule,
}) => MaterialApp(
  home: Scaffold(
    body: HomeTab(
      load: load,
      onClients: clients ?? () {},
      onServices: orders ?? () {},
      onAppointments: schedule ?? () {},
    ),
  ),
);

void main() {
  test('OS ativas incluem os três estados de atendimento em aberto', () {
    expect(ServiceOrderModel.activeStatuses, [
      'Aberta',
      'Em andamento',
      'Aguardando peças',
    ]);
    expect(ServiceOrderModel.activeStatuses, isNot(contains('Concluída')));
    expect(ServiceOrderModel.activeStatuses, isNot(contains('Cancelada')));
  });

  test('dia local começa à meia-noite e exclui a meia-noite seguinte', () {
    final bounds = appointmentDayBounds(DateTime(2026, 12, 31, 23, 59));
    expect(bounds.start, DateTime(2026, 12, 31));
    expect(bounds.end, DateTime(2027, 1, 1));
    expect(bounds.start.isUtc, isFalse);
    expect(bounds.end.isUtc, isFalse);
  });

  testWidgets('mostra contagens reais fornecidas e registros das listas', (
    tester,
  ) async {
    await tester.pumpWidget(_screen(_data));
    await tester.pumpAndSettle();

    expect(find.text('OS ativas'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Orçamentos pendentes'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Agendados para 03/12/2026'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
    expect(find.text('Revisão de freios'), findsOneWidget);
    expect(find.text('Aguardando peças · 03/12/2026'), findsOneWidget);
    expect(find.text('Diagnóstico'), findsOneWidget);
    expect(find.text('03/12/2026 às 11:00'), findsOneWidget);
  });

  testWidgets('distingue carregamento, erro, ausência de dados e zero', (
    tester,
  ) async {
    final active = Completer<int>();
    final orders = Completer<List<ServiceOrderModel>>();
    await tester.pumpWidget(
      _screen(
        () => _data(
          active: active.future,
          orders: orders.future,
          appointments: Future.value([]),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Carregando…'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text('0'), findsOneWidget);

    active.completeError(StateError('Sem acesso'));
    orders.completeError(StateError('Sem acesso'));
    await tester.pumpAndSettle();
    expect(find.text('Não foi possível carregar.'), findsOneWidget);
    expect(find.text('Não foi possível carregar esta lista.'), findsOneWidget);
    expect(find.text('Nenhum agendamento futuro.'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
  });

  testWidgets(
    'atualização busca uma nova vez e atalhos acionam as abas corretas',
    (tester) async {
      var loads = 0;
      final destinations = <String>[];
      await tester.pumpWidget(
        _screen(
          () => _data(active: Future.value(++loads)),
          clients: () => destinations.add('clientes'),
          orders: () => destinations.add('ordens'),
          schedule: () => destinations.add('agenda'),
        ),
      );
      await tester.pumpAndSettle();
      expect(loads, 1);

      await tester.tap(find.byTooltip('Atualizar painel'));
      await tester.pumpAndSettle();
      expect(loads, 2);

      for (final label in [
        'Veículos por cliente',
        'Ver todas as OS',
        'Ver agenda',
      ]) {
        final target = find.text(label);
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pump();
      }
      expect(destinations, ['clientes', 'ordens', 'agenda']);
      expect(loads, 2);
    },
  );

  testWidgets('painel continua navegável em tela estreita com texto ampliado', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(_screen(_data));
    await tester.pumpAndSettle();
    final target = find.text('Ver agenda');
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    expect(target.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
