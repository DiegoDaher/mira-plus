class Genre {
  const Genre({required this.id, required this.name, required this.slug});

  final int id;
  final String name;
  final String slug;

  factory Genre.fromJson(Map<String, dynamic> json) => Genre(
        id: (json['id'] as num).toInt(),
        name: json['name'] as String,
        slug: json['slug'] as String,
      );

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'slug': slug};

  @override
  bool operator ==(Object other) => other is Genre && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
