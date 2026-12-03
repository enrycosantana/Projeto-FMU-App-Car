import 'package:flutter/material.dart';

import '../../components/client_vehicle_picker.dart';
import '../../models/appointment_model.dart';
import '../../services/appointment_service.dart';
import 'appointment_date.dart';

class AppointmentFormScreen extends StatefulWidget {
  const AppointmentFormScreen({
    super.key,
    required this.service,
    this.appointment,
  });

  final AppointmentService service;
  final AppointmentModel? appointment;

  @override
  State<AppointmentFormScreen> createState() => _AppointmentFormScreenState();
}

class _AppointmentFormScreenState extends State<AppointmentFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _description = TextEditingController(
    text: widget.appointment?.description,
  );
  late var _clientId = widget.appointment?.clientId;
  late var _vehicleId = widget.appointment?.vehicleId;
  late var _startsAt =
      widget.appointment?.startsAt.toLocal() ?? _nextQuarterHour();
  late var _endsAt =
      widget.appointment?.endsAt.toLocal() ??
      _startsAt.add(const Duration(hours: 1));
  bool _saving = false;

  DateTime _nextQuarterHour() {
    final now = DateTime.now();
    final throughMinute = now.subtract(
      Duration(
        seconds: now.second,
        milliseconds: now.millisecond,
        microseconds: now.microsecond,
      ),
    );
    return throughMinute.add(Duration(minutes: 15 - now.minute % 15));
  }

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _chooseDateTime({
    required bool start,
    required bool date,
  }) async {
    final previous = start ? _startsAt : _endsAt;
    var day = previous;
    var time = TimeOfDay.fromDateTime(previous);
    if (date) {
      final chosen = await pickAppointmentDay(context, previous);
      if (chosen == null || !mounted) return;
      day = chosen;
    } else {
      final chosen = await showTimePicker(
        context: context,
        initialTime: time,
        helpText: 'Selecione o horário',
        cancelText: 'Cancelar',
        confirmText: 'Confirmar',
        hourLabelText: 'Hora',
        minuteLabelText: 'Minuto',
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        ),
      );
      if (chosen == null || !mounted) return;
      time = chosen;
    }
    final selected = DateTime(
      day.year,
      day.month,
      day.day,
      time.hour,
      time.minute,
    );
    if (selected.day != day.day ||
        selected.hour != time.hour ||
        selected.minute != time.minute) {
      _message('Este horário não existe no fuso local. Escolha outro horário.');
      return;
    }
    setState(() {
      if (start) {
        final duration = _endsAt.difference(_startsAt);
        _startsAt = selected;
        if (duration > Duration.zero) {
          _endsAt = selected.add(duration).toLocal();
        }
      } else {
        _endsAt = selected;
      }
    });
  }

  Future<bool> _confirmIfConflict(AppointmentModel appointment) async {
    bool conflict;
    try {
      conflict = await widget.service.hasPossibleConflict(appointment);
    } catch (_) {
      if (mounted) _message('Não foi possível verificar conflitos de horário.');
      return true;
    }
    if (!mounted || !conflict) return mounted;
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Possível conflito de horário'),
            content: const Text(
              'Este veículo já tem um agendamento ativo que se sobrepõe ao horário selecionado.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Revisar horário'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Salvar mesmo assim'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    final appointment = AppointmentModel(
      id: widget.appointment?.id ?? '',
      clientId: _clientId ?? '',
      vehicleId: _vehicleId ?? '',
      description: _description.text,
      startsAt: _startsAt,
      endsAt: _endsAt,
    );
    setState(() => _saving = true);
    try {
      appointment.validate();
      if (!await _confirmIfConflict(appointment) || !mounted) return;
      await widget.service.save(appointment);
      if (mounted) Navigator.pop(context);
    } on ArgumentError catch (error) {
      if (mounted) _message(error.message.toString());
    } on StateError catch (error) {
      if (mounted) _message(error.message);
    } catch (_) {
      if (mounted) _message('Não foi possível salvar o agendamento.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _dateTimeFields(String label, DateTime value, {required bool start}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => _chooseDateTime(start: start, date: true),
                icon: const Icon(Icons.calendar_today_outlined, size: 18),
                label: Text(appointmentDateLabel(value)),
              ),
              OutlinedButton.icon(
                onPressed: () => _chooseDateTime(start: start, date: false),
                icon: const Icon(Icons.schedule, size: 18),
                label: Text(appointmentTimeLabel(context, value)),
              ),
            ],
          ),
        ],
      );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: Scaffold(
      appBar: AppBar(
        title: Text(
          widget.appointment == null
              ? 'Novo agendamento'
              : 'Editar agendamento',
        ),
      ),
      body: AbsorbPointer(
        absorbing: _saving,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  ClientVehiclePicker(
                    clientId: _clientId,
                    vehicleId: _vehicleId,
                    onChanged: (clientId, vehicleId) => setState(() {
                      _clientId = clientId;
                      _vehicleId = vehicleId;
                    }),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _description,
                    maxLines: 3,
                    maxLength: AppointmentModel.maxDescriptionLength,
                    decoration: const InputDecoration(labelText: 'Descrição'),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Informe a descrição.'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  _dateTimeFields('Início', _startsAt, start: true),
                  const SizedBox(height: 16),
                  _dateTimeFields('Fim', _endsAt, start: false),
                  const SizedBox(height: 24),
                  if (_saving) const LinearProgressIndicator(),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: const Text('Salvar agendamento'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
