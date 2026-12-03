import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../models/client_model.dart';
import '../../models/vehicle_model.dart';
import '../../models/service_order_model.dart';
import '../../services/client_service.dart';
import '../../services/vehicle_service.dart';
import '../../services/service_order_service.dart';
import '../clients/clients_form_screen.dart';
import '../vehicles/vehicle_form_screen.dart';

class ServiceOrderFormScreen extends StatefulWidget {
  const ServiceOrderFormScreen({
    super.key,
    this.order,
    this.client,
    this.vehicle,
    this.clients,
  });

  final ServiceOrderModel? order;
  final ClientModel? client;
  final VehicleModel? vehicle;
  final Stream<List<ClientModel>>? clients;

  @override
  State<ServiceOrderFormScreen> createState() => _ServiceOrderFormScreenState();
}

class _ServiceOrderFormScreenState extends State<ServiceOrderFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final ClientService _clientService = ClientService();
  late final VehicleService _vehicleService = VehicleService();
  late final ServiceOrderService _orderService = ServiceOrderService();

  final _clientController = TextEditingController();
  final _vehicleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _mechanicController = TextEditingController();
  final _diagnosisController = TextEditingController();
  final _servicesController = TextEditingController();

  late final _clients = widget.clients ?? _clientService.getClients();
  Stream<List<VehicleModel>>? _vehicles;
  String? _status;

  @override
  void initState() {
    super.initState();
    final order = widget.order;
    _status = order == null ? ServiceOrderModel.statuses.first : order.status;
    _descriptionController.text = order?.description ?? '';
    _mechanicController.text = order?.mechanic ?? '';
    _diagnosisController.text = order?.diagnosis ?? '';
    _servicesController.text = order?.servicesPerformed ?? '';
    final client = widget.client;
    if (client == null) return;
    _selectedClient = client;
    _clientController.text = client.name;
    _vehicles = _vehicleService.getVehiclesByClient(client.id);
    final vehicle = widget.vehicle;
    if (vehicle != null && vehicle.clientId == client.id) {
      _selectedVehicle = vehicle;
      _vehicleController.text = _vehicleLabel(vehicle);
    }
  }

  String _vehicleLabel(VehicleModel vehicle) =>
      '${vehicle.brand} ${vehicle.model} - ${vehicle.plate}';

  final _clientFocusNode = FocusNode();
  final _vehicleFocusNode = FocusNode();

  ClientModel? _selectedClient;
  VehicleModel? _selectedVehicle;

  bool _showClientSuggestions = false;
  bool _showVehicleSuggestions = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _clientController.dispose();
    _vehicleController.dispose();
    _descriptionController.dispose();
    _mechanicController.dispose();
    _diagnosisController.dispose();
    _servicesController.dispose();
    _clientFocusNode.dispose();
    _vehicleFocusNode.dispose();
    super.dispose();
  }

  String _normalize(String value) {
    return value.toLowerCase().trim().replaceAll(RegExp(r'[\s-]+'), '');
  }

  String _digits(String value) {
    return value.replaceAll(RegExp(r'[^0-9]'), '');
  }

  List<ClientModel> _filterClients(List<ClientModel> clients, String query) {
    if (query.trim().isEmpty) return clients;

    final normalizedQuery = _normalize(query);
    final numericQuery = _digits(query);

    return clients.where((client) {
      final nameMatches = _normalize(client.name).contains(normalizedQuery);

      final phoneMatches =
          numericQuery.isNotEmpty &&
          _digits(client.phone).contains(numericQuery);

      return nameMatches || phoneMatches;
    }).toList();
  }

  List<VehicleModel> _filterVehicles(
    List<VehicleModel> vehicles,
    String query,
  ) {
    if (query.trim().isEmpty) return vehicles;

    final normalizedQuery = _normalize(query);

    return vehicles.where((vehicle) {
      return _normalize(vehicle.brand).contains(normalizedQuery) ||
          _normalize(vehicle.model).contains(normalizedQuery) ||
          _normalize(vehicle.plate).contains(normalizedQuery);
    }).toList();
  }

  void _onClientChanged(String value) {
    setState(() {
      _selectedClient = null;
      _vehicles = null;
      _selectedVehicle = null;

      _vehicleController.clear();

      _showClientSuggestions = true;
      _showVehicleSuggestions = false;
    });
  }

  void _onVehicleChanged(String value) {
    setState(() {
      _selectedVehicle = null;
      _showVehicleSuggestions = true;
    });
  }

  void _selectClient(ClientModel client) {
    setState(() {
      _selectedClient = client;
      _vehicles = _vehicleService.getVehiclesByClient(client.id);
      _clientController.text = client.name;

      _selectedVehicle = null;
      _vehicleController.clear();

      _showClientSuggestions = false;
      _showVehicleSuggestions = false;
    });

    _clientFocusNode.unfocus();
  }

  void _selectVehicle(VehicleModel vehicle) {
    setState(() {
      _selectedVehicle = vehicle;
      _vehicleController.text = _vehicleLabel(vehicle);

      _showVehicleSuggestions = false;
    });

    _vehicleFocusNode.unfocus();
  }

  Future<void> _createNewClient() async {
    final clientId = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (context) => const ClientFormScreen()),
    );

    if (!mounted || clientId == null) return;

    try {
      final client = await _clientService.getClientById(clientId);
      if (!mounted) return;
      if (client == null) {
        _showError('Cliente cadastrado indisponível. Busque pelo nome.');
        return;
      }
      _selectClient(client);
    } catch (_) {
      if (mounted) {
        _showError('Não foi possível carregar o cliente cadastrado.');
      }
    }
  }

  Future<void> _createNewVehicle() async {
    final client = _selectedClient;

    if (client == null) {
      _showError('Selecione ou cadastre um cliente primeiro.');
      _clientFocusNode.requestFocus();
      setState(() => _showClientSuggestions = true);
      return;
    }

    final vehicle = await Navigator.push<VehicleModel>(
      context,
      MaterialPageRoute(
        builder: (context) => VehicleFormScreen(clientId: client.id),
      ),
    );

    if (!mounted || vehicle == null) return;

    _selectVehicle(vehicle);
  }

  Widget _buildClientSearch() {
    return StreamBuilder<List<ClientModel>>(
      stream: _clients,
      builder: (context, snapshot) {
        final clients = snapshot.data ?? [];

        final filteredClients = _filterClients(clients, _clientController.text);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _clientController,
              focusNode: _clientFocusNode,
              onTap: () {
                setState(() {
                  _showClientSuggestions = true;
                });
              },
              onChanged: _onClientChanged,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Buscar por nome ou telefone...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _clientController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _clientController.clear();
                          _onClientChanged('');
                        },
                      )
                    : null,
              ),
            ),
            if (_showClientSuggestions) ...[
              const SizedBox(height: 6),
              _buildSuggestionContainer(
                children: [
                  if (snapshot.hasError)
                    const Padding(
                      padding: EdgeInsets.all(14),
                      child: Text('Erro ao carregar clientes.'),
                    )
                  else if (!snapshot.hasData)
                    const Padding(
                      padding: EdgeInsets.all(14),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      ),
                    )
                  else if (filteredClients.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(14),
                      child: Text(
                        'Nenhum cliente encontrado.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  else
                    ...filteredClients.map((client) {
                      return _buildSuggestionItem(
                        icon: Icons.person_outline,
                        title: client.name,
                        subtitle: client.phone,
                        onTap: () => _selectClient(client),
                      );
                    }),
                ],
              ),
            ],
            if (snapshot.hasError && !_showClientSuggestions)
              const Text('Erro ao carregar clientes.'),
          ],
        );
      },
    );
  }

  Widget _buildVehicleSearch() {
    final client = _selectedClient;

    if (client == null) {
      return TextField(
        enabled: false,
        decoration: const InputDecoration(
          hintText: 'Selecione um cliente primeiro',
          prefixIcon: Icon(Icons.directions_car_outlined),
        ),
      );
    }

    return StreamBuilder<List<VehicleModel>>(
      key: ValueKey(client.id),
      stream: _vehicles,
      builder: (context, snapshot) {
        final vehicles = snapshot.data ?? [];

        final filteredVehicles = _filterVehicles(
          vehicles,
          _vehicleController.text,
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _vehicleController,
              focusNode: _vehicleFocusNode,
              onTap: () {
                setState(() {
                  _showVehicleSuggestions = true;
                });
              },
              onChanged: _onVehicleChanged,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Buscar por placa ou modelo...',
                prefixIcon: const Icon(Icons.directions_car_outlined),
                suffixIcon: _vehicleController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _vehicleController.clear();
                          _onVehicleChanged('');
                        },
                      )
                    : null,
              ),
            ),
            if (_showVehicleSuggestions) ...[
              const SizedBox(height: 6),
              _buildSuggestionContainer(
                children: [
                  if (snapshot.hasError)
                    const Padding(
                      padding: EdgeInsets.all(14),
                      child: Text('Erro ao carregar veículos.'),
                    )
                  else if (!snapshot.hasData)
                    const Padding(
                      padding: EdgeInsets.all(14),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      ),
                    )
                  else if (filteredVehicles.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(14),
                      child: Text(
                        'Nenhum veículo encontrado.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  else
                    ...filteredVehicles.map((vehicle) {
                      return _buildSuggestionItem(
                        icon: Icons.directions_car_outlined,
                        title: '${vehicle.brand} ${vehicle.model}',
                        subtitle: '${vehicle.plate} • ${vehicle.year}',
                        onTap: () => _selectVehicle(vehicle),
                      );
                    }),
                ],
              ),
            ],
            if (snapshot.hasError && !_showVehicleSuggestions)
              const Text('Erro ao carregar veículos.'),
          ],
        );
      },
    );
  }

  Widget _buildSuggestionContainer({required List<Widget> children}) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxHeight: 260),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: children,
        ),
      ),
    );
  }

  Widget _buildSuggestionItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Icon(icon, color: AppColors.textSecondary, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios,
              color: AppColors.textSecondary,
              size: 14,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCreateOption({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Column(
      children: [
        const Divider(height: 1, color: AppColors.border),
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Icon(icon, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Icon(Icons.add, color: AppColors.primary),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: AppColors.textSecondary),
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary),
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.error),
    );
  }

  Future<void> _saveServiceOrder() async {
    if (_isLoading) return;
    final client = _selectedClient;
    final vehicle = _selectedVehicle;
    if (client == null || vehicle == null || vehicle.clientId != client.id) {
      _showError('Selecione um cliente e um veículo vinculado.');
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    final existing = widget.order;
    final order = ServiceOrderModel(
      id: existing?.id ?? '',
      clientId: client.id,
      vehicleId: vehicle.id,
      description: _descriptionController.text.trim(),
      mechanic: _mechanicController.text.trim(),
      diagnosis: _diagnosisController.text.trim(),
      servicesPerformed: _servicesController.text.trim(),
      status: _status!,
      createdAt: existing?.createdAt ?? DateTime.now(),
    );

    setState(() => _isLoading = true);
    try {
      if (existing == null) {
        await _orderService.createServiceOrder(order);
      } else {
        await _orderService.updateServiceOrder(existing.id, order);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Ordem de serviço salva.')));
      Navigator.pop(context, true);
    } on ArgumentError catch (error) {
      if (mounted) _showError(error.message.toString());
    } catch (_) {
      if (mounted) _showError('Não foi possível salvar a ordem de serviço.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isLoading,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          title: Text(
            widget.order == null
                ? 'Nova ordem de serviço'
                : 'Editar ordem de serviço',
          ),
        ),
        body: AbsorbPointer(
          absorbing: _isLoading,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.order?.budgetId != null) ...[
                        _buildSectionTitle('Vínculo com orçamento'),
                        Text(widget.client?.name ?? 'Cliente indisponível'),
                        Text(
                          widget.vehicle == null
                              ? 'Veículo indisponível'
                              : _vehicleLabel(widget.vehicle!),
                        ),
                        const SizedBox(height: 28),
                      ] else ...[
                        _buildSectionTitle('Cliente'),
                        _buildClientSearch(),
                        _buildCreateOption(
                          label: 'Cadastrar novo cliente',
                          icon: Icons.person_add_alt_1,
                          onTap: _createNewClient,
                        ),
                        const SizedBox(height: 28),

                        _buildSectionTitle('Veículo'),
                        _buildVehicleSearch(),
                        _buildCreateOption(
                          label: 'Cadastrar novo veículo',
                          icon: Icons.add_circle_outline,
                          onTap: _createNewVehicle,
                        ),
                        const SizedBox(height: 28),
                      ],
                      _buildSectionTitle('Problema relatado'),
                      TextFormField(
                        controller: _descriptionController,
                        maxLines: 4,
                        style: const TextStyle(color: AppColors.textPrimary),
                        decoration: _inputDecoration(
                          'Descreva o problema relatado pelo cliente',
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Informe o problema relatado.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 24),

                      _buildSectionTitle('Mecânico responsável'),
                      TextFormField(
                        controller: _mechanicController,
                        style: const TextStyle(color: AppColors.textPrimary),
                        decoration: _inputDecoration(
                          'Nome do mecânico responsável',
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Informe o mecânico responsável.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 28),

                      TextFormField(
                        controller: _diagnosisController,
                        maxLines: 3,
                        decoration: _inputDecoration('Diagnóstico'),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _servicesController,
                        maxLines: 3,
                        decoration: _inputDecoration('Serviços realizados'),
                      ),
                      const SizedBox(height: 16),
                      if (widget.order == null)
                        const Text('Status inicial: Aberta')
                      else
                        DropdownButtonFormField<String>(
                          initialValue:
                              ServiceOrderModel.statuses.contains(_status)
                              ? _status
                              : null,
                          decoration: _inputDecoration('Status'),
                          items: [
                            for (final status in ServiceOrderModel.statuses)
                              DropdownMenuItem(
                                value: status,
                                child: Text(status),
                              ),
                          ],
                          onChanged: (status) => _status = status,
                          validator: (status) =>
                              status == null ? 'Selecione um status.' : null,
                        ),
                      const SizedBox(height: 32),

                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _saveServiceOrder,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.background,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.background,
                                  ),
                                )
                              : const Text(
                                  'Salvar ordem de serviço',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
