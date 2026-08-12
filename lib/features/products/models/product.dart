class Product {
  const Product({
    this.id,
    required this.barcode,
    required this.name,
    required this.salePriceCents,
    required this.stock,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final String barcode;
  final String name;
  final int salePriceCents;
  final int stock;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  double get salePrice => salePriceCents / 100;

  Product copyWith({
    int? id,
    String? barcode,
    String? name,
    int? salePriceCents,
    int? stock,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Product(
      id: id ?? this.id,
      barcode: barcode ?? this.barcode,
      name: name ?? this.name,
      salePriceCents: salePriceCents ?? this.salePriceCents,
      stock: stock ?? this.stock,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'barcode': barcode,
      'name': name,
      'sale_price_cents': salePriceCents,
      'stock': stock,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory Product.fromMap(Map<String, Object?> map) {
    return Product(
      id: map['id'] as int?,
      barcode: map['barcode'] as String,
      name: map['name'] as String,
      salePriceCents: map['sale_price_cents'] as int,
      stock: map['stock'] as int,
      isActive: (map['is_active'] as int) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }
}
