import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:campus_transport_assistant/services/database_helper.dart';
import 'package:campus_transport_assistant/providers/transport_provider.dart';
import 'package:campus_transport_assistant/theme/app_theme.dart';
import 'package:campus_transport_assistant/screens/home_screen.dart';
import 'package:campus_transport_assistant/screens/login_screen.dart';
import 'package:campus_transport_assistant/screens/native_features_screen.dart';
import 'package:campus_transport_assistant/screens/issue_reports_screen.dart';

class PreviewTransport extends TransportProvider {
  @override
  LoadStatus get apiStatus => LoadStatus.error;
  @override
  String get apiErrorMessage =>
      "Weather unavailable offline. Check your connection and retry.";
  @override
  Future<void> initializeApp() async {}
}

void main() {
  testWidgets('Render assignment screens and exercise offline CRUD', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(720, 1050);
    final provider = PreviewTransport();
    await t
        .runAsync(() async {
          final fonts =
              '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
          for (final font in ['Roboto', 'MaterialIcons']) {
            final file = File(
              '$fonts/${font == 'Roboto' ? 'Roboto-Regular.ttf' : 'MaterialIcons-Regular.otf'}',
            );
            await (FontLoader(font)..addFont(
                  Future.value(ByteData.sublistView(file.readAsBytesSync())),
                ))
                .load();
          }
          final db = await databaseFactoryFfiNoIsolate.openDatabase(
            inMemoryDatabasePath,
            options: OpenDatabaseOptions(
              version: 2,
              onCreate: (db, v) => DatabaseHelper.instance.createSchema(db, v),
            ),
          );
          DatabaseHelper.useTestDatabase(db);
          await provider.loadRoutesFromDb();
        })
        .then((_) {
          expect(t.takeException(), isNull);
        });
    final key = GlobalKey();
    Future<void> capture(String name) async {
      await t.runAsync(() async {
        final image =
            await (key.currentContext!.findRenderObject()
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: 2.0);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File(
          'screenshots/a3/$name.png',
        ).writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    Future<void> show(Widget screen) async {
      await t.pumpWidget(
        RepaintBoundary(
          key: key,
          child: ChangeNotifierProvider<TransportProvider>.value(
            value: provider,
            child: MaterialApp(
              key: UniqueKey(),
              debugShowCheckedModeBanner: false,
              theme: AppTheme.lightTheme,
              home: screen,
            ),
          ),
        ),
      );
      if (screen is IssueReportsScreen &&
          find.byType(LinearProgressIndicator).evaluate().isNotEmpty) {
        await capture("loading");
      }
      await t.pumpAndSettle();
    }

    await show(const HomeScreen());
    await capture('home');
    await show(const NativeFeaturesScreen());
    await capture('native');
    await show(const LoginScreen());
    await capture('login');
    await t.tap(find.text("Log in"));
    await t.pumpAndSettle();
    expect(find.text("Enter a valid email"), findsOneWidget);
    await capture("validation");
    await show(const RegisterScreen());
    await capture('register');
    await show(const IssueReportsScreen());
    Future<void> tap(String label) async {
      await t.tap(find.text(label));
      await t.pumpAndSettle();
    }

    await tap('New issue');
    await t.enterText(find.byType(TextFormField).first, 'R-02');
    await t.enterText(
      find.byType(TextFormField).last,
      'The bus arrived late at Kalabagh Mor.',
    );
    await t.pumpAndSettle();
    await capture('crud');
    await tap('Save locally');
    await t.tap(find.byTooltip('Edit'));
    await t.pumpAndSettle();
    await t.enterText(
      find.byType(TextFormField).last,
      'The bus arrived 10 minutes late at Kalabagh Mor.',
    );
    await tap('Save locally');
    await tap('Sync to Cloud');
    await capture('sync');
    expect(find.textContaining('10 minutes'), findsOneWidget);
    await t.tap(find.byTooltip('Delete'));
    await t.pumpAndSettle();
    await tap('Delete');
    expect(find.textContaining('No reports yet'), findsOneWidget);
    await capture("empty");
  }, skip: !const bool.fromEnvironment("GENERATE_A3_SCREENSHOTS"));
}
