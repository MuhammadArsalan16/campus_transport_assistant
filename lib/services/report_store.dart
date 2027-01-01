import 'package:flutter/foundation.dart';
import 'database_helper.dart';

typedef Report = Map<String, dynamic>;

class ReportStore {
  final _db = DatabaseHelper.instance;
  // Browser tabs have no SQLite database. Keep unsent edits until reload.
  static final _tabs = <String, Map<String, Report>>{};
  Map<String, Report> _tab(String uid) => _tabs.putIfAbsent(uid, () => {});

  Future<List<Report>> reports(String uid) async {
    if (kIsWeb) return _tab(uid).values.toList().reversed.toList();
    return _db.reports(uid);
  }

  Future<void> saveReport(Report row) async {
    if (kIsWeb) {
      _tab(row['userId'])[row['id']] = {'deleted': 0, ...row};
      return;
    }
    await _db.saveReport(row);
  }

  Future<void> remove(String uid, String id) async {
    if (kIsWeb) {
      _tab(uid).remove(id);
      return;
    }
    await (await _db.database).delete(
      'reports',
      where: 'id=? AND userId=?',
      whereArgs: [id, uid],
    );
  }

  Future<void> replace(String uid, List<Report> rows) async {
    if (kIsWeb) {
      _tabs[uid] = {for (final r in rows) r['id']: r};
      return;
    }
    await (await _db.database).transaction((tx) async {
      await tx.delete('reports', where: 'userId=?', whereArgs: [uid]);
      for (final r in rows) {
        await tx.insert('reports', r);
      }
    });
  }
}
