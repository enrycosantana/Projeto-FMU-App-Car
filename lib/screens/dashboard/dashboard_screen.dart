import 'package:flutter/material.dart';

import '../budgets/budgets_screen.dart';
import '../../core/constants/app_colors.dart';
import '../../components/app_bottom_navigation.dart';
import '../../components/app_header.dart';
import '../../components/dashboard_stat_card.dart';
import '../../services/auth_service.dart';

import '../clients/clients_screen.dart';
import '../services/services_screen.dart';
import '../appointments/appointments_screen.dart';
import '../clients/clients_form_screen.dart';
import '../services/service_order_form_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;

  Future<void> _logout() async {
    try {
      await AuthService().signOut();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível sair da conta.')),
      );
    }
  }

  Future<void> _openClientForm() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ClientFormScreen()),
    );
  }

  Widget _buildDashboard() {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppHeader(
            title: 'Visão geral',
            subtitle: 'Bem-vindo ao IRONCLAD AUTOMOTIVE',
            actions: [
              IconButton(
                onPressed: _logout,
                icon: const Icon(Icons.logout, color: AppColors.textSecondary),
                tooltip: 'Sair da conta',
              ),
            ],
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Resumo da oficina',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 14),

                LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 600;
                    final cardWidth = isWide
                        ? (constraints.maxWidth - 16) / 2
                        : constraints.maxWidth;

                    return Wrap(
                      spacing: 16,
                      runSpacing: 16,
                      children: [
                        SizedBox(
                          width: cardWidth,
                          child: const DashboardStatCard(
                            title: 'Clientes cadastrados',
                            value: '128',
                            description: 'Total de clientes',
                            icon: Icons.people_outline,
                          ),
                        ),
                        SizedBox(
                          width: cardWidth,
                          child: const DashboardStatCard(
                            title: 'Veículos',
                            value: '164',
                            description: 'Veículos registrados',
                            icon: Icons.directions_car_outlined,
                          ),
                        ),
                        SizedBox(
                          width: cardWidth,
                          child: const DashboardStatCard(
                            title: 'Serviços em andamento',
                            value: '12',
                            description: 'Ordens em execução',
                            icon: Icons.build_outlined,
                          ),
                        ),
                        SizedBox(
                          width: cardWidth,
                          child: const DashboardStatCard(
                            title: 'Agendamentos',
                            value: '08',
                            description: 'Agendamentos de hoje',
                            icon: Icons.calendar_month_outlined,
                          ),
                        ),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 28),

                const Text(
                  'Ações rápidas',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 14),

                Row(
                  children: [
                    Expanded(
                      child: _buildQuickAction(
                        icon: Icons.person_add_alt_1,
                        label: 'Novo cliente',
                        onTap: _openClientForm,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildQuickAction(
                        icon: Icons.add_box_outlined,
                        label: 'Novo serviço',
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  const ServiceOrderFormScreen(),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildQuickAction(
                        icon: Icons.request_quote_outlined,
                        label: 'Orçamentos',
                        onTap: () => Navigator.push<void>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const BudgetsScreen(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 28),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Ordens de serviço recentes',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _currentIndex = 2;
                        });
                      },
                      child: const Text(
                        'Ver todas',
                        style: TextStyle(color: AppColors.primary),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                _buildRecentService(
                  code: 'OS #00128',
                  vehicle: 'Honda Civic • ABC-1234',
                  service: 'Revisão completa',
                  status: 'Em andamento',
                  statusColor: AppColors.warning,
                ),

                const SizedBox(height: 12),

                _buildRecentService(
                  code: 'OS #00127',
                  vehicle: 'Toyota Corolla • DEF-5678',
                  service: 'Troca de óleo',
                  status: 'Concluído',
                  statusColor: AppColors.success,
                ),

                const SizedBox(height: 12),

                _buildRecentService(
                  code: 'OS #00126',
                  vehicle: 'Volkswagen Golf • GHI-9012',
                  service: 'Manutenção dos freios',
                  status: 'Aguardando',
                  statusColor: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppColors.primary, size: 25),
            const SizedBox(height: 10),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentService({
    required String code,
    required String vehicle,
    required String service,
    required String status,
    required Color statusColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                code,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              Text(
                status,
                style: TextStyle(
                  color: statusColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            vehicle,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            service,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentPage() {
    switch (_currentIndex) {
      case 0:
        return _buildDashboard();
      case 1:
        return const ClientsScreen();
      case 2:
        return const ServicesScreen();
      case 3:
        return const AppointmentsScreen();
      default:
        return _buildDashboard();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(child: _buildCurrentPage()),
      bottomNavigationBar: AppBottomNavigation(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
      ),
    );
  }
}
