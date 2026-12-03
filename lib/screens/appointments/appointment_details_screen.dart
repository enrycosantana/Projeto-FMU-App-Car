import 'package:flutter/material.dart';

import '../../components/client_vehicle_summary.dart';
import '../../models/appointment_model.dart';
import '../../services/appointment_service.dart';
import 'appointment_date.dart';
import 'appointment_form_screen.dart';

class AppointmentDetailsScreen extends StatefulWidget {
  const AppointmentDetailsScreen({
    super.key,
    required this.id,
    required this.service,
  });

  final String id;
  final AppointmentService service;

  @override
  State<AppointmentDetailsScreen> createState() =>
      _AppointmentDetailsScreenState();
}

class _AppointmentDetailsScreenState extends State<AppointmentDetailsScreen> {
  late final _appointment = widget.service.watchAppointment(widget.id);
  bool _busy = false;

  Future<void> _close(AppointmentStatus status) async {
    if (_busy) return;
    final cancel = status == AppointmentStatus.cancelled;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(cancel ? 'Cancelar agendamento?' : 'Concluir agendamento?'),
        content: Text(
          cancel
              ? 'O agendamento ficará no histórico como cancelado.'
              : 'O agendamento ficará no histórico como concluído.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Voltar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              cancel ? 'Confirmar cancelamento' : 'Confirmar conclusão',
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.service.close(widget.id, status);
    } on StateError catch (error) {
      if (mounted) _message(error.message);
    } catch (_) {
      if (mounted) _message('Não foi possível atualizar o agendamento.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Detalhes do agendamento')),
    body: StreamBuilder<AppointmentModel?>(
      stream: _appointment,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text('Não foi possível carregar o agendamento.'),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final appointment = snapshot.data;
        if (appointment == null) {
          return const Center(child: Text('Agendamento indisponível.'));
        }
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                ListTile(
                  title: const Text('Status'),
                  subtitle: Text(appointment.status.label),
                ),
                ListTile(
                  title: const Text('Descrição'),
                  subtitle: Text(appointment.description),
                ),
                ClientVehicleSummary(
                  key: ValueKey((appointment.clientId, appointment.vehicleId)),
                  clientId: appointment.clientId,
                  vehicleId: appointment.vehicleId,
                ),
                ListTile(
                  title: const Text('Início'),
                  subtitle: Text(
                    appointmentDateTimeLabel(context, appointment.startsAt),
                  ),
                ),
                ListTile(
                  title: const Text('Fim'),
                  subtitle: Text(
                    appointmentDateTimeLabel(context, appointment.endsAt),
                  ),
                ),
                if (appointment.closedAt case final closed?)
                  ListTile(
                    title: Text(
                      appointment.status == AppointmentStatus.cancelled
                          ? 'Cancelado em'
                          : 'Concluído em',
                    ),
                    subtitle: Text(appointmentDateTimeLabel(context, closed)),
                  ),
                if (appointment.canEdit) ...[
                  const SizedBox(height: 16),
                  if (_busy) const LinearProgressIndicator(),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _busy
                            ? null
                            : () => Navigator.push<void>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => AppointmentFormScreen(
                                    service: widget.service,
                                    appointment: appointment,
                                  ),
                                ),
                              ),
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Editar'),
                      ),
                      FilledButton(
                        onPressed: _busy
                            ? null
                            : () => _close(AppointmentStatus.completed),
                        child: const Text('Concluir'),
                      ),
                      OutlinedButton(
                        onPressed: _busy
                            ? null
                            : () => _close(AppointmentStatus.cancelled),
                        child: const Text('Cancelar agendamento'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    ),
  );
}
