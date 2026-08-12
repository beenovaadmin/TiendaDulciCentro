class Purchase {
  const Purchase({
    this.id,
    required this.supplierId,
    required this.totalCents,
    required this.purchasedAt,
  });

  final int? id;
  final int supplierId;
  final int totalCents;
  final DateTime purchasedAt;

  double get total => totalCents / 100;

  factory Purchase.fromMap(Map<String, Object?> map) {
    return Purchase(
      id: map['id'] as int?,
      supplierId: map['supplier_id'] as int,
      totalCents: map['total_cents'] as int,
      purchasedAt: DateTime.parse(map['purchased_at'] as String),
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'supplier_id': supplierId,
      'total_cents': totalCents,
      'purchased_at': purchasedAt.toIso8601String(),
    };
  }

  Purchase copyWith({
    int? id,
    int? supplierId,
    int? totalCents,
    DateTime? purchasedAt,
  }) {
    return Purchase(
      id: id ?? this.id,
      supplierId: supplierId ?? this.supplierId,
      totalCents: totalCents ?? this.totalCents,
      purchasedAt: purchasedAt ?? this.purchasedAt,
    );
  }
}
