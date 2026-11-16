import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../models/vehicle_model.dart';
import '../../services/vehicle_service.dart';
import '../../services/vehicle_lookup_service.dart';

class VehicleFormScreen extends StatefulWidget {
  final String clientId;
  final VehicleModel? vehicle;

  const VehicleFormScreen({super.key, required this.clientId, this.vehicle});

  @override
  State<VehicleFormScreen> createState() => _VehicleFormScreenState();
}

class _VehicleFormScreenState extends State<VehicleFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final _brandController = TextEditingController();
  final _modelController = TextEditingController();
  final _yearController = TextEditingController();
  final _plateController = TextEditingController();
  final _colorController = TextEditingController();
  final _chassisController = TextEditingController();

  final VehicleService _vehicleService = VehicleService();
  final VehicleLookupService _vehicleLookupService = VehicleLookupService();

  String? _fuelType;

  bool _isLoading = false;
  bool _isLookingUpPlate = false;
  String? _lookupMessage;

  Timer? _plateDebounce;
  String? _lastConsultedPlate;
  int _lookupRequestId = 0;

  final List<String> _fuelTypes = [
    'Flex',
    'Gasolina',
    'Etanol',
    'Diesel',
    'Elétrico',
    'Híbrido',
    'GNV',
  ];

  @override
  void initState() {
    super.initState();

    final vehicle = widget.vehicle;

    if (vehicle != null) {
      _brandController.text = vehicle.brand;
      _modelController.text = vehicle.model;
      _yearController.text = vehicle.year.toString();
      _plateController.text = vehicle.plate;
      _colorController.text = vehicle.color;
      _chassisController.text = vehicle.chassis ?? '';

      _fuelType = _fuelTypes.contains(vehicle.fuelType)
          ? vehicle.fuelType
          : null;

      _lastConsultedPlate = vehicle.plate
          .replaceAll('-', '')
          .replaceAll(' ', '')
          .trim()
          .toUpperCase();
    }
  }

  @override
  void dispose() {
    _plateDebounce?.cancel();

    _brandController.dispose();
    _modelController.dispose();
    _yearController.dispose();
    _plateController.dispose();
    _colorController.dispose();
    _chassisController.dispose();

    super.dispose();
  }

  void _onPlateChanged(String value) {
    _plateDebounce?.cancel();

    final plate = value
        .replaceAll('-', '')
        .replaceAll(' ', '')
        .trim()
        .toUpperCase();

    // Invalida uma consulta anterior.
    _lookupRequestId++;

    if (plate.length != 7) {
      setState(() {
        _isLookingUpPlate = false;
        _lookupMessage = null;
      });

      return;
    }

    if (_lastConsultedPlate == plate) {
      return;
    }

    setState(() {
      _isLookingUpPlate = false;
      _lookupMessage = 'Preparando consulta...';
    });

    _plateDebounce = Timer(const Duration(milliseconds: 800), () {
      _lookupVehicleByPlate(plate);
    });
  }

  Future<void> _lookupVehicleByPlate(String plate) async {
    final requestId = _lookupRequestId;

    if (_lastConsultedPlate == plate) return;

    setState(() {
      _isLookingUpPlate = true;
      _lookupMessage = 'Consultando dados do veículo...';
    });

    try {
      final data = await _vehicleLookupService.searchByPlate(plate);

      final vehicleInfo = data['vehicle_info'];

      if (vehicleInfo is! Map<String, dynamic>) {
        throw Exception('Dados do veículo não encontrados.');
      }

      if (!mounted || requestId != _lookupRequestId) return;

      // Preenche somente os campos que ainda estão vazios.
      final brand = _readValue(vehicleInfo, ['brand', 'make', 'marca']);

      final model = _readValue(vehicleInfo, ['model', 'modelo']);

      final year = _readValue(vehicleInfo, [
        'model_year',
        'modelYear',
        'anoModelo',
        'year',
        'ano',
      ]);

      final color = _readValue(vehicleInfo, ['color', 'cor']);

      final fuel = _readValue(vehicleInfo, [
        'fuel',
        'fuel_type',
        'combustivel',
        'combustível',
      ]);

      setState(() {
        if (_brandController.text.trim().isEmpty && brand != null) {
          _brandController.text = brand;
        }

        if (_modelController.text.trim().isEmpty && model != null) {
          _modelController.text = model;
        }

        if (_yearController.text.trim().isEmpty && year != null) {
          final yearNumber = RegExp(r'\d{4}').firstMatch(year);

          if (yearNumber != null) {
            _yearController.text = yearNumber.group(0)!;
          }
        }

        if (_colorController.text.trim().isEmpty && color != null) {
          _colorController.text = color;
        }

        if (_fuelType == null && fuel != null) {
          _fuelType = _matchFuelType(fuel);
        }

        _lastConsultedPlate = plate;
        _isLookingUpPlate = false;
        _lookupMessage = 'Dados do veículo consultados.';
      });
    } catch (error) {
      if (!mounted || requestId != _lookupRequestId) return;

      setState(() {
        _isLookingUpPlate = false;
        _lastConsultedPlate = plate;
        _lookupMessage =
            'Não foi possível consultar. Você pode preencher manualmente.';
      });
    }
  }

  String? _readValue(Map<String, dynamic> data, List<String> possibleKeys) {
    for (final key in possibleKeys) {
      final value = data[key];

      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString().trim();
      }
    }

    return null;
  }

  String? _matchFuelType(String value) {
    final normalized = value.toLowerCase();

    if (normalized.contains('flex')) return 'Flex';
    if (normalized.contains('gasolina')) return 'Gasolina';
    if (normalized.contains('etanol') ||
        normalized.contains('álcool') ||
        normalized.contains('alcool')) {
      return 'Etanol';
    }
    if (normalized.contains('diesel')) return 'Diesel';
    if (normalized.contains('elétrico') || normalized.contains('eletrico')) {
      return 'Elétrico';
    }
    if (normalized.contains('híbrido') || normalized.contains('hibrido')) {
      return 'Híbrido';
    }
    if (normalized.contains('gnv')) return 'GNV';

    return null;
  }

  Future<void> _saveVehicle() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    final existingVehicle = widget.vehicle;

    try {
      final vehicle = VehicleModel(
        id: existingVehicle?.id ?? '',
        clientId: widget.clientId,
        brand: _brandController.text.trim(),
        model: _modelController.text.trim(),
        year: int.parse(_yearController.text.trim()),
        plate: _plateController.text.trim().toUpperCase(),
        color: _colorController.text.trim(),
        fuelType: _fuelType!,
        chassis: _chassisController.text.trim().isEmpty
            ? null
            : _chassisController.text.trim(),
        createdAt: existingVehicle?.createdAt ?? DateTime.now(),
        updatedAt: existingVehicle != null ? DateTime.now() : null,
      );

      late String vehicleId;

      if (existingVehicle == null) {
        vehicleId = await _vehicleService.createVehicle(vehicle);
      } else {
        await _vehicleService.updateVehicle(existingVehicle.id, vehicle);

        vehicleId = existingVehicle.id;
      }

      final savedVehicle = VehicleModel(
        id: vehicleId,
        clientId: vehicle.clientId,
        brand: vehicle.brand,
        model: vehicle.model,
        year: vehicle.year,
        plate: vehicle.plate,
        color: vehicle.color,
        fuelType: vehicle.fuelType,
        chassis: vehicle.chassis,
        createdAt: vehicle.createdAt,
        updatedAt: vehicle.updatedAt,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existingVehicle == null
                ? 'Veículo cadastrado com sucesso!'
                : 'Veículo atualizado com sucesso!',
          ),
          backgroundColor: AppColors.success,
        ),
      );

      Navigator.pop(context, savedVehicle);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existingVehicle == null
                ? 'Não foi possível cadastrar o veículo.'
                : 'Não foi possível atualizar o veículo.',
          ),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.vehicle == null ? 'Novo veículo' : 'Editar veículo'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.vehicle == null
                      ? 'Cadastrar veículo'
                      : 'Editar informações do veículo',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  widget.vehicle == null
                      ? 'Preencha as informações do veículo.'
                      : 'Atualize as informações do veículo.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),

                const SizedBox(height: 28),

                _buildLabel('Placa'),

                TextFormField(
                  controller: _plateController,
                  textCapitalization: TextCapitalization.characters,
                  maxLength: 7,
                  onChanged: _onPlateChanged,
                  decoration: const InputDecoration(
                    hintText: 'Ex.: ABC1D23',
                    prefixIcon: Icon(Icons.confirmation_number_outlined),
                    counterText: '',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Informe a placa do veículo.';
                    }

                    final plate = value
                        .trim()
                        .replaceAll('-', '')
                        .toUpperCase();

                    final plateRegex = RegExp(
                      r'^[A-Z]{3}[0-9][A-Z0-9][0-9]{2}$',
                    );

                    if (!plateRegex.hasMatch(plate)) {
                      return 'Informe uma placa válida.';
                    }

                    return null;
                  },
                ),

                if (_lookupMessage != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (_isLookingUpPlate)
                        const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primary,
                          ),
                        )
                      else
                        Icon(
                          _lookupMessage!.startsWith('Dados')
                              ? Icons.check_circle_outline
                              : Icons.info_outline,
                          size: 16,
                          color: _lookupMessage!.startsWith('Dados')
                              ? AppColors.success
                              : AppColors.textSecondary,
                        ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _lookupMessage!,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 20),

                _buildLabel('Marca'),

                TextFormField(
                  controller: _brandController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    hintText: 'Ex.: Volkswagen',
                    prefixIcon: Icon(Icons.directions_car_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Informe a marca do veículo.';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 20),

                _buildLabel('Modelo'),

                TextFormField(
                  controller: _modelController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    hintText: 'Ex.: Jetta',
                    prefixIcon: Icon(Icons.car_repair_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Informe o modelo do veículo.';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 20),

                _buildLabel('Ano'),

                TextFormField(
                  controller: _yearController,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  decoration: const InputDecoration(
                    hintText: 'Ex.: 2022',
                    prefixIcon: Icon(Icons.calendar_today_outlined),
                    counterText: '',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Informe o ano do veículo.';
                    }

                    final year = int.tryParse(value.trim());

                    if (year == null ||
                        year < 1900 ||
                        year > DateTime.now().year + 1) {
                      return 'Informe um ano válido.';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 20),

                _buildLabel('Cor'),

                TextFormField(
                  controller: _colorController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    hintText: 'Ex.: Preto',
                    prefixIcon: Icon(Icons.palette_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Informe a cor do veículo.';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 20),

                _buildLabel('Combustível'),

                DropdownButtonFormField<String>(
                  initialValue: _fuelType,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.local_gas_station_outlined),
                  ),
                  hint: const Text('Selecione o combustível'),
                  dropdownColor: AppColors.surfaceSecondary,
                  items: _fuelTypes.map((fuel) {
                    return DropdownMenuItem<String>(
                      value: fuel,
                      child: Text(fuel),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _fuelType = value;
                    });
                  },
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Selecione o combustível.';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 20),

                _buildLabel('Chassi (opcional)'),

                TextFormField(
                  controller: _chassisController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    hintText: 'Digite o número do chassi',
                    prefixIcon: Icon(Icons.numbers_outlined),
                  ),
                ),

                const SizedBox(height: 32),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _saveVehicle,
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
                        : Text(
                            widget.vehicle == null
                                ? 'Salvar veículo'
                                : 'Salvar alterações',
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
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
