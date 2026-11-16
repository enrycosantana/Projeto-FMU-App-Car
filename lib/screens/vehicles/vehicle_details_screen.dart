import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../models/vehicle_model.dart';
import 'vehicle_form_screen.dart';
import '../../services/vehicle_service.dart';

class VehicleDetailsScreen extends StatefulWidget {
  final VehicleModel vehicle;

  const VehicleDetailsScreen({super.key, required this.vehicle});

  @override
  State<VehicleDetailsScreen> createState() => _VehicleDetailsScreenState();
}

class _VehicleDetailsScreenState extends State<VehicleDetailsScreen> {
  final VehicleService _vehicleService = VehicleService();

  late VehicleModel vehicle;

  @override
  void initState() {
    super.initState();
    vehicle = widget.vehicle;
  }

  Future<void> _refreshVehicle() async {
    final updatedVehicle = await _vehicleService.getVehicleById(vehicle.id);

    if (updatedVehicle != null && mounted) {
      setState(() {
        vehicle = updatedVehicle;
      });
    }
  }

  Future<void> _deleteVehicle() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text(
            'Excluir veículo',
            style: TextStyle(color: AppColors.textPrimary),
          ),
          content: const Text(
            'Tem certeza de que deseja excluir este veículo? '
            'Essa ação não poderá ser desfeita.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text(
                'Cancelar',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text(
                'Excluir',
                style: TextStyle(color: AppColors.error),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await _vehicleService.deleteVehicle(vehicle.id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veículo excluído com sucesso!'),
          backgroundColor: AppColors.success,
        ),
      );

      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível excluir o veículo.'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        title: const Text('Detalhes do veículo'),
        actions: [
          IconButton(
            tooltip: 'Editar veículo',
            icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => VehicleFormScreen(
                    clientId: vehicle.clientId,
                    vehicle: vehicle,
                  ),
                ),
              );

              if (mounted) {
                await _refreshVehicle();
              }
            },
          ),
          IconButton(
            tooltip: 'Excluir veículo',
            icon: const Icon(Icons.delete_outline, color: AppColors.error),
            onPressed: _deleteVehicle,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildVehicleHeader(),
            const SizedBox(height: 28),
            _buildSectionTitle('Informações gerais'),
            const SizedBox(height: 14),
            _buildInformationCard([
              _buildInfoRow('Marca', vehicle.brand),
              _buildInfoRow('Modelo', vehicle.model),
              _buildInfoRow('Placa', vehicle.plate),
              _buildInfoRow('Ano', vehicle.year.toString()),
              _buildInfoRow('Cor', vehicle.color),
              _buildInfoRow('Combustível', vehicle.fuelType),
            ]),
            const SizedBox(height: 24),
            _buildSectionTitle('Dados técnicos'),
            const SizedBox(height: 14),
            _buildInformationCard([
              _buildInfoRow(
                'Chassi',
                vehicle.chassis?.isNotEmpty == true
                    ? vehicle.chassis!
                    : 'Não informado',
              ),
            ]),
            const SizedBox(height: 24),
            _buildSectionTitle('Histórico de serviços'),
            const SizedBox(height: 14),
            _buildComingSoonCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildVehicleHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.directions_car_filled_outlined,
              color: AppColors.primary,
              size: 42,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '${vehicle.brand} ${vehicle.model}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            vehicle.plate,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildInformationCard(List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComingSoonCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        children: [
          Icon(Icons.history, color: AppColors.textSecondary, size: 30),
          SizedBox(height: 10),
          Text(
            'Histórico em desenvolvimento',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 5),
          Text(
            'Os serviços realizados neste veículo aparecerão aqui.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
