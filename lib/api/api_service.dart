import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

class Session {
  static String? token;
  static String? role; // "Admin" | "Empresa" | "Cliente"
  static int? companyId; // solo para Empresa
  static int? userId;
  static String? email;
}

class ApiService {
  // ⚠️ Cambia esto a tu URL/puerto de la API
  static const String baseUrl =
      "https://app-251029022853.azurewebsites.net/api";

  static Map<String, String> _headers({bool auth = false}) {
    final h = {"Content-Type": "application/json"};
    if (auth && Session.token != null) {
      h["Authorization"] = "Bearer ${Session.token!}";
    }
    return h;
  }

  // =====================
  // AUTH: login
  // =====================
  static Future<String?> login(String email, String password) async {
    try {
      final url = Uri.parse("$baseUrl/auth/login");
      final res = await http
          .post(
            url,
            headers: _headers(),
            body: jsonEncode({"email": email, "password": password}),
          )
          .timeout(const Duration(seconds: 20));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return data["token"];
      } else {
        final body =
            res.body.isNotEmpty ? res.body : res.reasonPhrase ?? "Error";
        throw Exception("Login ${res.statusCode}: $body");
      }
    } on TimeoutException {
      throw Exception("Tiempo de espera agotado al conectar con el servidor.");
    } catch (e) {
      throw Exception("No se pudo iniciar sesión: $e");
    }
  }

  // =====================
  // AUTH: register (ÚNICA versión)
  // 0=Admin, 1=Empresa, 2=Cliente
  // =====================
  static Future<bool> register({
    required String email,
    required String password,
    required int role,
    int? companyId, // opcional para Empresa
  }) async {
    try {
      final url = Uri.parse("$baseUrl/auth/register");
      final body = {
        "email": email,
        "password": password,
        "role": role,
      };
      if (companyId != null) body["companyId"] = companyId;

      final res = await http
          .post(url, headers: _headers(), body: jsonEncode(body))
          .timeout(const Duration(seconds: 20));

      if (res.statusCode == 200 || res.statusCode == 201) return true;

      final err = res.body.isNotEmpty ? res.body : res.reasonPhrase ?? "Error";
      throw Exception("Registro ${res.statusCode}: $err");
    } on TimeoutException {
      throw Exception("Tiempo de espera agotado al registrar.");
    } catch (e) {
      throw Exception("No se pudo registrar: $e");
    }
  }

  // (OPCIONAL) ADMIN: asignar empresa a un usuario Empresa
  static Future<bool> assignUserCompany({
    required int userId,
    required int companyId,
  }) async {
    final url =
        Uri.parse("$baseUrl/users/$userId/company?companyId=$companyId");
    final res = await http.patch(url, headers: _headers(auth: true));
    return res.statusCode == 200;
  }

  static Future<bool> loadProfile() async {
    try {
      final url = Uri.parse("$baseUrl/users/me");
      final res = await http
          .get(url, headers: _headers(auth: true))
          .timeout(const Duration(seconds: 20));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);

        Session.userId = data["id"] as int?;
        Session.email = data["email"]?.toString();

        final rawRole = data["role"];
        if (rawRole is int) {
          Session.role = switch (rawRole) {
            0 => "Admin",
            1 => "Empresa",
            2 => "Cliente",
            _ => "Cliente",
          };
        } else {
          Session.role = rawRole?.toString();
        }

        final rawCompanyId = data["companyId"];
        Session.companyId = (rawCompanyId is int)
            ? rawCompanyId
            : int.tryParse("${rawCompanyId ?? ''}");

        return true;
      } else {
        final body =
            res.body.isNotEmpty ? res.body : res.reasonPhrase ?? "Error";
        throw Exception("Perfil ${res.statusCode}: $body");
      }
    } on TimeoutException {
      throw Exception("Tiempo de espera agotado al obtener el perfil.");
    } catch (e) {
      throw Exception("No se pudo obtener el perfil: $e");
    }
  }

  // -----------------------
  // Companies
  // -----------------------
  static Future<List<dynamic>> getCompanies() async {
    final url = Uri.parse("$baseUrl/companies");
    final res = await http.get(url, headers: _headers());
    if (res.statusCode == 200) {
      return jsonDecode(res.body) as List<dynamic>;
    }
    return [];
  }

  static Future<bool> createCompany({
    required String name,
    required String slug,
    String? description,
  }) async {
    final url = Uri.parse("$baseUrl/companies");
    final res = await http.post(
      url,
      headers: _headers(auth: true),
      body:
          jsonEncode({"name": name, "slug": slug, "description": description}),
    );
    return res.statusCode == 201 || res.statusCode == 200;
  }

  static Future<bool> deleteCompany(int id) async {
    final url = Uri.parse("$baseUrl/companies/$id");
    final res = await http.delete(url, headers: _headers(auth: true));
    return res.statusCode == 204;
  }

  // -----------------------
// Companies (con retorno de JSON)
// -----------------------
  static Future<Map<String, dynamic>> createCompanyReturning({
    required String name,
    required String slug,
    String? description,
  }) async {
    final url = Uri.parse("$baseUrl/companies");
    final res = await http.post(
      url,
      headers: _headers(auth: true),
      body: jsonEncode({
        "name": name,
        "slug": slug,
        "description": description,
      }),
    );

    if (res.statusCode == 201 || res.statusCode == 200) {
      final data = jsonDecode(res.body);
      if (data is Map<String, dynamic>) {
        return data; // retorna todo el JSON con el id incluido
      } else {
        throw Exception("Respuesta inesperada al crear empresa");
      }
    }

    final err = res.body.isNotEmpty ? res.body : res.reasonPhrase ?? "Error";
    throw Exception("Error al crear empresa ${res.statusCode}: $err");
  }

  // -----------------------
  // Products
  // -----------------------
  static Future<List<dynamic>> getProducts(
      {int? companyId, String? companySlug}) async {
    final qp = <String, String>{};
    if (companyId != null) qp["companyId"] = "$companyId";
    if (companySlug != null) qp["companySlug"] = companySlug;

    final url = Uri.parse("$baseUrl/products")
        .replace(queryParameters: qp.isEmpty ? null : qp);
    final res = await http.get(url, headers: _headers());
    if (res.statusCode == 200) {
      return jsonDecode(res.body) as List<dynamic>;
    }
    return [];
  }

  static Future<bool> createProduct({
    required int companyId,
    required String name,
    String? description,
    required num price,
    required int stock,
  }) async {
    final url = Uri.parse("$baseUrl/products");
    final res = await http.post(
      url,
      headers: _headers(auth: true),
      body: jsonEncode({
        "companyId": companyId,
        "name": name,
        "description": description,
        "price": price,
        "stock": stock,
      }),
    );
    return res.statusCode == 201 || res.statusCode == 200;
  }

  // -----------------------
  // Orders
  // -----------------------
  static Future<bool> createOrder({
    required int companyId,
    required List<Map<String, dynamic>> items, // [{productId, quantity}]
  }) async {
    final url = Uri.parse("$baseUrl/orders");
    final res = await http.post(
      url,
      headers: _headers(auth: true),
      body: jsonEncode({"companyId": companyId, "items": items}),
    );
    return res.statusCode == 200;
  }

  static Future<List<dynamic>> getMyOrders() async {
    final url = Uri.parse("$baseUrl/orders/mine");
    final res = await http.get(url, headers: _headers(auth: true));
    if (res.statusCode == 200) {
      return jsonDecode(res.body) as List<dynamic>;
    }
    return [];
  }

  static Future<List<dynamic>> getCompanyOrders({int? companyId}) async {
    final qp = <String, String>{};
    if (companyId != null) qp["companyId"] = "$companyId";
    final url = Uri.parse("$baseUrl/orders/company")
        .replace(queryParameters: qp.isEmpty ? null : qp);
    final res = await http.get(url, headers: _headers(auth: true));
    if (res.statusCode == 200) {
      return jsonDecode(res.body) as List<dynamic>;
    }
    return [];
  }

  static Future<bool> patchOrderStatus(int orderId, String status) async {
    final url = Uri.parse("$baseUrl/orders/$orderId/status?status=$status");
    final res = await http.patch(url, headers: _headers(auth: true));
    return res.statusCode == 200;
  }
}
