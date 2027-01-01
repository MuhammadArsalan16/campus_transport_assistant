import 'package:provider/provider.dart';
import '../providers/transport_provider.dart';
import 'dart:io';
import '../widgets/status_note.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import '../services/auth_service.dart';
import '../services/report_store.dart';
import 'package:flutter/foundation.dart';
import '../services/firestore_service.dart';
import 'native_features_screen.dart';

class IssueReportsScreen extends StatefulWidget {
  const IssueReportsScreen({super.key});
  @override
  State<IssueReportsScreen> createState() => _ReportsState();
}

class _ReportsState extends State<IssueReportsScreen> {
  final uid = AuthService.uid;
  final db = ReportStore();
  final cloud = FirestoreService();
  Future<List<CloudReport>>? feed;
  bool? admin;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!AuthService.ready) return;
    final access = context.watch<TransportProvider>().isAdmin;
    if (access != admin) {
      admin = access;
      feed = cloud.load(uid, access);
    }
  }

  List<Report> rows = [];
  bool busy = true;
  String message = '';

  @override
  void initState() {
    super.initState();
    run(null, false);
  }

  Future<void> run([
    Future<void> Function()? action,
    bool refresh = true,
  ]) async {
    setState(() {
      busy = true;
      message = '';
    });
    try {
      await action?.call();
    } on FirebaseException catch (e) {
      message = switch (e.code) {
        'permission-denied' => 'Access denied. Check the signed-in account.',
        'not-found' => 'Cloud record missing. Refresh and retry.',
        'unavailable' =>
          'Offline. Changes remain pending. Retry when connected.',
        _ => 'Cloud error (${e.code}). Retry sync.',
      };
    } catch (e) {
      message = 'Operation failed. Check storage and connection, then retry.';
    } finally {
      try {
        rows = await db.reports(uid);
      } catch (_) {
        message = 'Cannot read local reports.';
      }
      if (mounted) {
        setState(() {
          if (admin != null && refresh) {
            feed = cloud.load(uid, admin!);
          }
          busy = false;
        });
      }
    }
  }

  Future<void> sync() async {
    if (!AuthService.ready) {
      setState(
        () => message = 'Cloud unavailable. Local reports stay on this device.',
      );
      return;
    }
    await run(() async {
      await cloud.sync(uid);
      message = 'Cloud sync complete.';
    });
  }

  Future<void> edit([Report? row]) async {
    final key = GlobalKey<FormState>();
    String route = row?['routeNumber'] ?? '',
        description = row?['description'] ?? '';
    String? photo;
    final save = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => AlertDialog(
          title: Text(row == null ? 'New issue' : 'Edit issue'),
          content: SingleChildScrollView(
            child: Form(
              key: key,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    initialValue: route,
                    maxLength: 32,
                    decoration: const InputDecoration(
                      labelText: 'Route number',
                    ),
                    validator: (v) =>
                        v!.trim().isEmpty ? 'Enter a route' : null,
                    onChanged: (v) => route = v.trim(),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    initialValue: description,
                    maxLength: 1000,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Description'),
                    validator: (v) =>
                        v!.trim().isEmpty ? 'Describe the issue' : null,
                    onChanged: (v) => description = v.trim(),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.add_a_photo_outlined),
                    label: Text(
                      photo != null
                          ? 'Photo selected'
                          : row?['imageUrl'] != null ||
                                row?['localImagePath'] != null
                          ? 'Replace photo'
                          : 'Attach photo',
                    ),
                    onPressed: () async {
                      final path = await Navigator.push<String>(
                        ctx,
                        MaterialPageRoute(
                          builder: (_) => const NativeFeaturesScreen(),
                        ),
                      );
                      if (ctx.mounted && path != null) {
                        update(() => photo = path);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (key.currentState!.validate()) Navigator.pop(ctx, true);
              },
              child: Text(AuthService.ready ? 'Submit' : 'Save locally'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || save != true) return;
    await run(() async {
      final id = row?['id'] ?? const Uuid().v4();
      var path = row?['localImagePath'];
      if (kIsWeb && photo != null) {
        path = photo;
      } else if (photo != null) {
        final folder = await getApplicationDocumentsDirectory();
        path = '${folder.path}/${const Uuid().v4()}.jpg';
        await File(photo!).copy(path);
      }
      await db.saveReport({
        'id': id,
        'userId': uid,
        'description': description,
        'routeNumber': route,
        'localImagePath': path,
        'imageUrl': photo == null ? (row?['imageUrl']) : null,
        'synced': 0,
      });
      if (AuthService.ready) await cloud.sync(uid);
    });
  }

  Future<void> remove({Report? draft, CloudReport? report}) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete report?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (yes == true && mounted) {
      await run(() async {
        if (draft != null && draft['synced'] == 0) {
          await db.remove(uid, draft['id']);
        } else if (report != null && admin == true) {
          await cloud.manage(report, delete: true);
        }
      });
    }
  }

  Widget _reportCard(CloudReport report) {
    final data = report.data();
    final resolved = data['resolved'] == true;
    final local = rows
        .where((r) => r['id'] == report.id && data['userId'] == uid)
        .firstOrNull;
    return Card(
      child: Column(
        children: [
          ListTile(
            title: Text(
              "Route ${data['routeNumber']} • ${resolved ? 'Resolved' : 'Open'}",
            ),
            subtitle: Text(data['description'].toString()),
          ),
          if (local != null && local['localImagePath'] != null) preview(local),
          if (admin == true)
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: busy
                      ? null
                      : () => run(() => cloud.manage(report, delete: false)),
                  child: Text(resolved ? 'Reopen' : 'Resolve'),
                ),
                IconButton(
                  tooltip: 'Delete report',
                  onPressed: busy ? null : () => remove(report: report),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget preview(Report r) {
    Widget remote() => r['imageUrl'] == null
        ? const Text('Photo unavailable')
        : Image.network(
            r['imageUrl'],
            cacheWidth: 640,
            height: 160,
            errorBuilder: (_, _, _) => const Text('Photo unavailable offline'),
          );
    if (kIsWeb && r['localImagePath'] != null) {
      return Image.network(
        r['localImagePath'],
        height: 160,
        errorBuilder: (_, _, _) => remote(),
      );
    }
    return r['localImagePath'] == null
        ? remote()
        : Image.file(
            File(r['localImagePath']),
            height: 160,
            cacheWidth: 640,
            errorBuilder: (_, _, _) => remote(),
          );
  }

  @override
  Widget build(BuildContext context) {
    final visible = rows
        .where((r) => r['deleted'] == 0 && r['synced'] == 0)
        .toList();
    final pending = visible.length;
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Issue reports'),
          actions: [
            IconButton(
              onPressed: busy ? null : () => run(),
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh reports',
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: busy ? null : () => edit(),
          icon: const Icon(Icons.add),
          label: const Text('New issue'),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 100),
          children: [
            Card(
              color: const Color(0xffe0f2f1),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AuthService.ready ? 'Offline storage' : 'Local mode',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      kIsWeb
                          ? '$pending pending • Browser tab only'
                          : '$pending pending  •  SQLite on this device',
                    ),
                    const SizedBox(height: 8),
                    Text(
                      kIsWeb
                          ? (AuthService.ready
                                ? 'Sync text before closing this tab. Photos are temporary.'
                                : 'Firebase unavailable. Refreshing clears these reports.')
                          : AuthService.ready
                          ? 'Sync sends report text and retrieves changes. Photos stay on this device.'
                          : 'Firebase unavailable. Reports and photos stay on this device.',
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: busy ? null : sync,
                      icon: const Icon(Icons.cloud_upload_outlined),
                      label: const Text('Sync to Cloud'),
                    ),
                    if (busy) const LinearProgressIndicator(),
                    StatusNote(message),
                  ],
                ),
              ),
            ),
            if (feed != null)
              FutureBuilder<List<CloudReport>>(
                key: ValueKey(admin),
                future: feed,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Text(
                      'Cannot load reports. Check your connection and refresh.',
                    );
                  }
                  if (!snapshot.hasData) return const LinearProgressIndicator();
                  if (snapshot.data!.isEmpty && visible.isEmpty) {
                    return const Text('No reports yet.');
                  }
                  return Column(
                    children: [
                      for (final report in snapshot.data!) _reportCard(report),
                    ],
                  );
                },
              ),
            if (!busy && visible.isEmpty && feed == null)
              const Padding(
                padding: EdgeInsets.all(30),
                child: Center(
                  child: Text('No reports yet. Tap New issue to begin.'),
                ),
              ),
            for (final r in visible)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Route ${r['routeNumber']}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(r['description']),
                      if (r['localImagePath'] != null || r['imageUrl'] != null)
                        preview(r),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              r['synced'] == 1 ? 'Synced' : 'Saved locally',
                            ),
                          ),
                          IconButton(
                            tooltip: 'Edit',
                            onPressed: busy ? null : () => edit(r),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            tooltip: 'Delete',
                            onPressed: busy ? null : () => remove(draft: r),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
