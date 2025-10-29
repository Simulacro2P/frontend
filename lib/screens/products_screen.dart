import 'package:flutter/material.dart';
import '../api/api_service.dart';
import '../models/product.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  List<Product> products = [];
  bool loading = true;
  String? error;

  // Campos para crear producto (Empresa/Admin)
  final nameCtrl = TextEditingController();
  final descCtrl = TextEditingController();
  final priceCtrl = TextEditingController();
  final stockCtrl = TextEditingController();

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });

    try {
      final role = Session.role;
      final cid = Session.companyId;
      List<dynamic> raw;

      if (role == "Empresa" && cid != null) {
        raw = await ApiService.getProducts(companyId: cid);
      } else {
        // para Admin/Cliente mostramos todos (o filtrar por slug si quieres)
        raw = await ApiService.getProducts();
      }

      products = raw.map((e) => Product.fromJson(e)).toList();
    } catch (e) {
      error = e.toString();
    } finally {
      setState(() => loading = false);
    }
  }

  Future<void> createProduct() async {
    final cid = Session.companyId;
    if (cid == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("No tienes companyId")));
      return;
    }
    final price = num.tryParse(priceCtrl.text) ?? 0;
    final stock = int.tryParse(stockCtrl.text) ?? 0;

    final ok = await ApiService.createProduct(
      companyId: cid,
      name: nameCtrl.text,
      description: descCtrl.text.isEmpty ? null : descCtrl.text,
      price: price,
      stock: stock,
    );

    if (ok) {
      nameCtrl.clear();
      descCtrl.clear();
      priceCtrl.clear();
      stockCtrl.clear();
      await load();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Producto creado")));
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Error al crear")));
    }
  }

  Future<void> orderProduct(Product p) async {
    // Cliente crea pedido con 1 item (ejemplo sencillo)
    final ok = await ApiService.createOrder(companyId: p.companyId, items: [
      {"productId": p.id, "quantity": 1}
    ]);
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ok ? "Pedido creado" : "Error al pedir")));
  }

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  Widget build(BuildContext context) {
    final role = Session.role;

    return Scaffold(
      appBar: AppBar(title: const Text("Productos")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          if (role == "Empresa")
            Card(
              elevation: 0.5,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Crear producto",
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Wrap(runSpacing: 8, spacing: 12, children: [
                        SizedBox(
                          width: 200,
                          child: TextField(
                              controller: nameCtrl,
                              decoration:
                                  const InputDecoration(labelText: "Nombre")),
                        ),
                        SizedBox(
                          width: 300,
                          child: TextField(
                              controller: descCtrl,
                              decoration: const InputDecoration(
                                  labelText: "Descripción")),
                        ),
                        SizedBox(
                          width: 140,
                          child: TextField(
                              controller: priceCtrl,
                              decoration:
                                  const InputDecoration(labelText: "Precio")),
                        ),
                        SizedBox(
                          width: 120,
                          child: TextField(
                              controller: stockCtrl,
                              decoration:
                                  const InputDecoration(labelText: "Stock")),
                        ),
                        FilledButton(
                            onPressed: createProduct,
                            child: const Text("Crear")),
                      ]),
                    ]),
              ),
            ),
          const SizedBox(height: 12),
          if (loading) const LinearProgressIndicator(),
          if (error != null)
            Text(error!, style: const TextStyle(color: Colors.red)),
          Expanded(
            child: GridView.count(
              crossAxisCount: 3,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              children: products.map((p) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.name,
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 6),
                          Text(p.description ?? "-"),
                          const Spacer(),
                          Text("Bs ${p.price} • Stock: ${p.stock}"),
                          const SizedBox(height: 8),
                          Row(children: [
                            if (role == "Cliente")
                              FilledButton(
                                onPressed: () => orderProduct(p),
                                child: const Text("Pedir"),
                              ),
                          ]),
                        ]),
                  ),
                );
              }).toList(),
            ),
          ),
        ]),
      ),
    );
  }
}
