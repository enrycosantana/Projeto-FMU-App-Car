import 'package:flutter/material.dart';

import '../../components/app_search_field.dart';
import '../../models/budget_model.dart';
import '../../services/budget_service.dart';
import 'budget_details_screen.dart';
import 'budget_form_screen.dart';

class BudgetsScreen extends StatefulWidget {
  const BudgetsScreen({super.key, this.budgets});

  final Stream<List<BudgetModel>>? budgets;

  @override
  State<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends State<BudgetsScreen> {
  late final _service = BudgetService();
  late var _budgets = widget.budgets ?? _service.getBudgets();
  String _query = '';
  String _status = '';

  Future<void> _create() async {
    final id = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => BudgetFormScreen(service: _service)),
    );
    if (mounted && id != null) _open(id);
  }

  void _open(String id) {
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => BudgetDetailsScreen(id: id, service: _service),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Orçamentos')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton.icon(
                      icon: const Icon(Icons.add),
                      onPressed: _create,
                      label: const Text('Novo orçamento'),
                    ),
                    const SizedBox(height: 12),
                    AppSearchField(
                      hintText: 'Buscar por item ou código',
                      onChanged: (value) =>
                          setState(() => _query = value.trim().toLowerCase()),
                    ),
                    DropdownButton<String>(
                      isExpanded: true,
                      value: _status,
                      items: [
                        const DropdownMenuItem(
                          value: '',
                          child: Text('Todos os status'),
                        ),
                        for (final status in BudgetStatus.values)
                          DropdownMenuItem(
                            value: status.name,
                            child: Text(status.label),
                          ),
                      ],
                      onChanged: (value) {
                        if (value == null || value == _status) return;
                        setState(() {
                          _status = value;
                          _budgets =
                              widget.budgets ??
                              _service.getBudgets(
                                status: value.isEmpty
                                    ? null
                                    : BudgetStatus.values.byName(value),
                              );
                        });
                      },
                    ),
                  ],
                ),
              ),
              Expanded(
                child: StreamBuilder<List<BudgetModel>>(
                  stream: _budgets,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return const Center(
                        child: Text('Não foi possível carregar os orçamentos.'),
                      );
                    }
                    final budgets = snapshot.data;
                    if (budgets == null ||
                        snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final filtered = budgets
                        .where(
                          (budget) =>
                              (_status.isEmpty ||
                                  budget.status.name == _status) &&
                              [
                                budget.id,
                                ...budget.items.map((item) => item.description),
                              ].any(
                                (value) => value.toLowerCase().contains(_query),
                              ),
                        )
                        .toList();
                    if (filtered.isEmpty) {
                      return Center(
                        child: Text(
                          budgets.isEmpty && _status.isEmpty && _query.isEmpty
                              ? 'Nenhum orçamento cadastrado.'
                              : 'Nenhum orçamento encontrado.',
                        ),
                      );
                    }
                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final budget = filtered[index];
                        return Card(
                          child: ListTile(
                            title: Text(
                              budget.items.first.description,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              '${budget.status.label} · R\$ ${formatBudgetPrice(budget.totalCents)}',
                            ),
                            trailing: Icon(
                              budget.serviceOrderId == null
                                  ? Icons.chevron_right
                                  : Icons.link,
                            ),
                            onTap: () => _open(budget.id),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
