import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_fmu_app_car/models/appointment_model.dart';
import 'package:projeto_fmu_app_car/screens/appointments/appointments_screen.dart';
import 'package:projeto_fmu_app_car/services/appointment_service.dart';

import 'support/transaction_test_firestore.dart';

AppointmentModel appointment({
  String id = '',
  String vehicleId = 'carro',
  String description = 'Revisão programada',
  DateTime? start,
  DateTime? end,
  AppointmentStatus status = AppointmentStatus.scheduled,
}) {
  final begins = start ?? DateTime(2026, 12, 3, 9);
  return AppointmentModel(
    id: id,
    clientId: 'cliente',
    vehicleId: vehicleId,
    description: description,
    startsAt: begins,
    endsAt: end ?? begins.add(const Duration(hours: 1)),
    status: status,
  );
}

void main() {
  test('valida intervalo, descrição e vínculo preenchido', () {
    expect(appointment().validate, returnsNormally);
    expect(appointment(description: ' ').validate, throwsArgumentError);
    expect(appointment(vehicleId: '').validate, throwsArgumentError);
    expect(
      appointment(end: DateTime(2026, 12, 3, 9)).validate,
      throwsArgumentError,
    );
    expect(
      appointment(end: DateTime(2026, 12, 3, 8)).validate,
      throwsArgumentError,
    );
  });

  test(
    'detecta só sobreposição com outro agendamento ativo do mesmo veículo',
    () {
      final current = appointment(id: 'um');
      final start = DateTime(2026, 12, 3, 9, 30);
      expect(
        current.conflictsWith(appointment(id: 'dois', start: start)),
        isTrue,
      );
      expect(
        current.conflictsWith(appointment(id: 'um', start: start)),
        isFalse,
      );
      expect(
        current.conflictsWith(
          appointment(id: 'dois', vehicleId: 'outro', start: start),
        ),
        isFalse,
      );
      expect(
        current.conflictsWith(
          appointment(
            id: 'dois',
            start: start,
            status: AppointmentStatus.cancelled,
          ),
        ),
        isFalse,
      );
      expect(
        current.conflictsWith(
          appointment(id: 'dois', start: DateTime(2026, 12, 3, 10)),
        ),
        isFalse,
      );
    },
  );

  test('usa um intervalo de calendário local com fim exclusivo', () {
    final bounds = appointmentDayBounds(DateTime(2026, 12, 31, 10));
    expect(bounds.start, DateTime(2026, 12, 31));
    expect(bounds.end, DateTime(2027, 1, 1));
  });

  test(
    'grava timestamps, preserva criação na edição e histórico no cancelamento',
    () async {
      final database = TransactionTestFirestore();
      final service = AppointmentService(firestore: database);
      final id = await service.save(appointment());
      final document = database.documents['appointments/$id']!;
      expect(document['status'], AppointmentStatus.scheduled.name);
      expect(document['startsAt'], Timestamp.fromDate(appointment().startsAt));
      expect(document['endsAt'], Timestamp.fromDate(appointment().endsAt));
      final createdAt = document['createdAt'];
      expect(createdAt, isA<Timestamp>());

      await service.save(
        appointment(id: id, description: '  Revisão e pneus  '),
      );
      expect(document['createdAt'], createdAt);
      expect(document['description'], 'Revisão e pneus');

      await service.close(id, AppointmentStatus.cancelled);
      expect(document['status'], AppointmentStatus.cancelled.name);
      expect(document['closedAt'], isA<Timestamp>());
      expect(document['description'], 'Revisão e pneus');
      await expectLater(service.save(appointment(id: id)), throwsStateError);
      await expectLater(
        service.close(id, AppointmentStatus.completed),
        throwsStateError,
      );
    },
  );

  test(
    'recusa veículo de outro cliente e mudanças em registros concluídos',
    () async {
      final database = TransactionTestFirestore();
      final service = AppointmentService(firestore: database);
      await expectLater(
        service.save(appointment(vehicleId: 'outro')),
        throwsArgumentError,
      );
      expect(
        database.documents.keys.where(
          (path) => path.startsWith('appointments/'),
        ),
        isEmpty,
      );
      final id = await service.save(appointment());
      await service.close(id, AppointmentStatus.completed);
      await expectLater(service.save(appointment(id: id)), throwsStateError);
      expect(
        database.documents['appointments/$id']!['status'],
        AppointmentStatus.completed.name,
      );
    },
  );

  testWidgets(
    'exibe o início local e consulta novamente ao filtrar data e status',
    (tester) async {
      DateTime? requestedDay;
      AppointmentStatus? requestedStatus;
      final record = appointment(id: 'um');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppointmentsScreen(
              watch: ({day, status}) {
                requestedDay = day;
                requestedStatus = status;
                return Stream.value(
                  day == null && status == null ? [record] : [],
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Revisão programada'), findsOneWidget);
      expect(find.text('03/12/2026 às 09:00 · Agendado'), findsOneWidget);

      await tester.tap(find.text('Todos os status'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelado').last);
      await tester.pumpAndSettle();
      expect(requestedStatus, AppointmentStatus.cancelled);
      expect(
        find.text('Nenhum agendamento para os filtros selecionados.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Todas as datas'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();
      expect(requestedDay, isNotNull);
      expect(requestedStatus, AppointmentStatus.cancelled);
      await tester.tap(find.text('Limpar data'));
      await tester.pumpAndSettle();
      expect(requestedDay, isNull);
      expect(find.text('Novo agendamento'), findsOneWidget);
    },
  );
}
