import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../services/service_order_form_screen.dart';
import '../clients/clients_form_screen.dart';

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),

          const Text(
            'Visão geral',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Acompanhe o movimento da sua oficina.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
          ),

          const SizedBox(height: 28),

          const Text(
            'Resumo da oficina',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 16),

          const Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _DashboardCard(
                title: 'Clientes',
                value: '—',
                description: 'Cadastrados',
                icon: Icons.people_outline,
              ),
              _DashboardCard(
                title: 'Serviços',
                value: '—',
                description: 'Em andamento',
                icon: Icons.build_outlined,
              ),
              _DashboardCard(
                title: 'Agendamentos',
                value: '—',
                description: 'Programados',
                icon: Icons.calendar_month_outlined,
              ),
              _DashboardCard(
                title: 'Orçamentos',
                value: '—',
                description: 'Pendentes',
                icon: Icons.receipt_long_outlined,
              ),
            ],
          ),

          const SizedBox(height: 32),

          const Text(
            'Acesso rápido',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 16),

          _QuickAccessCard(
            title: 'Cadastrar cliente',
            description: 'Adicione um novo cliente à oficina.',
            icon: Icons.person_add_alt_1,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ClientFormScreen(),
                ),
              );
            },
          ),

          const SizedBox(height: 12),

          _QuickAccessCard(
            title: 'Nova ordem de serviço',
            description: 'Registre um novo serviço.',
            icon: Icons.add_circle_outline,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ServiceOrderFormScreen(),
                ),
              );
            },
          ),

          const SizedBox(height: 12),

          _QuickAccessCard(
            title: 'Novo agendamento',
            description: 'Organize um atendimento.',
            icon: Icons.event_available_outlined,
            onTap: () {
              // Vamos implementar essa navegação depois.
            },
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _DashboardCard extends StatelessWidget {
  final String title;
  final String value;
  final String description;
  final IconData icon;

  const _DashboardCard({
    required this.title,
    required this.value,
    required this.description,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 240,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 26),

          const SizedBox(height: 18),

          Text(
            title,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 4),

          Text(
            description,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAccessCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final VoidCallback onTap;

  const _QuickAccessCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.primary),
            ),

            const SizedBox(width: 14),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    description,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),

            const Icon(Icons.chevron_right, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}
