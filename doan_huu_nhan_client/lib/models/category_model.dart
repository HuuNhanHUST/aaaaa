class CategoryModel {
  final String id;
  final String name;
  final String color;

  CategoryModel({required this.id, required this.name, required this.color});

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['_id'] ?? '',
      name: json['name'] ?? '',
      color: json['color'] ?? '0xFF4285F4',
    );
  }

  Map<String, dynamic> toJson() {
    return {'_id': id, 'name': name, 'color': color};
  }
}
