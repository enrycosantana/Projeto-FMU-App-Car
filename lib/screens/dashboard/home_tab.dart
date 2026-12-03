import 'dart:async';

import 'package:flutter/material.dart';

import '../../components/app_header.dart';
import '../../components/dashboard_stat_card.dart';
import '../../core/constants/app_colors.dart';
import '../../models/appointment_model.dart';
import '../../models/service_order_model.dart';
import '../../services/appointment_service.dart';
import '../../services/auth_service.dart';
import '../../services/dashboard_service.dart';
import '../appointments/appointment_date.dart';
import '../appointments/appointment_details_screen.dart';
import '../appointments/appointment_form_screen.dart';
import '../budgets/budgets_screen.dart';
import '../clients/clients_form_screen.dart';
import '../services/service_order_details_screen.dart';
import '../services/service_order_form_screen.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({
    super.key,
    required this.onClients,
    required this.onServices,
    required this.onAppointments,
    this.load,
  });

  final VoidCallback onClients;
  final VoidCallback onServices;
  final VoidCallback onAppointments;
  final DashboardData Function()? load;

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  late final _load = widget.load ?? DashboardService().load;
  late DashboardData _data;
  Future<void>? _pending;
  Timer? _midnight;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
    _lifecycle = AppLifecycleListener(onResume: () => _refresh());
    _scheduleMidnight();
  }

  @override
  void dispose() {
    _midnight?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  void _scheduleMidnight() {
    _midnight?.cancel();
    final now = DateTime.now();
    _midnight = Timer(appointmentDayBounds(now).end.difference(now), () {
      _refresh(force: true);
    });
  }

  void _loadDashboard() {
    _data = _load();
    final current = _data;
    _pending = Future.wait(current.requests)
        .then<void>((_) {}, onError: (Object _, StackTrace _) {})
        .whenComplete(() {
          if (!mounted || !identical(_data, current)) return;
          setState(() => _pending = null);
        });
  }

  Future<void> _refresh({bool force = false}) {
    final pending = _pending;
    if (!force && pending != null) return pending;
    setState(_loadDashboard);
    _scheduleMidnight();
    return _pending!;
  }

  Future<void> _open(WidgetBuilder builder) async {
    await Navigator.push<Object?>(context, MaterialPageRoute(builder: builder));
    if (mounted) await _refresh(force: true);
  }

  Future<void> _logout() async {
    try {
      await AuthService().signOut();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível sair da conta.')),
      );
    }
  }

  Widget _stat(
    String title,
    String description,
    IconData icon,
    Future<int> count,
  ) => FutureBuilder<int>(
    future: count,
    builder: (context, snapshot) {
      final loading = snapshot.connectionState != ConnectionState.done;
      return DashboardStatCard(
        title: title,
        value: loading || snapshot.hasError
            ? '—'
            : snapshot.requireData.toString(),
        description: loading
            ? 'Carregando…'
            : snapshot.hasError
            ? 'Não foi possível carregar.'
            : description,
        icon: icon,
      );
    },
  );

  Widget _sectionTitle(String text) => Text(
    text,
    style: const TextStyle(
      color: AppColors.textPrimary,
      fontSize: 17,
      fontWeight: FontWeight.bold,
    ),
  );

  Widget _grid(
    List<Widget> items, {
    required int wideColumns,
    bool compact = false,
  }) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = constraints.maxWidth >= 820
          ? wideColumns
          : constraints.maxWidth >= 520 || compact
          ? 2
          : 1;
      const gap = 12.0;
      final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final item in items) SizedBox(width: width, child: item),
        ],
      );
    },
  );

  Widget _action(IconData icon, String label, VoidCallback onTap) => Material(
    color: AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: const BorderSide(color: AppColors.border),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        child: Column(
          children: [
            Icon(icon, color: AppColors.primary),
            const SizedBox(height: 8),
            Text(label, textAlign: TextAlign.center),
          ],
        ),
      ),
    ),
  );

  Widget _section<T>({
    required String title,
    required String actionLabel,
    required VoidCallback more,
    required Future<List<T>> items,
    required String empty,
    required Widget Function(T item) buildItem,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          _sectionTitle(title),
          TextButton(onPressed: more, child: Text(actionLabel)),
        ],
      ),
      FutureBuilder<List<T>>(
        future: items,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: LinearProgressIndicator(),
            );
          }
          if (snapshot.hasError) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('Não foi possível carregar esta lista.'),
            );
          }
          final values = snapshot.requireData;
          if (values.isEmpty) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(empty),
            );
          }
          return Column(children: values.map(buildItem).toList());
        },
      ),
    ],
  );

  Widget _orderTile(ServiceOrderModel order) => Card(
    child: ListTile(
      leading: const Icon(Icons.build_outlined, color: AppColors.primary),
      title: Text(
        order.description,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        '${order.status} · ${appointmentDateLabel(order.createdAt)}',
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _open((_) => ServiceOrderDetailsScreen(orderId: order.id)),
    ),
  );

  Widget _appointmentTile(AppointmentModel appointment) => Card(
    child: ListTile(
      leading: const Icon(Icons.event_outlined, color: AppColors.primary),
      title: Text(
        appointment.description,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(appointmentDateTimeLabel(context, appointment.startsAt)),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _open(
        (_) => AppointmentDetailsScreen(
          id: appointment.id,
          service: AppointmentService(),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: _refresh,
    child: SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppHeader(
                title: 'Visão geral',
                subtitle:
                    'IRONCLAD AUTOMOTIVE · Consulta às ${appointmentTimeLabel(context, _data.asOf)}',
                actions: [
                  IconButton(
                    onPressed: _pending == null ? () => _refresh() : null,
                    icon: const Icon(Icons.refresh),
                    tooltip: 'Atualizar painel',
                  ),
                  IconButton(
                    onPressed: _logout,
                    icon: const Icon(Icons.logout),
                    tooltip: 'Sair da conta',
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _sectionTitle('Resumo da oficina'),
                    const SizedBox(height: 14),
                    _grid([
                      _stat(
                        'Clientes cadastrados',
                        'Total de clientes',
                        Icons.people_outline,
                        _data.clients,
                      ),
                      _stat(
                        'Veículos cadastrados',
                        'Total de veículos',
                        Icons.directions_car_outlined,
                        _data.vehicles,
                      ),
                      _stat(
                        'OS ativas',
                        'Abertas, em andamento e aguardando peças',
                        Icons.build_outlined,
                        _data.activeOrders,
                      ),
                      _stat(
                        'Orçamentos pendentes',
                        'Aguardando decisão',
                        Icons.request_quote_outlined,
                        _data.pendingBudgets,
                      ),
                      _stat(
                        'Agendamentos de hoje',
                        'Agendados para ${appointmentDateLabel(_data.asOf)}',
                        Icons.calendar_month_outlined,
                        _data.appointmentsToday,
                      ),
                    ], wideColumns: 3),
                    const SizedBox(height: 28),
                    _sectionTitle('Ações rápidas'),
                    const SizedBox(height: 14),
                    _grid(
                      [
                        _action(
                          Icons.person_add_alt_1,
                          'Novo cliente',
                          () => _open((_) => const ClientFormScreen()),
                        ),
                        _action(
                          Icons.directions_car_outlined,
                          'Veículos por cliente',
                          widget.onClients,
                        ),
                        _action(
                          Icons.add_box_outlined,
                          'Nova ordem de serviço',
                          () => _open((_) => const ServiceOrderFormScreen()),
                        ),
                        _action(
                          Icons.request_quote_outlined,
                          'Orçamentos',
                          () => _open((_) => const BudgetsScreen()),
                        ),
                        _action(
                          Icons.event_available_outlined,
                          'Novo agendamento',
                          () => _open(
                            (_) => AppointmentFormScreen(
                              service: AppointmentService(),
                            ),
                          ),
                        ),
                      ],
                      wideColumns: 5,
                      compact: true,
                    ),
                    const SizedBox(height: 24),
                    _section(
                      title: 'Ordens de serviço recentes',
                      actionLabel: 'Ver todas as OS',
                      more: widget.onServices,
                      items: _data.recentOrders,
                      empty: 'Nenhuma ordem de serviço cadastrada.',
                      buildItem: _orderTile,
                    ),
                    const SizedBox(height: 24),
                    _section(
                      title: 'Próximos agendamentos',
                      actionLabel: 'Ver agenda',
                      more: widget.onAppointments,
                      items: _data.upcomingAppointments,
                      empty: 'Nenhum agendamento futuro.',
                      buildItem: _appointmentTile,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
