import 'package:flutter/material.dart';

import '../../components/app_header.dart';
import '../../components/app_search_field.dart';
import '../../core/constants/app_colors.dart';
import '../../models/client_model.dart';
import '../../services/client_service.dart';
import './clients_form_screen.dart';
import './clients_details_screen.dart';

class ClientsScreen extends StatefulWidget {
  const ClientsScreen({super.key});

  @override
  State<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends State<ClientsScreen> {
  final ClientService _clientService = ClientService();

  String _searchQuery = '';

  Future<void> _openClientForm() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ClientFormScreen()),
    );
  }

  List<ClientModel> _filterClients(List<ClientModel> clients) {
    if (_searchQuery.isEmpty) {
      return clients;
    }

    final query = _searchQuery.toLowerCase();

    return clients.where((client) {
      return client.name.toLowerCase().contains(query) ||
          client.phone.toLowerCase().contains(query) ||
          (client.email?.toLowerCase().contains(query) ?? false);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppHeader(
              title: 'Clientes',
              subtitle: 'Gerencie seus clientes cadastrados',
              actions: [
                FilledButton.icon(
                  onPressed: _openClientForm,
                  icon: const Icon(Icons.add),
                  label: const Text('Novo cliente'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.background,
                  ),
                ),
              ],
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: AppSearchField(
                hintText: 'Buscar por nome, telefone ou e-mail',
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value.trim();
                  });
                },
              ),
            ),

            const SizedBox(height: 16),

            Expanded(
              child: StreamBuilder<List<ClientModel>>(
                stream: _clientService.getClients(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    return const Center(
                      child: Text(
                        'Não foi possível carregar os clientes.',
                        style: TextStyle(color: AppColors.error),
                      ),
                    );
                  }

                  final clients = snapshot.data ?? [];
                  final filteredClients = _filterClients(clients);

                  if (clients.isEmpty) {
                    return _buildEmptyState(
                      'Nenhum cliente cadastrado',
                      'Clique em "Novo cliente" para começar.',
                    );
                  }

                  if (filteredClients.isEmpty) {
                    return _buildEmptyState(
                      'Nenhum resultado encontrado',
                      'Tente pesquisar por outro nome ou telefone.',
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    itemCount: filteredClients.length,
                    itemBuilder: (context, index) {
                      final client = filteredClients[index];

                      return _buildClientCard(client);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClientCard(ClientModel client) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ClientDetailsScreen(client: client),
              ),
            );
          },
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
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
                  alignment: Alignment.center,
                  child: Text(
                    client.name.isNotEmpty ? client.name[0].toUpperCase() : '?',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                const SizedBox(width: 14),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        client.name,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      const SizedBox(height: 5),

                      Text(
                        client.phone,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),

                      if (client.email != null && client.email!.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          client.email!,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const Icon(Icons.chevron_right, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(String title, String description) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.people_outline,
              size: 54,
              color: AppColors.textSecondary,
            ),

            const SizedBox(height: 16),

            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              description,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
