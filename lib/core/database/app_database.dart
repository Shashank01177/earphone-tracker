import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

part 'app_database.g.dart';

class Sessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get startTime => text()();
  TextColumn get endTime => text().nullable()();
  TextColumn get deviceName => text().withDefault(const Constant('Unknown'))();
  RealColumn get avgVolume => real().withDefault(const Constant(0))();
  RealColumn get peakVolume => real().withDefault(const Constant(0))();
  RealColumn get durationMinutes => real().withDefault(const Constant(0))();
}

class VolumeEvents extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get sessionId => integer().references(Sessions, #id)();
  TextColumn get timestamp => text()();
  RealColumn get volumePercent => real()();
}

@DriftDatabase(tables: [Sessions, VolumeEvents])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  static QueryExecutor _openConnection() => driftDatabase(name: 'earphone_tracker');

  Future<int> startSession(String deviceName) =>
      into(sessions).insert(SessionsCompanion.insert(
        startTime: DateTime.now().toIso8601String(),
        deviceName: Value(deviceName),
      ));

  Future<void> endSession(int id, double avg, double peak, double durationMin) =>
      (update(sessions)..where((s) => s.id.equals(id))).write(SessionsCompanion(
        endTime: Value(DateTime.now().toIso8601String()),
        avgVolume: Value(avg),
        peakVolume: Value(peak),
        durationMinutes: Value(durationMin),
      ));

  Future<void> addVolumeEvent(int sessionId, double volume) =>
      into(volumeEvents).insert(VolumeEventsCompanion.insert(
        sessionId: sessionId,
        timestamp: DateTime.now().toIso8601String(),
        volumePercent: volume,
      ));

  Future<List<Session>> getAllSessions({int limit = 100}) =>
      (select(sessions)
            ..where((s) => s.endTime.isNotNull())
            ..orderBy([(s) => OrderingTerm.desc(s.startTime)])
            ..limit(limit))
          .get();

  Future<Map<String, dynamic>> getTodayStats() async {
    final today = DateTime.now();
    final prefix = '${today.year}-${today.month.toString().padLeft(2,'0')}-${today.day.toString().padLeft(2,'0')}';
    final rows = await (select(sessions)
          ..where((s) => s.startTime.like('$prefix%') & s.endTime.isNotNull()))
        .get();
    final totalMin = rows.fold<double>(0, (s, r) => s + r.durationMinutes);
    final vols = rows.map((r) => r.avgVolume).where((v) => v > 0).toList();
    final peaks = rows.map((r) => r.peakVolume).toList();
    return {
      'total_minutes': totalMin,
      'session_count': rows.length,
      'avg_volume': vols.isEmpty ? 0.0 : vols.reduce((a, b) => a + b) / vols.length,
      'peak_volume': peaks.isEmpty ? 0.0 : peaks.reduce((a, b) => a > b ? a : b),
    };
  }

  Future<List<Map<String, dynamic>>> getWeeklyData() async {
    final now = DateTime.now();
    final result = <Map<String, dynamic>>[];
    for (int i = 6; i >= 0; i--) {
      final d = now.subtract(Duration(days: i));
      final prefix = '${d.year}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
      final rows = await (select(sessions)
            ..where((s) => s.startTime.like('$prefix%') & s.endTime.isNotNull()))
          .get();
      final totalMin = rows.fold<double>(0, (s, r) => s + r.durationMinutes);
      final vols = rows.map((r) => r.avgVolume).where((v) => v > 0).toList();
      const days = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];
      result.add({
        'date': prefix,
        'label': days[d.weekday - 1],
        'total_minutes': totalMin,
        'avg_vol': vols.isEmpty ? 0.0 : vols.reduce((a, b) => a + b) / vols.length,
        'session_count': rows.length,
      });
    }
    return result;
  }
}

final appDatabaseProvider = Provider<AppDatabase>((ref) => throw UnimplementedError());
