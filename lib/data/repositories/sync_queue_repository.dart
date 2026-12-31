import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../local/app_database.dart';

class SyncDeadLetterItem {
  const SyncDeadLetterItem({
    required this.id,
    required this.type,
    required this.payload,
    required this.createdAt,
    required this.failedAt,
    required this.retries,
    required this.lastError,
  });

  final String id;
  final String type;
  final Map<String, dynamic> payload;
  final String createdAt;
  final String failedAt;
  final int retries;
  final String lastError;

  factory SyncDeadLetterItem.fromMap(Map<String, Object?> map) {
    final String rawPayload = map['payload'] as String? ?? '{}';
    return SyncDeadLetterItem(
      id: map['id'] as String? ?? '',
      type: map['type'] as String? ?? '',
      payload: json.decode(rawPayload) as Map<String, dynamic>,
      createdAt: map['created_at'] as String? ?? '',
      failedAt: map['failed_at'] as String? ?? '',
      retries: (map['retries'] as num?)?.toInt() ?? 0,
      lastError: map['last_error'] as String? ?? '',
    );
  }
}

class SyncQueueItem {
  const SyncQueueItem({
    required this.id,
    required this.type,
    required this.payload,
    required this.createdAt,
    required this.retries,
  });

  final String id;
  final String type;
  final Map<String, dynamic> payload;
  final String createdAt;
  final int retries;

  factory SyncQueueItem.fromMap(Map<String, Object?> map) {
    final String rawPayload = map['payload'] as String? ?? '{}';
    return SyncQueueItem(
      id: map['id'] as String? ?? '',
      type: map['type'] as String? ?? '',
      payload: json.decode(rawPayload) as Map<String, dynamic>,
      createdAt: map['created_at'] as String? ?? '',
      retries: (map['retries'] as num?)?.toInt() ?? 0,
    );
  }
}

class SyncQueueRepository {
  SyncQueueRepository(this._database);

  final AppDatabase _database;
  final Uuid _uuid = const Uuid();

  Future<void> enqueue({required String type, required Map<String, dynamic> payload}) async {
    final DateTime now = DateTime.now().toUtc();
    await _database.db.insert(
      'sync_queue',
      <String, Object?>{
        'id': _uuid.v4(),
        'type': type,
        'payload': json.encode(payload),
        'created_at': now.toIso8601String(),
        'retries': 0,
      },
    );
  }

  Future<List<SyncQueueItem>> pending({int limit = 50}) async {
    final List<Map<String, Object?>> rows = await _database.db.query(
      'sync_queue',
      orderBy: 'created_at ASC',
      limit: limit,
    );
    return rows.map(SyncQueueItem.fromMap).toList(growable: false);
  }

  Future<void> removeById(String id) async {
    await _database.db.delete('sync_queue', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  Future<void> incrementRetry(String id) async {
    await _database.db.rawUpdate('UPDATE sync_queue SET retries = retries + 1 WHERE id = ?', <Object?>[id]);
  }

  /// Moves a repeatedly-failing outbox item into `sync_dead_letter` inside a
  /// transaction so unsynced user data is never silently discarded.
  Future<void> moveToDeadLetter(SyncQueueItem item, String lastError) async {
    final String nowIso = DateTime.now().toUtc().toIso8601String();
    await _database.db.transaction((Transaction txn) async {
      await txn.insert(
        'sync_dead_letter',
        <String, Object?>{
          'id': item.id,
          'type': item.type,
          'payload': json.encode(item.payload),
          'created_at': item.createdAt,
          'failed_at': nowIso,
          'retries': item.retries,
          'last_error': lastError.length > 500 ? lastError.substring(0, 500) : lastError,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.delete('sync_queue', where: 'id = ?', whereArgs: <Object?>[item.id]);
    });
  }

  Future<List<SyncDeadLetterItem>> deadLetterItems({int limit = 100}) async {
    final List<Map<String, Object?>> rows = await _database.db.query(
      'sync_dead_letter',
      orderBy: 'failed_at DESC',
      limit: limit,
    );
    return rows.map(SyncDeadLetterItem.fromMap).toList(growable: false);
  }

  /// Moves a dead-letter item back into `sync_queue` with `retries = 0` so the
  /// next sync flush retries it.
  Future<void> requeueDeadLetter(String id) async {
    await _database.db.transaction((Transaction txn) async {
      final List<Map<String, Object?>> rows = await txn.query(
        'sync_dead_letter',
        where: 'id = ?',
        whereArgs: <Object?>[id],
        limit: 1,
      );
      if (rows.isEmpty) return;
      final Map<String, Object?> row = rows.first;
      await txn.insert(
        'sync_queue',
        <String, Object?>{
          'id': row['id'],
          'type': row['type'],
          'payload': row['payload'],
          'created_at': row['created_at'],
          'retries': 0,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.delete('sync_dead_letter', where: 'id = ?', whereArgs: <Object?>[id]);
    });
  }

  Future<void> removeDeadLetter(String id) async {
    await _database.db.delete('sync_dead_letter', where: 'id = ?', whereArgs: <Object?>[id]);
  }
}
