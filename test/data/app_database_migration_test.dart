import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:sakshi_vani/data/local/app_database.dart';
import 'package:sakshi_vani/data/repositories/sync_queue_repository.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('sakshivani_db_audit_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('SQLite v1 -> v2 upgrade preserves existing rows and creates v2 tables', () async {
    final String dbPath = p.join(tempDir.path, 'migrate.db');

    // 1. Seed a real v1 database file.
    final Database v1 = await databaseFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (Database db, int version) async {
          await db.execute('''
            CREATE TABLE prayer_logs (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              date_iso TEXT NOT NULL,
              count INTEGER NOT NULL DEFAULT 0,
              notes TEXT NOT NULL DEFAULT '',
              synced INTEGER NOT NULL DEFAULT 0,
              updated_at TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE reflections (
              id TEXT PRIMARY KEY,
              text TEXT NOT NULL,
              verse TEXT NOT NULL,
              date_iso TEXT NOT NULL,
              is_private INTEGER NOT NULL DEFAULT 1,
              synced INTEGER NOT NULL DEFAULT 0,
              updated_at TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE sync_queue (
              id TEXT PRIMARY KEY,
              type TEXT NOT NULL,
              payload TEXT NOT NULL,
              created_at TEXT NOT NULL,
              retries INTEGER NOT NULL DEFAULT 0
            )
          ''');
          await db.execute('''
            CREATE TABLE favorites (
              id TEXT PRIMARY KEY,
              item_type TEXT NOT NULL,
              item_ref TEXT NOT NULL,
              created_at TEXT NOT NULL
            )
          ''');
        },
      ),
    );

    await v1.insert('prayer_logs', <String, Object?>{
      'date_iso': '2026-12-30',
      'count': 2,
      'notes': 'Morning prayer',
      'synced': 0,
      'updated_at': '2026-12-30T07:00:00Z',
    });
    await v1.insert('reflections', <String, Object?>{
      'id': 'ref-1',
      'text': 'The Lord is my shepherd',
      'verse': 'Psalm 23:1',
      'date_iso': '2026-12-30',
      'is_private': 1,
      'synced': 0,
      'updated_at': '2026-12-30T07:05:00Z',
    });
    await v1.insert('favorites', <String, Object?>{
      'id': 'fav-1',
      'item_type': 'song',
      'item_ref': 'sakshivani:12',
      'created_at': '2026-12-30T07:10:00Z',
    });
    await v1.insert('sync_queue', <String, Object?>{
      'id': 'sq-1',
      'type': 'reflection_upsert',
      'payload': '{"id":"ref-1"}',
      'created_at': '2026-12-30T07:05:00Z',
      'retries': 1,
    });
    await v1.close();

    // 2. Re-open at version 3 using AppDatabase's exact production upgrade path.
    final Database v3 = await databaseFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 3,
        onUpgrade: (Database db, int oldVersion, int newVersion) =>
            AppDatabase.upgradeSchemaForTest(db, oldVersion, newVersion),
      ),
    );
    try {
      // 3. All v1 rows must survive untouched.
      expect((await v3.query('prayer_logs')).single['notes'], 'Morning prayer');
      expect((await v3.query('reflections')).single['verse'], 'Psalm 23:1');
      expect((await v3.query('favorites')).single['item_ref'], 'sakshivani:12');
      expect((await v3.query('sync_queue')).single['retries'], 1);

      // 4. Both v2 and v3 tables must exist and accept inserts.
      await v3.insert('active_plan', <String, Object?>{
        'id': 1,
        'plan_key': 'psalms_30',
        'start_iso': '2026-12-31',
      });
      await v3.insert('plan_completions', <String, Object?>{
        'plan_key': 'psalms_30',
        'day_index': 0,
        'done_iso': '2026-12-31',
      });
      await v3.insert('sync_dead_letter', <String, Object?>{
        'id': 'dl-1',
        'type': 'reflection_upsert',
        'payload': '{"id":"ref-1"}',
        'created_at': '2026-12-30T07:05:00Z',
        'failed_at': '2026-12-31T07:05:00Z',
        'retries': 5,
        'last_error': 'timeout',
      });

      // 5. wipeUserData() must clear all 7 per-user tables cleanly.
      final AppDatabase wrapped = AppDatabase.forTest(v3);
      await wrapped.wipeUserData();
      for (final String table in <String>[
        'prayer_logs',
        'reflections',
        'favorites',
        'sync_queue',
        'sync_dead_letter',
        'active_plan',
        'plan_completions',
      ]) {
        expect(await v3.query(table), isEmpty, reason: 'Expected $table to be wiped');
      }
    } finally {
      await v3.close();
    }
  });

  test('SyncQueueRepository orders FIFO, limits pending, increments retry, and deletes', () async {
    final Database db = await databaseFactory.openDatabase(inMemoryDatabasePath);
    await AppDatabase.createSchemaForTest(db);
    final SyncQueueRepository repo = SyncQueueRepository(AppDatabase.forTest(db));

    await repo.enqueue(type: 'prayer_log_upsert', payload: <String, dynamic>{'n': 1});
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await repo.enqueue(type: 'reflection_upsert', payload: <String, dynamic>{'n': 2});
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await repo.enqueue(type: 'favorite_upsert', payload: <String, dynamic>{'n': 3});

    final List<SyncQueueItem> firstTwo = await repo.pending(limit: 2);
    expect(firstTwo.map((SyncQueueItem e) => e.payload['n']).toList(), <int>[1, 2]);

    await repo.incrementRetry(firstTwo.first.id);
    await repo.incrementRetry(firstTwo.first.id);
    final List<SyncQueueItem> afterRetry = await repo.pending(limit: 1);
    expect(afterRetry.single.retries, 2);

    await repo.removeById(firstTwo.first.id);
    final List<SyncQueueItem> remaining = await repo.pending(limit: 10);
    expect(remaining.map((SyncQueueItem e) => e.payload['n']).toList(), <int>[2, 3]);

    // Dead-letter round-trip: move -> list -> requeue -> remove
    await repo.moveToDeadLetter(remaining.first, 'timeout');
    expect((await repo.pending(limit: 10)).map((SyncQueueItem e) => e.payload['n']).toList(), <int>[3]);
    final List<SyncDeadLetterItem> dead = await repo.deadLetterItems();
    expect(dead.length, 1);
    expect(dead.single.lastError, 'timeout');

    await repo.requeueDeadLetter(dead.single.id);
    expect(await repo.deadLetterItems(), isEmpty);
    final List<SyncQueueItem> requeued = await repo.pending(limit: 10);
    expect(requeued.length, 2);
    expect(requeued.first.retries, 0);

    await repo.moveToDeadLetter(requeued.first, 'bad_payload');
    await repo.removeDeadLetter(requeued.first.id);
    expect(await repo.deadLetterItems(), isEmpty);

    await db.close();
  });
}
