import 'package:flutter/material.dart';

import '../../models/budget_model.dart';
import '../../models/client_model.dart';
import '../../models/vehicle_model.dart';
import '../../services/budget_service.dart';
import '../../services/client_service.dart';
import '../../services/vehicle_service.dart';

class BudgetFormScreen extends StatefulWidget {
  const BudgetFormScreen({super.key, required this.service, this.budget});

  final BudgetService service;
  final BudgetModel? budget;

  @override
  State<BudgetFormScreen> createState() => _BudgetFormScreenState();
}

class _BudgetFormScreenState extends State<BudgetFormScreen> {
  late final _clients = ClientService().getClients();
  late final _items = [...?widget.budget?.items];
  late String? _clientId = widget.budget?.clientId;
  late String? _vehicleId = widget.budget?.vehicleId;
  late Stream<List<VehicleModel>>? _vehicles = _vehiclesFor(_clientId);
  bool _saving = false;

  Stream<List<VehicleModel>>? _vehiclesFor(String? id) =>
      id == null ? null : VehicleService().getVehiclesByClient(id);

  BudgetModel _draft() => BudgetModel(
    id: widget.budget?.id ?? '',
    clientId: _clientId ?? '',
    vehicleId: _vehicleId ?? '',
    items: _items,
  );

  Future<void> _editItem([int? index]) async {
    final result = await showDialog<BudgetItem>(
      context: context,
      builder: (_) => _ItemDialog(item: index == null ? null : _items[index]),
    );
    if (result == null || !mounted) return;
    setState(() {
      if (index == null) {
        _items.add(result);
      } else {
        _items[index] = result;
      }
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_clientId == null || _vehicleId == null) {
      _message('Selecione um cliente e um veículo vinculado.');
      return;
    }
    setState(() => _saving = true);
    try {
      final id = await widget.service.saveDraft(_draft());
      if (mounted) Navigator.pop(context, id);
    } on ArgumentError catch (error) {
      if (mounted) _message(error.message.toString());
    } on StateError catch (error) {
      if (mounted) _message(error.message);
    } catch (_) {
      if (mounted) _message('Não foi possível salvar o orçamento.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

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

  Widget _total() {
    try {
      return Text(
        'Total: R\$ ${formatBudgetPrice(_draft().totalCents)}',
        style: Theme.of(context).textTheme.titleLarge,
      );
    } on ArgumentError {
      return const Text('Total acima do limite permitido. Revise os itens.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.budget == null ? 'Novo orçamento' : 'Editar orçamento',
          ),
        ),
        body: AbsorbPointer(
          absorbing: _saving,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  _picker<ClientModel>(
                    label: 'Cliente',
                    stream: _clients,
                    selected: _clientId,
                    id: (client) => client.id,
                    name: (client) => client.name,
                    onChanged: (id) {
                      if (id == _clientId) return;
                      setState(() {
                        _clientId = id;
                        _vehicleId = null;
                        _vehicles = _vehiclesFor(id);
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  if (_vehicles case final vehicles?)
                    KeyedSubtree(
                      key: ValueKey(_clientId),
                      child: _picker<VehicleModel>(
                        label: 'Veículo',
                        stream: vehicles,
                        selected: _vehicleId,
                        id: (vehicle) => vehicle.id,
                        name: (vehicle) =>
                            '${vehicle.brand} ${vehicle.model} · ${vehicle.plate}',
                        onChanged: (id) => setState(() => _vehicleId = id),
                      ),
                    )
                  else
                    const Text('Selecione um cliente para escolher o veículo.'),
                  const SizedBox(height: 24),
                  for (final (index, item) in _items.indexed)
                    Card(
                      child: ListTile(
                        title: Text(item.description),
                        subtitle: Text(
                          '${item.type.label} · ${item.quantity} × R\$ ${formatBudgetPrice(item.unitPriceCents)}',
                        ),
                        onTap: () => _editItem(index),
                        trailing: IconButton(
                          tooltip: 'Remover item',
                          onPressed: () =>
                              setState(() => _items.removeAt(index)),
                          icon: const Icon(Icons.close),
                        ),
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: _items.length < BudgetModel.maxItems
                        ? _editItem
                        : null,
                    icon: const Icon(Icons.add),
                    label: const Text('Adicionar item'),
                  ),
                  const SizedBox(height: 16),
                  _total(),
                  const SizedBox(height: 24),
                  if (_saving) const LinearProgressIndicator(),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: const Text('Salvar rascunho'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ItemDialog extends StatefulWidget {
  const _ItemDialog({this.item});

  final BudgetItem? item;

  @override
  State<_ItemDialog> createState() => _ItemDialogState();
}

class _ItemDialogState extends State<_ItemDialog> {
  final _form = GlobalKey<FormState>();
  late var _type = widget.item?.type ?? BudgetItemType.service;
  late final _description = TextEditingController(
    text: widget.item?.description,
  );
  late final _quantity = TextEditingController(
    text: (widget.item?.quantity ?? 1).toString(),
  );
  late final _price = TextEditingController(
    text: widget.item == null
        ? ''
        : formatBudgetPrice(widget.item!.unitPriceCents),
  );

  @override
  void dispose() {
    _description.dispose();
    _quantity.dispose();
    _price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.item == null ? 'Adicionar item' : 'Editar item'),
      scrollable: true,
      content: Form(
        key: _form,
        child: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<BudgetItemType>(
                initialValue: _type,
                decoration: const InputDecoration(labelText: 'Tipo'),
                items: [
                  for (final type in BudgetItemType.values)
                    DropdownMenuItem(value: type, child: Text(type.label)),
                ],
                onChanged: (type) => _type = type!,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                maxLength: 200,
                decoration: const InputDecoration(labelText: 'Descrição'),
                validator: (value) =>
                    value!.trim().isEmpty ? 'Informe a descrição.' : null,
              ),
              TextFormField(
                controller: _quantity,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Quantidade'),
                validator: (value) {
                  final qty = int.tryParse(value!.trim());
                  return qty == null || qty < 1 || qty > BudgetItem.maxQuantity
                      ? 'Informe uma quantidade inteira de 1 a ${BudgetItem.maxQuantity}.'
                      : null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _price,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Preço unitário (R\$)',
                  hintText: '0,00',
                ),
                validator: (value) => parseBudgetPrice(value!) == null
                    ? 'Informe um preço válido com até duas casas decimais.'
                    : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            if (!_form.currentState!.validate()) return;
            Navigator.pop(
              context,
              BudgetItem(
                type: _type,
                description: _description.text.trim(),
                quantity: int.parse(_quantity.text.trim()),
                unitPriceCents: parseBudgetPrice(_price.text)!,
              ),
            );
          },
          child: const Text('Salvar item'),
        ),
      ],
    );
  }
}
