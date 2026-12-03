import '../models/appointment_model.dart';
import '../models/service_order_model.dart';
import 'appointment_service.dart';
import 'budget_service.dart';
import 'client_service.dart';
import 'service_order_service.dart';
import 'vehicle_service.dart';

/// Each result can load or fail independently while sharing one refresh time.
class DashboardData {
  const DashboardData({
    required this.asOf,
    required this.clients,
    required this.vehicles,
    required this.activeOrders,
    required this.pendingBudgets,
    required this.appointmentsToday,
    required this.recentOrders,
    required this.upcomingAppointments,
  });

  final DateTime asOf;
  final Future<int> clients;
  final Future<int> vehicles;
  final Future<int> activeOrders;
  final Future<int> pendingBudgets;
  final Future<int> appointmentsToday;
  final Future<List<ServiceOrderModel>> recentOrders;
  final Future<List<AppointmentModel>> upcomingAppointments;

  Iterable<Future<Object>> get requests => [
    clients,
    vehicles,
    activeOrders,
    pendingBudgets,
    appointmentsToday,
    recentOrders,
    upcomingAppointments,
  ];
}

class DashboardService {
  DashboardService({DateTime Function()? now}) : _now = now ?? DateTime.now;

  static const listLimit = 5;
  final DateTime Function() _now;

  DashboardData load() {
    final asOf = _now();
    final orders = ServiceOrderService();
    final appointments = AppointmentService();
    return DashboardData(
      asOf: asOf,
      clients: ClientService().countClients(),
      vehicles: VehicleService().countVehicles(),
      activeOrders: orders.countActiveOrders(),
      pendingBudgets: BudgetService().countPendingBudgets(),
      appointmentsToday: appointments.countScheduledForDay(asOf),
      recentOrders: orders.getRecentOrders(limit: listLimit),
      upcomingAppointments: appointments.getUpcomingAppointments(
        from: asOf,
        limit: listLimit,
      ),
    );
  }
}
