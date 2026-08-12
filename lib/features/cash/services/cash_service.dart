import '../../../core/database/database_helper.dart';
import '../models/cash_session.dart';
import '../models/cash_summary.dart';

class CashService {
  CashService({DatabaseHelper? databaseHelper})
    : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _databaseHelper;

  Future<CashSession?> getOpenSession() async {
    final database = await _databaseHelper.database;

    final maps = await database.query(
      'cash_sessions',
      where: 'status = ?',
      whereArgs: ['open'],
      orderBy: 'opened_at DESC',
      limit: 1,
    );

    if (maps.isEmpty) {
      return null;
    }

    return CashSession.fromMap(maps.first);
  }

  Future<CashSession> openCashSession({required int openingAmountCents}) async {
    if (openingAmountCents < 0) {
      throw ArgumentError('El efectivo inicial no puede ser negativo.');
    }

    final database = await _databaseHelper.database;

    return database.transaction((transaction) async {
      final openSessions = await transaction.query(
        'cash_sessions',
        columns: ['id'],
        where: 'status = ?',
        whereArgs: ['open'],
        limit: 1,
      );

      if (openSessions.isNotEmpty) {
        throw StateError('Ya existe una caja abierta.');
      }

      final session = CashSession(
        openingAmountCents: openingAmountCents,
        openedAt: DateTime.now(),
      );

      final sessionId = await transaction.insert(
        'cash_sessions',
        session.toMap(),
      );

      return session.copyWith(id: sessionId);
    });
  }

  Future<CashSummary> getCashSummary(int cashSessionId) async {
    final database = await _databaseHelper.database;

    final maps = await database.rawQuery(
      '''
      SELECT
        cs.id AS cash_session_id,
        cs.opening_amount_cents AS opening_amount_cents,
        COALESCE(SUM(
          CASE
            WHEN s.status = 'completed' THEN s.total_cents
            ELSE 0
          END
        ), 0) AS total_sales_cents,
        cs.opening_amount_cents + COALESCE(SUM(
          CASE
            WHEN s.status = 'completed' THEN s.total_cents
            ELSE 0
          END
        ), 0) AS expected_amount_cents,
        COUNT(
          CASE
            WHEN s.status = 'completed' THEN 1
          END
        ) AS sales_count
      FROM cash_sessions cs
      LEFT JOIN sales s
        ON s.cash_session_id = cs.id
      WHERE cs.id = ?
      GROUP BY cs.id, cs.opening_amount_cents
      ''',
      [cashSessionId],
    );

    if (maps.isEmpty) {
      throw StateError('No se encontró la sesión de caja.');
    }

    return CashSummary.fromMap(maps.first);
  }

  Future<CashSession> closeCashSession({
    required int cashSessionId,
    required int closingAmountCents,
  }) async {
    if (closingAmountCents < 0) {
      throw ArgumentError('El efectivo contado no puede ser negativo.');
    }

    final database = await _databaseHelper.database;

    return database.transaction((transaction) async {
      final sessionMaps = await transaction.query(
        'cash_sessions',
        where: 'id = ? AND status = ?',
        whereArgs: [cashSessionId, 'open'],
        limit: 1,
      );

      if (sessionMaps.isEmpty) {
        throw StateError('La caja ya está cerrada o no existe.');
      }

      final session = CashSession.fromMap(sessionMaps.first);

      final salesResult = await transaction.rawQuery(
        '''
        SELECT
          COALESCE(SUM(total_cents), 0) AS total_sales_cents
        FROM sales
        WHERE cash_session_id = ?
          AND status = 'completed'
        ''',
        [cashSessionId],
      );

      final totalSalesCents = salesResult.first['total_sales_cents'] as int;

      final expectedAmountCents = session.openingAmountCents + totalSalesCents;

      final differenceCents = closingAmountCents - expectedAmountCents;

      final closedAt = DateTime.now();

      final updatedRows = await transaction.update(
        'cash_sessions',
        {
          'closing_amount_cents': closingAmountCents,
          'expected_amount_cents': expectedAmountCents,
          'difference_cents': differenceCents,
          'closed_at': closedAt.toIso8601String(),
          'status': 'closed',
        },
        where: 'id = ? AND status = ?',
        whereArgs: [cashSessionId, 'open'],
      );

      if (updatedRows != 1) {
        throw StateError('No se pudo cerrar la caja.');
      }

      return session.copyWith(
        closingAmountCents: closingAmountCents,
        expectedAmountCents: expectedAmountCents,
        differenceCents: differenceCents,
        closedAt: closedAt,
        status: 'closed',
      );
    });
  }
}
