class CashSession {
  const CashSession({
    this.id,
    required this.openingAmountCents,
    required this.openedAt,
    this.closingAmountCents,
    this.expectedAmountCents,
    this.differenceCents,
    this.closedAt,
    this.status = 'open',
  });

  final int? id;
  final int openingAmountCents;
  final DateTime openedAt;
  final int? closingAmountCents;
  final int? expectedAmountCents;
  final int? differenceCents;
  final DateTime? closedAt;
  final String status;

  double get openingAmount => openingAmountCents / 100;
  double? get closingAmount =>
      closingAmountCents == null ? null : closingAmountCents! / 100;
  double? get expectedAmount =>
      expectedAmountCents == null ? null : expectedAmountCents! / 100;
  double? get difference =>
      differenceCents == null ? null : differenceCents! / 100;

  bool get isOpen => status == 'open';
  bool get isClosed => status == 'closed';

  factory CashSession.fromMap(Map<String, Object?> map) {
    final closedAtValue = map['closed_at'] as String?;

    return CashSession(
      id: map['id'] as int?,
      openingAmountCents: map['opening_amount_cents'] as int,
      openedAt: DateTime.parse(map['opened_at'] as String),
      closingAmountCents: map['closing_amount_cents'] as int?,
      expectedAmountCents: map['expected_amount_cents'] as int?,
      differenceCents: map['difference_cents'] as int?,
      closedAt: closedAtValue == null ? null : DateTime.parse(closedAtValue),
      status: map['status'] as String,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'opening_amount_cents': openingAmountCents,
      'opened_at': openedAt.toIso8601String(),
      'closing_amount_cents': closingAmountCents,
      'expected_amount_cents': expectedAmountCents,
      'difference_cents': differenceCents,
      'closed_at': closedAt?.toIso8601String(),
      'status': status,
    };
  }

  CashSession copyWith({
    int? id,
    int? openingAmountCents,
    DateTime? openedAt,
    int? closingAmountCents,
    int? expectedAmountCents,
    int? differenceCents,
    DateTime? closedAt,
    String? status,
  }) {
    return CashSession(
      id: id ?? this.id,
      openingAmountCents: openingAmountCents ?? this.openingAmountCents,
      openedAt: openedAt ?? this.openedAt,
      closingAmountCents: closingAmountCents ?? this.closingAmountCents,
      expectedAmountCents: expectedAmountCents ?? this.expectedAmountCents,
      differenceCents: differenceCents ?? this.differenceCents,
      closedAt: closedAt ?? this.closedAt,
      status: status ?? this.status,
    );
  }
}
