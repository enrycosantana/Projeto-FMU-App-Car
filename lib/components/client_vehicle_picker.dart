import 'package:flutter/material.dart';

import '../models/client_model.dart';
import '../models/vehicle_model.dart';
import '../services/client_service.dart';
import '../services/vehicle_service.dart';

class ClientVehiclePicker extends StatefulWidget {
  const ClientVehiclePicker({
    super.key,
    required this.clientId,
    required this.vehicleId,
    required this.onChanged,
  });

  final String? clientId;
  final String? vehicleId;
  final void Function(String? clientId, String? vehicleId) onChanged;

  @override
  State<ClientVehiclePicker> createState() => _ClientVehiclePickerState();
}

class _ClientVehiclePickerState extends State<ClientVehiclePicker> {
  late final _clients = ClientService().getClients();
  late var _vehicles = _vehiclesFor(widget.clientId);

  @override
  void didUpdateWidget(ClientVehiclePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.clientId != widget.clientId) {
      _vehicles = _vehiclesFor(widget.clientId);
    }
  }

  Stream<List<VehicleModel>>? _vehiclesFor(String? id) =>
      id == null ? null : VehicleService().getVehiclesByClient(id);

  Widget _picker<T>({
    required String label,
    required Stream<List<T>> stream,
    required String? selected,
    required String Function(T) id,
    required String Function(T) name,
    required ValueChanged<String?> onChanged,
  }) {
    return StreamBuilder<List<T>>(
      stream: stream,
      builder: (context, snapshot) {
        final options = snapshot.data ?? <T>[];
        final available = options.any((item) => id(item) == selected);
        final String? helper = snapshot.hasError
            ? 'Erro ao carregar. Tente reabrir o formulário.'
            : snapshot.connectionState == ConnectionState.waiting
            ? 'Carregando…'
            : options.isEmpty
            ? 'Nenhum registro disponível.'
            : selected != null && !available
            ? 'Vínculo indisponível. Selecione outro registro.'
            : null;
        return InputDecorator(
          decoration: InputDecoration(labelText: label, helperText: helper),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isDense: true,
              isExpanded: true,
              hint: const Text('Selecione'),
              value: available ? selected : null,
              onChanged: options.isEmpty ? null : onChanged,
              items: [
                for (final item in options)
                  DropdownMenuItem(
                    value: id(item),
                    child: Text(name(item), overflow: TextOverflow.ellipsis),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _picker<ClientModel>(
        label: 'Cliente',
        stream: _clients,
        selected: widget.clientId,
        id: (client) => client.id,
        name: (client) => client.name,
        onChanged: (id) {
          if (id != widget.clientId) widget.onChanged(id, null);
        },
      ),
      const SizedBox(height: 16),
      if (_vehicles case final vehicles?)
        KeyedSubtree(
          key: ValueKey(widget.clientId),
          child: _picker<VehicleModel>(
            label: 'Veículo',
            stream: vehicles,
            selected: widget.vehicleId,
            id: (vehicle) => vehicle.id,
            name: (vehicle) =>
                '${vehicle.brand} ${vehicle.model} · ${vehicle.plate}',
            onChanged: (id) => widget.onChanged(widget.clientId, id),
          ),
        )
      else
        const Text('Selecione um cliente para escolher o veículo.'),
    ],
  );
}
