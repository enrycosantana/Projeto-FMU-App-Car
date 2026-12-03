import 'package:flutter/material.dart';

import '../../models/budget_model.dart';
import '../../services/budget_service.dart';
import '../../services/client_service.dart';
import '../../services/vehicle_service.dart';
import '../services/service_order_details_screen.dart';
import 'budget_form_screen.dart';

class BudgetDetailsScreen extends StatefulWidget {
  const BudgetDetailsScreen({
    super.key,
    required this.id,
    required this.service,
  });

  final String id;
  final BudgetService service;

  @override
  State<BudgetDetailsScreen> createState() => _BudgetDetailsScreenState();
}

class _BudgetDetailsScreenState extends State<BudgetDetailsScreen> {
  late final _budget = widget.service.watchBudget(widget.id);
  bool _busy = false;

  Future<void> _changeStatus(BudgetStatus status) async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${_actionLabel(status)}?'),
        content: const Text(
          'Os itens ficam bloqueados depois do envio para aprovação.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(() => widget.service.changeStatus(widget.id, status));
  }

  Future<void> _convert() async {
    if (_busy) return;
    final mechanic = await showDialog<String>(
      context: context,
      builder: (_) => const _MechanicDialog(),
    );
    if (mechanic == null || !mounted) return;
    await _run(() async {
      final id = await widget.service.convertToServiceOrder(
        widget.id,
        mechanic: mechanic,
      );
      if (mounted) _openOrder(id);
    });
  }

  Future<void> _run(Future<void> Function() operation) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await operation();
    } on StateError catch (error) {
      if (mounted) _message(error.message);
    } on ArgumentError catch (error) {
      if (mounted) _message(error.message.toString());
    } catch (_) {
      if (mounted) _message('Não foi possível atualizar o orçamento.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _openOrder(String id) {
    Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => ServiceOrderDetailsScreen(orderId: id)),
    );
  }

  String _actionLabel(BudgetStatus status) => switch (status) {
    BudgetStatus.draft => 'Salvar rascunho',
    BudgetStatus.pending => 'Enviar para aprovação',
    BudgetStatus.approved => 'Aprovar orçamento',
    BudgetStatus.rejected => 'Recusar orçamento',
  };

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(title: const Text('Detalhes do orçamento')),
        body: StreamBuilder<BudgetModel?>(
          stream: _budget,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(
                child: Text('Não foi possível carregar o orçamento.'),
              );
            }
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final budget = snapshot.data;
            if (budget == null) {
              return const Center(child: Text('Orçamento indisponível.'));
            }
            final orderId = budget.serviceOrderId;
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    ListTile(
                      title: const Text('Status'),
                      subtitle: Text(budget.status.label),
                    ),
                    _BudgetLinks(
                      key: ValueKey((budget.clientId, budget.vehicleId)),
                      clientId: budget.clientId,
                      vehicleId: budget.vehicleId,
                    ),
                    ListTile(
                      title: const Text('Código'),
                      subtitle: SelectableText(budget.id),
                    ),
                    if (budget.createdAt case final created?)
                      ListTile(
                        title: const Text('Criado em'),
                        subtitle: Text(
                          MaterialLocalizations.of(context)
                              .formatCompactDate(created),
                        ),
                      ),
                    const Divider(),
                    for (final item in budget.items)
                      ListTile(
                        title: Text(item.description),
                        subtitle: Text(
                          '${item.type.label} · ${item.quantity} × R\$ ${formatBudgetPrice(item.unitPriceCents)}',
                        ),
                        trailing: Text(
                          'R\$ ${formatBudgetPrice(item.totalCents)}',
                        ),
                      ),
                    const SizedBox(height: 16),
                    Text(
                      'Total: R\$ ${formatBudgetPrice(budget.totalCents)}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 24),
                    if (_busy) const LinearProgressIndicator(),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        if (budget.canEdit)
                          OutlinedButton(
                            onPressed: _busy
                                ? null
                                : () => Navigator.push<String>(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => BudgetFormScreen(
                                        service: widget.service,
                                        budget: budget,
                                      ),
                                    ),
                                  ),
                            child: const Text('Editar rascunho'),
                          ),
                        if (orderId == null)
                          for (final target in budget.status.next)
                            FilledButton(
                              onPressed: _busy
                                  ? null
                                  : () => _changeStatus(target),
                              child: Text(_actionLabel(target)),
                            ),
                        if (budget.canConvert)
                          FilledButton(
                            onPressed: _busy ? null : _convert,
                            child: const Text('Converter em OS'),
                          ),
                        if (orderId != null)
                          FilledButton(
                            onPressed: _busy ? null : () => _openOrder(orderId),
                            child: const Text('Abrir ordem de serviço'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _BudgetLinks extends StatefulWidget {
  const _BudgetLinks({
    super.key,
    required this.clientId,
    required this.vehicleId,
  });

  final String clientId;
  final String vehicleId;

  @override
  State<_BudgetLinks> createState() => _BudgetLinksState();
}

class _BudgetLinksState extends State<_BudgetLinks> {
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

class _MechanicDialog extends StatefulWidget {
  const _MechanicDialog();

  @override
  State<_MechanicDialog> createState() => _MechanicDialogState();
}

class _MechanicDialogState extends State<_MechanicDialog> {
  final _form = GlobalKey<FormState>();
  var _mechanic = '';

  void _submit() {
    if (_form.currentState!.validate()) {
      Navigator.pop(context, _mechanic.trim());
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Converter em ordem de serviço'),
    scrollable: true,
    content: Form(
      key: _form,
      child: TextFormField(
        autofocus: true,
        decoration: const InputDecoration(labelText: 'Mecânico responsável'),
        onChanged: (value) => _mechanic = value,
        validator: (value) =>
            value!.trim().isEmpty ? 'Informe o mecânico.' : null,
        onFieldSubmitted: (_) => _submit(),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Converter')),
    ],
  );
}
