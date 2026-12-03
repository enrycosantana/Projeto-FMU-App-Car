import 'package:flutter/material.dart';

import '../../models/appointment_model.dart';
import '../../services/appointment_service.dart';
import 'appointment_date.dart';
import 'appointment_details_screen.dart';
import 'appointment_form_screen.dart';

class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({super.key, this.watch});

  final Stream<List<AppointmentModel>> Function({
    DateTime? day,
    AppointmentStatus? status,
  })?
  watch;

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  late final _service = AppointmentService();
  late var _appointments = _watch();
  DateTime? _day;
  AppointmentStatus? _status;

  Stream<List<AppointmentModel>> _watch() =>
      (widget.watch ?? _service.watchAppointments)(day: _day, status: _status);

  Future<void> _pickDay() async {
    final date = await pickAppointmentDay(context, _day ?? DateTime.now());
    if (date != null && mounted) _setDay(date);
  }

  void _setDay(DateTime? date) {
    if (_day == date) return;
    setState(() {
      _day = date;
      _appointments = _watch();
    });
  }

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 900),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton.icon(
                  onPressed: () => Navigator.push<void>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AppointmentFormScreen(service: _service),
                    ),
                  ),
                  icon: const Icon(Icons.add),
                  label: const Text('Novo agendamento'),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _pickDay,
                      icon: const Icon(Icons.calendar_today_outlined, size: 18),
                      label: Text(
                        _day == null
                            ? 'Todas as datas'
                            : appointmentDateLabel(_day!),
                      ),
                    ),
                    if (_day != null)
                      TextButton(
                        onPressed: () => _setDay(null),
                        child: const Text('Limpar data'),
                      ),
                  ],
                ),
                DropdownButton<String>(
                  isExpanded: true,
                  value: _status?.name ?? '',
                  onChanged: (value) {
                    if (value == null || value == (_status?.name ?? '')) return;
                    setState(() {
                      _status = value.isEmpty
                          ? null
                          : AppointmentStatus.values.byName(value);
                      _appointments = _watch();
                    });
                  },
                  items: [
                    const DropdownMenuItem(
                      value: '',
                      child: Text('Todos os status'),
                    ),
                    for (final status in AppointmentStatus.values)
                      DropdownMenuItem(
                        value: status.name,
                        child: Text(status.label),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<AppointmentModel>>(
              stream: _appointments,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: TextButton(
                      onPressed: () => setState(() => _appointments = _watch()),
                      child: const Text(
                        'Erro ao carregar a agenda. Tentar novamente',
                      ),
                    ),
                  );
                }
                final appointments = snapshot.data;
                if (appointments == null ||
                    snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (appointments.isEmpty) {
                  return Center(
                    child: Text(
                      _day == null && _status == null
                          ? 'Nenhum agendamento cadastrado.'
                          : 'Nenhum agendamento para os filtros selecionados.',
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: appointments.length,
                  itemBuilder: (context, index) {
                    final appointment = appointments[index];
                    return Card(
                      child: ListTile(
                        title: Text(
                          appointment.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          '${appointmentDateTimeLabel(context, appointment.startsAt)} · ${appointment.status.label}',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.push<void>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AppointmentDetailsScreen(
                              id: appointment.id,
                              service: _service,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}
