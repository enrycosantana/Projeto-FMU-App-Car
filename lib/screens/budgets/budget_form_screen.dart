import 'package:flutter/material.dart';

import '../../components/client_vehicle_picker.dart';
import '../../models/budget_model.dart';
import '../../services/budget_service.dart';

class BudgetFormScreen extends StatefulWidget {
  const BudgetFormScreen({super.key, required this.service, this.budget});

  final BudgetService service;
  final BudgetModel? budget;

  @override
  State<BudgetFormScreen> createState() => _BudgetFormScreenState();
}

class _BudgetFormScreenState extends State<BudgetFormScreen> {
  late final _items = [...?widget.budget?.items];
  late String? _clientId = widget.budget?.clientId;
  late String? _vehicleId = widget.budget?.vehicleId;
  bool _saving = false;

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
                  ClientVehiclePicker(
                    clientId: _clientId,
                    vehicleId: _vehicleId,
                    onChanged: (clientId, vehicleId) => setState(() {
                      _clientId = clientId;
                      _vehicleId = vehicleId;
                    }),
                  ),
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
