import 'package:flutter/material.dart';

String appointmentDateLabel(DateTime date) {
  final local = date.toLocal();
  return '${local.day.toString().padLeft(2, '0')}/'
      '${local.month.toString().padLeft(2, '0')}/${local.year}';
}

String appointmentTimeLabel(BuildContext context, DateTime date) =>
    MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(date.toLocal()),
      alwaysUse24HourFormat: true,
    );

String appointmentDateTimeLabel(BuildContext context, DateTime date) =>
    '${appointmentDateLabel(date)} às ${appointmentTimeLabel(context, date)}';

Future<DateTime?> pickAppointmentDay(BuildContext context, DateTime initial) {
  final first = DateTime(1);
  final last = DateTime(9999, 12, 31);
  final local = initial.toLocal();
  final bounded = local.isBefore(first)
      ? first
      : local.isAfter(last)
      ? last
      : local;
  return showDatePicker(
    context: context,
    initialDate: bounded,
    firstDate: first,
    lastDate: last,
    helpText: 'Selecione a data',
    cancelText: 'Cancelar',
    confirmText: 'Confirmar',
    initialEntryMode: DatePickerEntryMode.calendarOnly,
  );
}
