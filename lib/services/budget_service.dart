import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/budget_model.dart';
import '../models/service_order_model.dart';
import 'client_vehicle_link.dart';
import 'firestore_count.dart';
import 'service_order_service.dart';

class BudgetService {
  BudgetService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _budgets =>
      _firestore.collection('budgets');

  Future<int> countPendingBudgets() => countDocuments(
    _budgets.where('status', isEqualTo: BudgetStatus.pending.name),
  );

  Stream<List<BudgetModel>> getBudgets({BudgetStatus? status}) {
    final query = status == null
        ? _budgets
        : _budgets.where('status', isEqualTo: status.name);
    return query
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map(BudgetModel.fromDocument).toList(),
        );
  }

  Stream<BudgetModel?> watchBudget(String id) => _budgets
      .doc(id)
      .snapshots()
      .map((doc) => doc.exists ? BudgetModel.fromDocument(doc) : null);

  Future<String> saveDraft(BudgetModel budget) async {
    if (!budget.canEdit) {
      throw StateError('Somente rascunhos podem ser editados.');
    }
    budget.validate();
    final isNew = budget.id.isEmpty;
    final ref = isNew ? _budgets.doc() : _budgets.doc(budget.id);
    await _firestore.runTransaction((transaction) async {
      if (!isNew) {
        final current = _requireBudget(await transaction.get(ref));
        if (!current.canEdit) {
          throw StateError('Este orçamento já saiu do rascunho.');
        }
      }
      await _validateLink(transaction, budget);
      final fields = {
        'clientId': budget.clientId,
        'vehicleId': budget.vehicleId,
        'items': budget.items.map((item) => item.toMap()).toList(),
        'totalCents': budget.totalCents,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (isNew) {
        transaction.set(ref, {
          ...fields,
          'status': BudgetStatus.draft.name,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } else {
        transaction.update(ref, fields);
      }
    });
    return ref.id;
  }

  Future<void> changeStatus(String id, BudgetStatus target) async {
    final ref = _budgets.doc(id);
    await _firestore.runTransaction((transaction) async {
      final budget = _requireBudget(await transaction.get(ref));
      budget.validateTransition(target);
      if (target != BudgetStatus.rejected) {
        budget.validate();
        await _validateLink(transaction, budget);
      }
      transaction.update(ref, {
        'status': target.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<String> convertToServiceOrder(
    String id, {
    required String mechanic,
  }) async {
    final ref = _budgets.doc(id);
    try {
      return await _firestore.runTransaction((transaction) async {
        final budget = _requireBudget(await transaction.get(ref));
        if (budget.serviceOrderId case final existing?) return existing;
        if (!budget.canConvert) {
          throw StateError('Aprove o orçamento antes de converter.');
        }
        budget.validate(itemLimit: BudgetModel.legacyMaxItems);

        final orderId = await ServiceOrderService(firestore: _firestore)
            .createInTransaction(
              transaction,
              ServiceOrderModel(
                id: '',
                clientId: budget.clientId,
                vehicleId: budget.vehicleId,
                budgetId: budget.id,
                description: budget.items
                    .map(
                      (item) =>
                          '${item.quantity} × ${item.description.trim()} (${item.type.label})',
                    )
                    .join('\n'),
                mechanic: mechanic,
                createdAt: DateTime.now(),
              ),
            );
        transaction.update(ref, {
          'serviceOrderId': orderId,
          'convertedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        return orderId;
      });
    } on FirebaseException catch (error) {
      if (error.code != 'permission-denied' && error.code != 'aborted') rethrow;
      // Rules may see the winning commit before this transaction is retried.
      // Only resolve the error when the server confirms a completed conversion.
      final current = await ref.get(const GetOptions(source: Source.server));
      if (current.data()?['serviceOrderId'] case final String existing) {
        return existing;
      }
      rethrow;
    }
  }

  BudgetModel _requireBudget(DocumentSnapshot<Map<String, dynamic>> doc) {
    if (!doc.exists) throw StateError('Orçamento indisponível.');
    return BudgetModel.fromDocument(doc);
  }

  Future<void> _validateLink(Transaction transaction, BudgetModel budget) =>
      validateClientVehicleLink(
        _firestore,
        transaction,
        clientId: budget.clientId,
        vehicleId: budget.vehicleId,
      );
}
