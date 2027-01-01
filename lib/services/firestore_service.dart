import 'package:cloud_firestore/cloud_firestore.dart';
import 'auth_service.dart';
import 'report_store.dart';

typedef CloudReport = QueryDocumentSnapshot<Map<String, dynamic>>;

class FirestoreService {
  final db = ReportStore();
  FirebaseFirestore get store => FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get reports =>
      store.collection('issue_reports');

  Future<void> sync(String uid) async {
    for (final row in await db.reports(uid)) {
      if (row['synced'] != 0 || row['deleted'] == 1) continue;
      if (!AuthService.ready || AuthService.uid != uid) {
        throw StateError('Sign in again before syncing.');
      }
      await reports
          .doc(row['id'])
          .set({
            'userId': uid,
            'routeNumber': row['routeNumber'],
            'description': row['description'],
            'resolved': false,
            'createdAt': FieldValue.serverTimestamp(),
          })
          .timeout(const Duration(seconds: 15));
      await db.saveReport({...row, 'synced': 1});
    }
  }

  Future<List<CloudReport>> load(String uid, bool admin) async {
    final current = admin ? reports : reports.where('userId', isEqualTo: uid);
    final legacy = admin
        ? store.collectionGroup('reports')
        : store.collection('users').doc(uid).collection('reports');
    const server = GetOptions(source: Source.server);
    final results = await Future.wait([
      current.get(server),
      legacy.get(server),
    ]);
    return [for (final result in results) ...result.docs];
  }

  Future<void> manage(CloudReport report, {required bool delete}) async {
    final profile = await store
        .collection('users')
        .doc(AuthService.uid)
        .get(const GetOptions(source: Source.server));
    if (profile.data()?['role'] != 'admin') {
      throw StateError('Admin access required');
    }
    if (delete) {
      await report.reference.delete();
    } else {
      await report.reference.update({
        'resolved': report.data()['resolved'] != true,
      });
    }
  }
}
