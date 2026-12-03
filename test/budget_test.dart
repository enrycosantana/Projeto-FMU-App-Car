import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_fmu_app_car/models/budget_model.dart';
import 'package:projeto_fmu_app_car/models/service_order_model.dart';
import 'package:projeto_fmu_app_car/screens/budgets/budgets_screen.dart';
import 'package:projeto_fmu_app_car/services/budget_service.dart';
import 'package:projeto_fmu_app_car/services/service_order_service.dart';

import 'support/transaction_test_firestore.dart';

const labor = BudgetItem(
  type: BudgetItemType.service,
  description: 'Troca do filtro',
  quantity: 2,
  unitPriceCents: 4050,
);
const part = BudgetItem(
  type: BudgetItemType.part,
  description: 'Filtro',
  quantity: 1,
  unitPriceCents: 1299,
);

BudgetModel draft({String vehicleId = 'carro'}) => BudgetModel(
  clientId: 'cliente',
  vehicleId: vehicleId,
  items: [labor, part],
);

void main() {
  test('calcula valores exatos em centavos e rejeita preços inválidos', () {
    expect(parseBudgetPrice('12,99'), 1299);
    expect(parseBudgetPrice('40.5'), 4050);
    expect(parseBudgetPrice('0'), 0);
    expect(draft().totalCents, 9399);
    expect(formatBudgetPrice(9399), '93,99');
    for (final price in ['-1', '1,009', '1e3', '1.000,00', '10000000']) {
      expect(parseBudgetPrice(price), isNull);
    }
    expect(
      () => const BudgetItem(
        type: BudgetItemType.part,
        description: 'Filtro',
        quantity: 0,
        unitPriceCents: 1,
      ).validate(),
      throwsArgumentError,
    );
  });

  test('valida novo limite e mantém compatibilidade com aprovados legados', () {
    final legacy = BudgetModel(
      clientId: 'cliente',
      vehicleId: 'carro',
      status: BudgetStatus.approved,
      items: List.filled(BudgetModel.legacyMaxItems, labor),
    );
    expect(legacy.validate, throwsArgumentError);
    expect(
      () => legacy.validate(itemLimit: BudgetModel.legacyMaxItems),
      returnsNormally,
    );
    expect(legacy.totalCents, labor.totalCents * BudgetModel.legacyMaxItems);
  });

  test(
    'segue o fluxo de aprovação e bloqueia mudanças fora da etapa',
    () async {
      final db = TransactionTestFirestore();
      final service = BudgetService(firestore: db);
      final id = await service.saveDraft(draft());
      await expectLater(
        service.changeStatus(id, BudgetStatus.approved),
        throwsStateError,
      );
      await service.changeStatus(id, BudgetStatus.pending);
      await service.changeStatus(id, BudgetStatus.rejected);
      await expectLater(
        service.changeStatus(id, BudgetStatus.approved),
        throwsStateError,
      );
      await expectLater(
        service.convertToServiceOrder(id, mechanic: 'Ana'),
        throwsStateError,
      );
      expect(db.documents['budgets/$id']!['status'], 'rejected');
    },
  );

  test(
    'grava uma única OS ao converter duas vezes e preserva o vínculo',
    () async {
      final db = TransactionTestFirestore();
      final service = BudgetService(firestore: db);
      final orders = ServiceOrderService(firestore: db);
      final id = await service.saveDraft(draft());
      await service.changeStatus(id, BudgetStatus.pending);
      await service.changeStatus(id, BudgetStatus.approved);
      await expectLater(
        service.convertToServiceOrder(id, mechanic: ' '),
        throwsArgumentError,
      );
      expect(
        db.documents['budgets/$id']!.containsKey('serviceOrderId'),
        isFalse,
      );
      final ids = await Future.wait([
        service.convertToServiceOrder(id, mechanic: 'Ana'),
        service.convertToServiceOrder(id, mechanic: 'Bruno'),
      ]);
      expect(ids[0], ids[1]);
      expect(
        db.documents.keys.where((path) => path.startsWith('service_orders/')),
        hasLength(1),
      );

      final os = db.documents['service_orders/${ids.first}']!;
      expect(db.documents['budgets/$id']!['serviceOrderId'], ids.first);
      expect(os['budgetId'], id);
      expect(os['mechanic'], 'Ana');
      expect(os['description'], contains(labor.description));
      expect(os['status'], 'Aberta');
      await expectLater(orders.deleteServiceOrder(ids.first), throwsStateError);
      await expectLater(
        orders.updateServiceOrder(
          ids.first,
          ServiceOrderModel(
            id: ids.first,
            clientId: 'cliente',
            vehicleId: 'outro',
            description: 'Revisão',
            mechanic: 'Ana',
            createdAt: DateTime(2026),
          ),
        ),
        throwsStateError,
      );
      await orders.updateServiceOrder(
        ids.first,
        ServiceOrderModel(
          id: ids.first,
          clientId: 'cliente',
          vehicleId: 'carro',
          description: 'Revisão',
          mechanic: 'Ana',
          status: 'Em andamento',
          createdAt: DateTime(2026),
        ),
      );
      expect(db.documents['service_orders/${ids.first}']!['budgetId'], id);
      expect(
        db.documents['service_orders/${ids.first}']!['status'],
        'Em andamento',
      );
    },
  );

  test('recusa vínculo inválido no cadastro e na conversão', () async {
    final db = TransactionTestFirestore();
    final service = BudgetService(firestore: db);
    await expectLater(
      service.saveDraft(draft(vehicleId: 'outro')),
      throwsArgumentError,
    );
    final id = await service.saveDraft(draft());
    await service.changeStatus(id, BudgetStatus.pending);
    await service.changeStatus(id, BudgetStatus.approved);
    db.documents.remove('vehicles/carro');
    await expectLater(
      service.convertToServiceOrder(id, mechanic: 'Ana'),
      throwsArgumentError,
    );
    expect(db.documents['budgets/$id']!['serviceOrderId'], isNull);
    expect(
      db.documents.keys.where((path) => path.startsWith('service_orders/')),
      isEmpty,
    );
  });

  testWidgets('lista orçamento com total e responde à busca', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: BudgetsScreen(budgets: Stream.value([draft()]))),
    );
    await tester.pumpAndSettle();
    expect(find.text('Troca do filtro'), findsOneWidget);
    expect(find.text('Rascunho · R\$ 93,99'), findsOneWidget);
    expect(find.text('Novo orçamento'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'pneu');
    await tester.pumpAndSettle();
    expect(find.text('Nenhum orçamento encontrado.'), findsOneWidget);
  });
}
