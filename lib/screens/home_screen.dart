// ignore_for_file: use_build_context_synchronously
import 'package:flutter/material.dart';
import '../providers/auth_provider.dart';
import 'package:provider/provider.dart';

class _ActionCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final String route;

  const _ActionCard({
    Key? key,
    required this.title,
    required this.description,
    required this.icon,
    required this.route,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 250,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.pushNamed(context, route),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  icon,
                  size: 32,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          auth.isAdmin 
              ? "Panel de Administracion" 
              : auth.isCompany 
                  ? "Portal Empresarial" 
                  : "Portal de Cliente"
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: "Cerrar sesion",
            onPressed: () {
              auth.logout();
              Navigator.pushNamedAndRemoveUntil(context, "/", (_) => false);
            },
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Card(
                    color: theme.colorScheme.primaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                auth.isAdmin
                                    ? Icons.admin_panel_settings
                                    : auth.isCompany
                                        ? Icons.business
                                        : Icons.person,
                                size: 32,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "Bienvenido",
                                      style: theme.textTheme.titleLarge,
                                    ),
                                    Text(
                                      auth.email ?? "",
                                      style: theme.textTheme.bodyLarge?.copyWith(
                                        color: theme.colorScheme.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (auth.isCompany) ...[
                            const SizedBox(height: 8),
                            Text(
                              "ID de Empresa: ${auth.companyId ?? 'No asignado'}",
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (auth.isAdmin) ...[
                    Text(
                      "Administracion",
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        _ActionCard(
                          title: "Empresas",
                          description: "Gestionar empresas registradas",
                          icon: Icons.business,
                          route: "/companies",
                        ),
                        _ActionCard(
                          title: "Productos",
                          description: "Ver productos de todas las empresas",
                          icon: Icons.inventory_2,
                          route: "/products",
                        ),
                        _ActionCard(
                          title: "Pedidos",
                          description: "Ver pedidos de todas las empresas",
                          icon: Icons.shopping_cart,
                          route: "/orders",
                        ),
                      ],
                    ),
                  ] else if (auth.isCompany) ...[
                    Text(
                      "Gestion Empresarial",
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        _ActionCard(
                          title: "Mis Productos",
                          description: "Gestionar catalogo de productos",
                          icon: Icons.inventory_2,
                          route: "/products",
                        ),
                        _ActionCard(
                          title: "Pedidos Recibidos",
                          description: "Ver y gestionar pedidos de clientes",
                          icon: Icons.shopping_cart,
                          route: "/orders",
                        ),
                      ],
                    ),
                  ] else ...[
                    Text(
                      "Opciones disponibles",
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        _ActionCard(
                          title: "Catalogo",
                          description: "Ver productos disponibles",
                          icon: Icons.store,
                          route: "/products",
                        ),
                        _ActionCard(
                          title: "Mis Pedidos",
                          description: "Historial de pedidos realizados",
                          icon: Icons.receipt_long,
                          route: "/orders",
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
