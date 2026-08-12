class Sale {
  const Sale({
    this.id,
    required this.cashSessionId,
    required this.subtotalCents,
    required this.totalCents,
    required this.amountReceivedCents,
    required this.changeCents,
    required this.soldAt,
    this.status = 'completed',
    this.cancelledAt,
    this.cancellationReason,
  });

  final int? id;
  final int cashSessionId;
  final int subtotalCents;
  final int totalCents;
  final int amountReceivedCents;
  final int changeCents;
  final String status;
  final DateTime soldAt;
  final DateTime? cancelledAt;
  final String? cancellationReason;

  double get subtotal => subtotalCents / 100;
  double get total => totalCents / 100;
  double get amountReceived => amountReceivedCents / 100;
  double get change => changeCents / 100;

  bool get isCompleted => status == 'completed';
  bool get isCancelled => status == 'cancelled';

  factory Sale.fromMap(Map<String, Object?> map) {
    final cancelledAtValue = map['cancelled_at'] as String?;

    return Sale(
      id: map['id'] as int?,
      cashSessionId: map['cash_session_id'] as int,
      subtotalCents: map['subtotal_cents'] as int,
      totalCents: map['total_cents'] as int,
      amountReceivedCents: map['amount_received_cents'] as int,
      changeCents: map['change_cents'] as int,
      status: map['status'] as String,
      soldAt: DateTime.parse(map['sold_at'] as String),
      cancelledAt: cancelledAtValue == null
          ? null
          : DateTime.parse(cancelledAtValue),
      cancellationReason: map['cancellation_reason'] as String?,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'cash_session_id': cashSessionId,
      'subtotal_cents': subtotalCents,
      'total_cents': totalCents,
      'amount_received_cents': amountReceivedCents,
      'change_cents': changeCents,
      'status': status,
      'sold_at': soldAt.toIso8601String(),
      'cancelled_at': cancelledAt?.toIso8601String(),
      'cancellation_reason': cancellationReason,
    };
  }

  Sale copyWith({
    int? id,
    int? cashSessionId,
    int? subtotalCents,
    int? totalCents,
    int? amountReceivedCents,
    int? changeCents,
    String? status,
    DateTime? soldAt,
    DateTime? cancelledAt,
    String? cancellationReason,
  }) {
    return Sale(
      id: id ?? this.id,
      cashSessionId: cashSessionId ?? this.cashSessionId,
      subtotalCents: subtotalCents ?? this.subtotalCents,
      totalCents: totalCents ?? this.totalCents,
      amountReceivedCents: amountReceivedCents ?? this.amountReceivedCents,
      changeCents: changeCents ?? this.changeCents,
      status: status ?? this.status,
      soldAt: soldAt ?? this.soldAt,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      cancellationReason: cancellationReason ?? this.cancellationReason,
    );
  }
}
