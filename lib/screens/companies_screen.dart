import 'package:flutter/material.dart';
import '../api/api_service.dart';
import '../models/company.dart';

class CompaniesScreen extends StatefulWidget {
  const CompaniesScreen({super.key});

  @override
  State<CompaniesScreen> createState() => _CompaniesScreenState();
}

class _CompaniesScreenState extends State<CompaniesScreen> {
  List<Company> companies = [];
  bool loading = true;
  String? error;

  // Form empresa
  final nameCtrl = TextEditingController();
  final slugCtrl = TextEditingController();
  final descCtrl = TextEditingController();

  // Form cuenta (dueña de la empresa)
  final emailCtrl = TextEditingController();
  final passCtrl = TextEditingController();

  bool creating = false;
  static const int roleEmpresa = 1; // Empresa = 1

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final raw = await ApiService.getCompanies();
      companies = raw.map((e) => Company.fromJson(e)).toList();
    } catch (e) {
      error = e.toString();
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  bool _validate() {
    if (nameCtrl.text.trim().isEmpty ||
        slugCtrl.text.trim().isEmpty ||
        emailCtrl.text.trim().isEmpty ||
        passCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("Completa nombre, slug, email y contraseña")),
      );
      return false;
    }
    return true;
  }

  Future<void> createCompanyAndOwner() async {
    if (!_validate()) return;

    setState(() {
      creating = true;
      error = null;
    });

    try {
      // 1) Crear empresa y obtener su ID (ApiService resuelve el id y devuelve JSON)
      final created = await ApiService.createCompanyReturning(
        name: nameCtrl.text.trim(),
        slug: slugCtrl.text.trim(),
        description: descCtrl.text.trim().isEmpty ? null : descCtrl.text.trim(),
      );
      final int companyId = (created["id"] as num).toInt();

      // 2) Registrar la cuenta con role Empresa (1) y companyId
      final ok = await ApiService.register(
        email: emailCtrl.text.trim(),
        password: passCtrl.text,
        role: roleEmpresa,
        companyId: companyId,
      );

      if (!mounted) return;

      if (ok) {
        // limpiar formularios
        nameCtrl.clear();
        slugCtrl.clear();
        descCtrl.clear();
        emailCtrl.clear();
        passCtrl.clear();

        await load();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text("Empresa y cuenta creadas correctamente")),
        );
      } else {
        setState(
            () => error = "Empresa creada, pero no se pudo crear la cuenta.");
      }
    } catch (e) {
      setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Empresas (Admin)")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Card(
              elevation: 0.5,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Crear empresa + cuenta (role = Empresa = 1)",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        // Empresa
                        SizedBox(
                          width: 240,
                          child: TextField(
                            controller: nameCtrl,
                            decoration:
                                const InputDecoration(labelText: "Nombre"),
                          ),
                        ),
                        SizedBox(
                          width: 220,
                          child: TextField(
                            controller: slugCtrl,
                            decoration: const InputDecoration(
                                labelText: "Slug (único)"),
                          ),
                        ),
                        SizedBox(
                          width: 340,
                          child: TextField(
                            controller: descCtrl,
                            decoration: const InputDecoration(
                                labelText: "Descripción (opcional)"),
                          ),
                        ),

                        // Cuenta (dueña de la empresa)
                        SizedBox(
                          width: 260,
                          child: TextField(
                            controller: emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                                labelText: "Email del dueño"),
                          ),
                        ),
                        SizedBox(
                          width: 220,
                          child: TextField(
                            controller: passCtrl,
                            obscureText: true,
                            decoration:
                                const InputDecoration(labelText: "Contraseña"),
                          ),
                        ),

                        FilledButton(
                          onPressed: creating ? null : createCompanyAndOwner,
                          child: const Text("Crear empresa y cuenta"),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (creating) const LinearProgressIndicator(),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(error!,
                            style: const TextStyle(color: Colors.red)),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (loading) const LinearProgressIndicator(),
            if (error == null && !loading) const SizedBox(height: 8),
            Expanded(
              child: ListView.separated(
                itemCount: companies.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final c = companies[i];
                  return Card(
                    child: ListTile(
                      title: Text("${c.name}  •  ${c.slug}"),
                      subtitle: Text(c.description ?? "-"),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          final ok = await ApiService.deleteCompany(c.id);
                          if (!mounted) return;
                          if (ok) {
                            await load();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text("Empresa eliminada")),
                            );
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text("No se pudo eliminar")),
                            );
                          }
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
