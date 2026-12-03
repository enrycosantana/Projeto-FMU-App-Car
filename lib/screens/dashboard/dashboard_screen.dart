import 'package:flutter/material.dart';

import '../../components/app_bottom_navigation.dart';
import '../../core/constants/app_colors.dart';
import '../appointments/appointments_screen.dart';
import '../clients/clients_screen.dart';
import '../services/services_screen.dart';
import 'home_tab.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;

  void _selectPage(int index) => setState(() => _currentIndex = index);

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    body: SafeArea(
      child: switch (_currentIndex) {
        1 => const ClientsScreen(),
        2 => const ServicesScreen(),
        3 => const AppointmentsScreen(),
        _ => HomeTab(
          onClients: () => _selectPage(1),
          onServices: () => _selectPage(2),
          onAppointments: () => _selectPage(3),
        ),
      },
    ),
    bottomNavigationBar: AppBottomNavigation(
      currentIndex: _currentIndex,
      onTap: _selectPage,
    ),
  );
}
