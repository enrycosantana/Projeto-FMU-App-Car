import 'package:cloud_firestore/cloud_firestore.dart';

enum AppointmentStatus {
  scheduled('Agendado'),
  completed('Concluído'),
  cancelled('Cancelado');

  const AppointmentStatus(this.label);

  final String label;
}

class AppointmentModel {
  const AppointmentModel({
    this.id = '',
    required this.clientId,
    required this.vehicleId,
    required this.description,
    required this.startsAt,
    required this.endsAt,
    this.status = AppointmentStatus.scheduled,
    this.createdAt,
    this.updatedAt,
    this.closedAt,
  });

  static const maxDescriptionLength = 500;

  final String id;
  final String clientId;
  final String vehicleId;
  final String description;
  final DateTime startsAt;
  final DateTime endsAt;
  final AppointmentStatus status;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? closedAt;

  bool get canEdit => status == AppointmentStatus.scheduled;

  void validate() {
    if (clientId.trim().isEmpty || vehicleId.trim().isEmpty) {
      throw ArgumentError('Selecione um cliente e um veículo vinculado.');
    }
    final text = description.trim();
    if (text.isEmpty || text.length > maxDescriptionLength) {
      throw ArgumentError(
        'Informe uma descrição de até $maxDescriptionLength caracteres.',
      );
    }
    if (!endsAt.isAfter(startsAt)) {
      throw ArgumentError('O fim deve ser posterior ao início.');
    }
    if (startsAt.toUtc().year < 1 || endsAt.toUtc().year > 9999) {
      throw ArgumentError('Informe datas válidas.');
    }
  }

  bool conflictsWith(AppointmentModel other) =>
      other.status == AppointmentStatus.scheduled &&
      vehicleId == other.vehicleId &&
      (id.isEmpty || id != other.id) &&
      startsAt.isBefore(other.endsAt) &&
      other.startsAt.isBefore(endsAt);

  factory AppointmentModel.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;
    return AppointmentModel(
      id: doc.id,
      clientId: data['clientId'] as String,
      vehicleId: data['vehicleId'] as String,
      description: data['description'] as String,
      startsAt: (data['startsAt'] as Timestamp).toDate().toLocal(),
      endsAt: (data['endsAt'] as Timestamp).toDate().toLocal(),
      status: AppointmentStatus.values.byName(data['status'] as String),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate().toLocal(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate().toLocal(),
      closedAt: (data['closedAt'] as Timestamp?)?.toDate().toLocal(),
    );
  }
}

/// Midnight boundaries in local calendar time, including DST changes.
({DateTime start, DateTime end}) appointmentDayBounds(DateTime date) {
  final local = date.toLocal();
  return (
    start: DateTime(local.year, local.month, local.day),
    end: DateTime(local.year, local.month, local.day + 1),
  );
}
