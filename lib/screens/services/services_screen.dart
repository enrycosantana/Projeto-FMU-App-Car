import 'package:flutter/material.dart';

import '../../components/app_search_field.dart';
import '../../models/service_order_model.dart';
import '../../services/service_order_service.dart';
import 'service_order_details_screen.dart';
import 'service_order_form_screen.dart';

class ServicesScreen extends StatefulWidget {
  const ServicesScreen({super.key, this.orders});

  final Stream<List<ServiceOrderModel>>? orders;

  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen> {
  late final _orders =
      widget.orders ?? ServiceOrderService().getServiceOrders();
  String _query = '';
  String? _status;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ServiceOrderFormScreen(),
                  ),
                ),
                icon: const Icon(Icons.add),
                label: const Text('Nova ordem de serviço'),
              ),
              const SizedBox(height: 12),
              AppSearchField(
                hintText: 'Buscar por descrição, mecânico ou código',
                onChanged: (value) =>
                    setState(() => _query = value.trim().toLowerCase()),
              ),
              const SizedBox(height: 12),
              DropdownButton<String>(
                isExpanded: true,
                value: _status ?? '',
                onChanged: (value) =>
                    setState(() => _status = value == '' ? null : value),
                items: [
                  const DropdownMenuItem(
                    value: '',
                    child: Text('Todos os status'),
                  ),
                  for (final status in ServiceOrderModel.statuses)
                    DropdownMenuItem(value: status, child: Text(status)),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: ServiceOrderList(
            orders: _orders,
            query: _query,
            status: _status,
          ),
        ),
      ],
    );
  }
}

class ServiceOrderList extends StatelessWidget {
  const ServiceOrderList({
    super.key,
    required this.orders,
    this.query = '',
    this.status,
    this.embedded = false,
  });

  final Stream<List<ServiceOrderModel>> orders;
  final String query;
  final String? status;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ServiceOrderModel>>(
      stream: orders,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text('Não foi possível carregar as ordens de serviço.'),
          );
        }
        final allOrders = snapshot.data;
        if (allOrders == null) {
          return const Center(child: CircularProgressIndicator());
        }
        final filtered = allOrders.where((order) {
          return (status == null || order.status == status) &&
              [
                order.description,
                order.mechanic,
                order.id,
              ].any((field) => field.toLowerCase().contains(query));
        }).toList();
        if (filtered.isEmpty) {
          return Center(
            child: Text(
              allOrders.isEmpty
                  ? 'Nenhuma ordem de serviço cadastrada.'
                  : 'Nenhuma ordem corresponde aos filtros.',
            ),
          );
        }
        return ListView.builder(
          shrinkWrap: embedded,
          physics: embedded ? const NeverScrollableScrollPhysics() : null,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          itemCount: filtered.length,
          itemBuilder: (context, index) {
            final order = filtered[index];
            final date = MaterialLocalizations.of(context)
                .formatCompactDate(order.createdAt);
            return Card(
              child: ListTile(
                title: Text(
                  order.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text('${order.status} · ${order.mechanic} · $date'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        ServiceOrderDetailsScreen(orderId: order.id),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class ServiceOrderHistory extends StatefulWidget {
  const ServiceOrderHistory.byClient(String id, {super.key})
    : clientId = id,
      vehicleId = null;

  const ServiceOrderHistory.byVehicle(String id, {super.key})
    : vehicleId = id,
      clientId = null;

  final String? clientId;
  final String? vehicleId;

  @override
  State<ServiceOrderHistory> createState() => _ServiceOrderHistoryState();
}

class _ServiceOrderHistoryState extends State<ServiceOrderHistory> {
  late final _service = ServiceOrderService();
  late final _orders = widget.clientId != null
      ? _service.getServiceOrdersByClient(widget.clientId!)
      : _service.getServiceOrdersByVehicle(widget.vehicleId!);

  @override
  Widget build(BuildContext context) =>
      ServiceOrderList(orders: _orders, embedded: true);
}
