class Product {
  final int id;
  final int companyId;
  final String name;
  final String? description;
  final num price;
  final int stock;

  Product({
    required this.id,
    required this.companyId,
    required this.name,
    required this.description,
    required this.price,
    required this.stock,
  });

  factory Product.fromJson(Map<String, dynamic> j) => Product(
        id: j["id"],
        companyId: j["companyId"],
        name: j["name"],
        description: j["description"],
        price: j["price"],
        stock: j["stock"],
      );
}
