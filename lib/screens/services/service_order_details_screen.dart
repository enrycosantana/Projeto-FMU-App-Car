import 'package:flutter/material.dart';

import '../../models/client_model.dart';
import '../../models/service_order_model.dart';
import '../../models/vehicle_model.dart';
import '../../services/client_service.dart';
import '../../services/service_order_service.dart';
import '../../services/vehicle_service.dart';
import 'service_order_form_screen.dart';

class ServiceOrderDetailsScreen extends StatefulWidget {
  const ServiceOrderDetailsScreen({super.key, required this.orderId});

  final String orderId;

  @override
  State<ServiceOrderDetailsScreen> createState() =>
      _ServiceOrderDetailsScreenState();
}

class _ServiceOrderDetailsScreenState extends State<ServiceOrderDetailsScreen> {
  final _service = ServiceOrderService();
  late var _details = _load();
  bool _deleting = false;

  Future<
    ({ServiceOrderModel order, ClientModel? client, VehicleModel? vehicle})?
  >
  _load() async {
    final order = await _service.getServiceOrderById(widget.orderId);
    if (order == null) return null;
    final (client, vehicle) = await (
      order.clientId.isEmpty
          ? Future<ClientModel?>.value()
          : ClientService().getClientById(order.clientId),
      order.vehicleId.isEmpty
          ? Future<VehicleModel?>.value()
          : VehicleService().getVehicleById(order.vehicleId),
    ).wait;
    return (order: order, client: client, vehicle: vehicle);
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir ordem de serviço?'),
        content: const Text(
          'A ordem será removida da listagem e do histórico.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deleting = true);
    try {
      await _service.deleteServiceOrder(widget.orderId);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() => _deleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível excluir a ordem de serviço.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ordem de serviço')),
      body: FutureBuilder(
        future: _details,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done || _deleting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: TextButton(
                onPressed: () => setState(() => _details = _load()),
                child: const Text('Erro ao carregar. Tentar novamente'),
              ),
            );
          }
          final details = snapshot.data;
          if (details == null) {
            return const Center(child: Text('Ordem de serviço indisponível.'));
          }
          final (:order, :client, :vehicle) = details;
          final dates = MaterialLocalizations.of(context);
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              ListTile(
                title: const Text('Status'),
                subtitle: Text(order.status),
              ),
              ListTile(
                title: const Text('Cliente'),
                subtitle: Text(client?.name ?? 'Indisponível'),
              ),
              ListTile(
                title: const Text('Veículo'),
                subtitle: Text(
                  vehicle == null
                      ? 'Indisponível'
                      : '${vehicle.brand} ${vehicle.model} · ${vehicle.plate}',
                ),
              ),
              ListTile(
                title: const Text('Problema relatado'),
                subtitle: Text(order.description),
              ),
              ListTile(
                title: const Text('Diagnóstico'),
                subtitle: Text(
                  order.diagnosis.isEmpty ? 'Não informado' : order.diagnosis,
                ),
              ),
              ListTile(
                title: const Text('Serviços realizados'),
                subtitle: Text(
                  order.servicesPerformed.isEmpty
                      ? 'Não informado'
                      : order.servicesPerformed,
                ),
              ),
              ListTile(
                title: const Text('Mecânico'),
                subtitle: Text(order.mechanic),
              ),
              ListTile(
                title: const Text('Código'),
                subtitle: SelectableText(order.id),
              ),
              ListTile(
                title: const Text('Criada em'),
                subtitle: Text(dates.formatCompactDate(order.createdAt)),
              ),
              if (order.budgetId case final budgetId?)
                ListTile(
                  title: const Text('Orçamento de origem'),
                  subtitle: SelectableText(budgetId),
                ),
              if (order.updatedAt case final updatedAt?)
                ListTile(
                  title: const Text('Atualizada em'),
                  subtitle: Text(dates.formatCompactDate(updatedAt)),
                ),
              Wrap(
                spacing: 12,
                children: [
                  FilledButton.icon(
                    onPressed: () async {
                      final saved = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ServiceOrderFormScreen(
                            order: order,
                            client: client,
                            vehicle: vehicle,
                          ),
                        ),
                      );
                      if (saved == true && mounted) {
                        setState(() => _details = _load());
                      }
                    },
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Editar'),
                  ),
                  if (order.budgetId == null)
                    OutlinedButton.icon(
                      onPressed: _delete,
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Excluir'),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
