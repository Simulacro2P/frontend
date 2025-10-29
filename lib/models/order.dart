class OrderLine {
  final int productId;
  final String name;
  final int quantity;
  final num unitPrice;

  OrderLine(
      {required this.productId,
      required this.name,
      required this.quantity,
      required this.unitPrice});

  factory OrderLine.fromJson(Map<String, dynamic> j) => OrderLine(
        productId: j["productId"],
        name: j["name"],
        quantity: j["quantity"],
        unitPrice: j["unitPrice"],
      );
}

class OrderDto {
  final int id;
  final int companyId;
  final String status;
  final String createdAt;
  final num total;
  final List<OrderLine> items;

  OrderDto({
    required this.id,
    required this.companyId,
    required this.status,
    required this.createdAt,
    required this.total,
    required this.items,
  });

  factory OrderDto.fromJson(Map<String, dynamic> j) => OrderDto(
        id: j["id"],
        companyId: j["companyId"],
        status: j["status"],
        createdAt: j["createdAt"],
        total: j["total"],
        items: (j["items"] as List<dynamic>)
            .map((e) => OrderLine.fromJson(e))
            .toList(),
      );
}
