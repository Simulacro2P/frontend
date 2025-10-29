import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../api/api_service.dart';
import '../models/order.dart';
import '../providers/auth_provider.dart';
import 'package:provider/provider.dart';

final _currencyFormat = NumberFormat.currency(
  locale: 'es_MX',
  symbol: '\$',
  decimalDigits: 2,
);

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  List<OrderDto> orders = [];
  bool loading = true;
  String? error;

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });

    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      List<dynamic> raw;

      if (auth.isCustomer) {
        raw = await ApiService.getMyOrders();
      } else if (auth.isCompany) {
        raw = await ApiService.getCompanyOrders(companyId: auth.companyId);
      } else {
        // Admin: muestra todos los pedidos sin filtrar
        raw = await ApiService.getCompanyOrders();
      }

      orders = raw.map((e) => OrderDto.fromJson(e)).toList();
    } catch (e) {
      error = e.toString();
    } finally {
      setState(() => loading = false);
    }
  }

  Future<void> updateOrderStatus(OrderDto order, String newStatus) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Confirmar ${newStatus.toLowerCase()}"),
        content: Text(
          "¿Estás seguro de marcar el pedido #${order.id} como ${newStatus.toLowerCase()}?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancelar"),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child:
                Text(newStatus == "Cancelado" ? "Sí, cancelar" : "Sí, enviar"),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => loading = true);
    try {
      final ok = await ApiService.patchOrderStatus(order.id, newStatus);
      if (!mounted) return;

      if (ok) {
        await load();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Pedido marcado como $newStatus"),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Error al actualizar el estado del pedido"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => loading = false);
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case "pendiente":
        return Colors.orange;
      case "enviado":
        return Colors.green;
      case "cancelado":
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Mis Pedidos"),
        actions: [
          if (loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(),
                ),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: loading ? null : load,
            tooltip: "Recargar",
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (error != null)
            Card(
              color: theme.colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline,
                      color: theme.colorScheme.error,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        error!,
                        style: TextStyle(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (error != null) const SizedBox(height: 16),
          ...orders.map((order) {
            final statusColor = _getStatusColor(order.status);
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Pedido #${order.id}",
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                "Empresa ID: ${order.companyId}",
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: statusColor),
                          ),
                          child: Text(
                            order.status,
                            style: TextStyle(color: statusColor),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    Text(
                      "Productos",
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    ...order.items.map((item) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: Text(
                                  item.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  "x${item.quantity}",
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  _currencyFormat.format(item.unitPrice),
                                  style: theme.textTheme.bodyMedium,
                                  textAlign: TextAlign.right,
                                ),
                              ),
                            ],
                          ),
                        )),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Total",
                          style: theme.textTheme.titleMedium,
                        ),
                        Text(
                          _currencyFormat.format(order.total),
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                    if (auth.isCompany || auth.isAdmin)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (order.status.toLowerCase() != "enviado")
                              OutlinedButton.icon(
                                onPressed: () =>
                                    updateOrderStatus(order, "Enviado"),
                                icon: const Icon(Icons.local_shipping),
                                label: const Text("Marcar como enviado"),
                              ),
                            const SizedBox(width: 8),
                            if (order.status.toLowerCase() != "cancelado")
                              OutlinedButton.icon(
                                onPressed: () =>
                                    updateOrderStatus(order, "Cancelado"),
                                icon: const Icon(Icons.cancel),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: theme.colorScheme.error,
                                ),
                                label: const Text("Cancelar pedido"),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            );
          }),
          if (orders.isEmpty && !loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Column(
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 48,
                      color: Colors.grey,
                    ),
                    SizedBox(height: 16),
                    Text(
                      "No hay pedidos para mostrar",
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
