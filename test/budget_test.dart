import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_fmu_app_car/models/budget_model.dart';
import 'package:projeto_fmu_app_car/models/service_order_model.dart';
import 'package:projeto_fmu_app_car/screens/budgets/budgets_screen.dart';
import 'package:projeto_fmu_app_car/services/budget_service.dart';
import 'package:projeto_fmu_app_car/services/service_order_service.dart';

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

  test(
    'segue o fluxo de aprovação e bloqueia mudanças fora da etapa',
    () async {
      final db = _Database();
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
      final db = _Database();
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
    final db = _Database();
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

// A local test double serializes commits and applies buffered writes atomically.
// Firestore permissions and retry semantics require a Firebase integration test.
class _Database implements FirebaseFirestore {
  final Map<String, Map<String, dynamic>> documents = {
    'clients/cliente': {'name': 'Cliente'},
    'vehicles/carro': {'clientId': 'cliente'},
    'vehicles/outro': {'clientId': 'outro-cliente'},
  };
  Future<void> _last = Future<void>.value();
  int _nextId = 0;

  @override
  CollectionReference<Map<String, dynamic>> collection(String path) =>
      _Collection(this, path);

  @override
  Future<T> runTransaction<T>(
    TransactionHandler<T> transactionHandler, {
    Duration timeout = const Duration(seconds: 30),
    int maxAttempts = 5,
  }) async {
    final previous = _last;
    final done = Completer<void>();
    _last = done.future;
    await previous;
    try {
      final transaction = _Transaction(documents);
      final result = await transactionHandler(transaction);
      for (final write in transaction.writes) {
        write();
      }
      return result;
    } finally {
      done.complete();
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// ignore: subtype_of_sealed_class
class _Collection implements CollectionReference<Map<String, dynamic>> {
  _Collection(this.database, this.path);

  final _Database database;
  @override
  final String path;

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) =>
      _Reference(this.path, path ?? 'doc-${database._nextId++}');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// ignore: subtype_of_sealed_class
class _Reference implements DocumentReference<Map<String, dynamic>> {
  _Reference(this.collectionPath, this.id);

  final String collectionPath;
  @override
  final String id;

  @override
  String get path => '$collectionPath/$id';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// ignore: subtype_of_sealed_class
class _Snapshot<T extends Object?> implements DocumentSnapshot<T> {
  _Snapshot(this.id, this._data);

  @override
  final String id;
  final T? _data;

  @override
  bool get exists => _data != null;

  @override
  T? data() => _data;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Transaction implements Transaction {
  _Transaction(this.documents);

  final Map<String, Map<String, dynamic>> documents;
  final writes = <void Function()>[];

  @override
  Future<DocumentSnapshot<T>> get<T extends Object?>(
    DocumentReference<T> ref,
  ) async {
    if (writes.isNotEmpty) throw StateError('Read after write');
    return _Snapshot<T>(ref.id, documents[ref.path] as T?);
  }

  @override
  Transaction set<T>(DocumentReference<T> ref, T data, [SetOptions? options]) {
    writes.add(
      () => documents[ref.path] = _resolveTimestamps(
        data as Map<String, dynamic>,
      ),
    );
    return this;
  }

  @override
  Transaction update(DocumentReference ref, Map<Object, Object?> data) {
    writes.add(() => documents[ref.path]!.addAll(_resolveTimestamps(data)));
    return this;
  }

  Map<String, dynamic> _resolveTimestamps(Map<Object, Object?> data) => {
    for (final entry in data.entries)
      entry.key as String: entry.value is FieldValue
          ? Timestamp(1, 0)
          : entry.value,
  };

  @override
  Transaction delete(DocumentReference ref) {
    writes.add(() => documents.remove(ref.path));
    return this;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
