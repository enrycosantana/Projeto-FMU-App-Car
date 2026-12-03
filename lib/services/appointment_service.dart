import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/appointment_model.dart';
import 'client_vehicle_link.dart';
import 'firestore_count.dart';

class AppointmentService {
  AppointmentService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _appointments =>
      _firestore.collection('appointments');

  Query<Map<String, dynamic>> _filteredAppointments({
    DateTime? day,
    AppointmentStatus? status,
  }) {
    Query<Map<String, dynamic>> query = _appointments;
    if (status != null) {
      query = query.where('status', isEqualTo: status.name);
    }
    if (day != null) {
      final bounds = appointmentDayBounds(day);
      query = query
          .where(
            'startsAt',
            isGreaterThanOrEqualTo: Timestamp.fromDate(bounds.start),
          )
          .where('startsAt', isLessThan: Timestamp.fromDate(bounds.end));
    }
    return query;
  }

  Stream<List<AppointmentModel>> watchAppointments({
    DateTime? day,
    AppointmentStatus? status,
  }) => _filteredAppointments(day: day, status: status)
      .orderBy('startsAt')
      .snapshots()
      .map(
        (snapshot) => snapshot.docs.map(AppointmentModel.fromDocument).toList(),
      );

  Future<int> countScheduledForDay(DateTime day) => countDocuments(
    _filteredAppointments(day: day, status: AppointmentStatus.scheduled),
  );

  Future<List<AppointmentModel>> getUpcomingAppointments({
    required DateTime from,
    required int limit,
  }) async {
    final snapshot =
        await _filteredAppointments(status: AppointmentStatus.scheduled)
            .where('startsAt', isGreaterThanOrEqualTo: Timestamp.fromDate(from))
            .orderBy('startsAt')
            .limit(limit)
            .get(const GetOptions(source: Source.server));
    return snapshot.docs.map(AppointmentModel.fromDocument).toList();
  }

  Stream<AppointmentModel?> watchAppointment(String id) => _appointments
      .doc(id)
      .snapshots()
      .map((doc) => doc.exists ? AppointmentModel.fromDocument(doc) : null);

  // Advisory check only. Concurrent writes can still overlap.
  Future<bool> hasPossibleConflict(AppointmentModel appointment) async {
    final snapshot = await _appointments
        .where('vehicleId', isEqualTo: appointment.vehicleId)
        .where('status', isEqualTo: AppointmentStatus.scheduled.name)
        .where('startsAt', isLessThan: Timestamp.fromDate(appointment.endsAt))
        .get();
    return snapshot.docs
        .map(AppointmentModel.fromDocument)
        .any(appointment.conflictsWith);
  }

  Future<String> save(AppointmentModel appointment) async {
    appointment.validate();
    if (!appointment.canEdit) {
      throw StateError('Somente agendamentos ativos podem ser editados.');
    }
    final isNew = appointment.id.isEmpty;
    final ref = isNew ? _appointments.doc() : _appointments.doc(appointment.id);
    await _firestore.runTransaction((transaction) async {
      if (!isNew) _requireScheduled(await transaction.get(ref));
      await validateClientVehicleLink(
        _firestore,
        transaction,
        clientId: appointment.clientId,
        vehicleId: appointment.vehicleId,
      );
      final fields = {
        'clientId': appointment.clientId,
        'vehicleId': appointment.vehicleId,
        'description': appointment.description.trim(),
        'startsAt': Timestamp.fromDate(appointment.startsAt),
        'endsAt': Timestamp.fromDate(appointment.endsAt),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (isNew) {
        transaction.set(ref, {
          ...fields,
          'status': AppointmentStatus.scheduled.name,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } else {
        transaction.update(ref, fields);
      }
    });
    return ref.id;
  }

  Future<void> close(String id, AppointmentStatus status) async {
    if (status == AppointmentStatus.scheduled) {
      throw ArgumentError('Escolha concluir ou cancelar o agendamento.');
    }
    final ref = _appointments.doc(id);
    await _firestore.runTransaction((transaction) async {
      _requireScheduled(await transaction.get(ref));
      transaction.update(ref, {
        'status': status.name,
        'closedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  void _requireScheduled(DocumentSnapshot<Map<String, dynamic>> doc) {
    if (!doc.exists) throw StateError('Agendamento indisponível.');
    if (doc.data()?['status'] != AppointmentStatus.scheduled.name) {
      throw StateError('Este agendamento já foi concluído ou cancelado.');
    }
  }
}
