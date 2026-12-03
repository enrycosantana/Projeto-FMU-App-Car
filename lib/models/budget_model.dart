import 'package:cloud_firestore/cloud_firestore.dart';

enum BudgetStatus {
  draft('Rascunho'),
  pending('Pendente'),
  approved('Aprovado'),
  rejected('Recusado');

  const BudgetStatus(this.label);
  final String label;

  List<BudgetStatus> get next => switch (this) {
    draft => [pending],
    pending => [approved, rejected],
    approved || rejected => [],
  };
}

enum BudgetItemType {
  service('Serviço'),
  part('Peça');

  const BudgetItemType(this.label);
  final String label;
}

class BudgetItem {
  const BudgetItem({
    required this.type,
    required this.description,
    required this.quantity,
    required this.unitPriceCents,
  });

  final BudgetItemType type;
  final String description;
  final int quantity;
  final int unitPriceCents;

  // Bounded for exact multiplication on Flutter Web and practical form input.
  static const maxQuantity = 999999;
  static const maxUnitPriceCents = 999999999;

  int get totalCents => quantity * unitPriceCents;

  void validate() {
    if (description.trim().isEmpty ||
        description.length > 200 ||
        quantity < 1 ||
        quantity > maxQuantity ||
        unitPriceCents < 0 ||
        unitPriceCents > maxUnitPriceCents) {
      throw ArgumentError(
        'Revise a descrição, a quantidade e o preço dos itens.',
      );
    }
  }

  factory BudgetItem.fromMap(Map<String, dynamic> data) => BudgetItem(
    type: BudgetItemType.values.byName(data['type'] as String),
    description: data['description'] as String,
    quantity: data['quantity'] as int,
    unitPriceCents: data['unitPriceCents'] as int,
  );

  Map<String, dynamic> toMap() => {
    'type': type.name,
    'description': description.trim(),
    'quantity': quantity,
    'unitPriceCents': unitPriceCents,
  };
}

class BudgetModel {
  BudgetModel({
    this.id = '',
    required this.clientId,
    required this.vehicleId,
    required List<BudgetItem> items,
    this.status = BudgetStatus.draft,
    this.serviceOrderId,
    this.createdAt,
  }) : items = List.unmodifiable(items);

  static const maxItems = 8;
  static const legacyMaxItems = 50;
  static const maxTotalCents = 9007199254740991; // Largest safe JS integer.

  final String id;
  final String clientId;
  final String vehicleId;
  final List<BudgetItem> items;
  final BudgetStatus status;
  final String? serviceOrderId;
  final DateTime? createdAt;

  int get totalCents {
    var total = 0;
    for (final item in items) {
      item.validate();
      if (item.totalCents > maxTotalCents - total) {
        throw ArgumentError('O total excede o limite do orçamento.');
      }
      total += item.totalCents;
    }
    return total;
  }

  bool get canEdit => status == BudgetStatus.draft && serviceOrderId == null;
  bool get canConvert =>
      status == BudgetStatus.approved && serviceOrderId == null;

  void validate({int itemLimit = maxItems}) {
    if (items.isEmpty || items.length > itemLimit) {
      throw ArgumentError('Informe de 1 a $itemLimit itens.');
    }
    // Calculates the total and checks that each item and sum are valid.
    totalCents;
  }

  void validateTransition(BudgetStatus target) {
    if (serviceOrderId != null || !status.next.contains(target)) {
      throw StateError('Esta mudança de status não está disponível.');
    }
  }

  factory BudgetModel.fromDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return BudgetModel(
      id: doc.id,
      clientId: data['clientId'] as String,
      vehicleId: data['vehicleId'] as String,
      items: (data['items'] as List)
          .map(
            (item) =>
                BudgetItem.fromMap(Map<String, dynamic>.from(item as Map)),
          )
          .toList(),
      status: BudgetStatus.values.byName(data['status'] as String),
      serviceOrderId: data['serviceOrderId'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}

int? parseBudgetPrice(String input) {
  final match = RegExp(r'^(\d+)(?:[,.](\d{1,2}))?$').firstMatch(input.trim());
  if (match == null) return null;
  final whole = int.tryParse(match[1]!);
  if (whole == null || whole > BudgetItem.maxUnitPriceCents ~/ 100) return null;
  final cents = whole * 100 + int.parse((match[2] ?? '').padRight(2, '0'));
  return cents <= BudgetItem.maxUnitPriceCents ? cents : null;
}

String formatBudgetPrice(int cents) {
  final whole = cents ~/ 100;
  final fraction = (cents % 100).toString().padLeft(2, '0');
  return '$whole,$fraction';
}
