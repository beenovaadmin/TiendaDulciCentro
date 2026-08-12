class CashSummary {
  const CashSummary({
    required this.cashSessionId,
    required this.openingAmountCents,
    required this.totalSalesCents,
    required this.expectedAmountCents,
    required this.salesCount,
  });

  final int cashSessionId;
  final int openingAmountCents;
  final int totalSalesCents;
  final int expectedAmountCents;
  final int salesCount;

  double get openingAmount => openingAmountCents / 100;
  double get totalSales => totalSalesCents / 100;
  double get expectedAmount => expectedAmountCents / 100;

  factory CashSummary.fromMap(Map<String, Object?> map) {
    return CashSummary(
      cashSessionId: map['cash_session_id'] as int,
      openingAmountCents: map['opening_amount_cents'] as int,
      totalSalesCents: map['total_sales_cents'] as int,
      expectedAmountCents: map['expected_amount_cents'] as int,
      salesCount: map['sales_count'] as int,
    );
  }
}
