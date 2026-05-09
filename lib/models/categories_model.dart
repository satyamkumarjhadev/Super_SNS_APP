class CategoriesModel {
  final String id;
  final String title;
  final String icon;

  CategoriesModel({
    required this.id,
    required this.title,
    required this.icon,
  });

  factory CategoriesModel.fromDoc(Map<String, dynamic> data, String id) {
    return CategoriesModel(
      id: data['CatId'] ?? id,
      title: data['title'] ?? '',
      icon: data['icon'] ?? '',
    );
  }
}
