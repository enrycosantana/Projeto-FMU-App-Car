import 'package:flutter/material.dart';

import '../services/client_service.dart';
import '../services/vehicle_service.dart';

class ClientVehicleSummary extends StatefulWidget {
  const ClientVehicleSummary({
    super.key,
    required this.clientId,
    required this.vehicleId,
  });

  final String clientId;
  final String vehicleId;

  @override
  State<ClientVehicleSummary> createState() => _ClientVehicleSummaryState();
}

class _ClientVehicleSummaryState extends State<ClientVehicleSummary> {
  late final _client = ClientService()
      .getClientById(widget.clientId)
      .then((client) => client?.name);
  late final _vehicle = VehicleService()
      .getVehicleById(widget.vehicleId)
      .then(
        (vehicle) => vehicle == null
            ? null
            : '${vehicle.brand} ${vehicle.model} · ${vehicle.plate}',
      );

  Widget _label(String label, Future<String?> value) => FutureBuilder<String?>(
    future: value,
    builder: (context, snapshot) => ListTile(
      title: Text(label),
      subtitle: Text(
        snapshot.connectionState != ConnectionState.done
            ? 'Carregando…'
            : snapshot.hasError
            ? 'Erro ao carregar.'
            : snapshot.data ?? 'Indisponível.',
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    children: [_label('Cliente', _client), _label('Veículo', _vehicle)],
  );
}
