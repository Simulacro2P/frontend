class Company {
  final int id;
  final String name;
  final String slug;
  final String? description;

  Company(
      {required this.id,
      required this.name,
      required this.slug,
      this.description});

  factory Company.fromJson(Map<String, dynamic> j) => Company(
        id: j["id"],
        name: j["name"],
        slug: j["slug"],
        description: j["description"],
      );
}
