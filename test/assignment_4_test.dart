import 'package:campus_transport_assistant/screens/login_screen.dart';
import 'package:campus_transport_assistant/services/api_service.dart';
import 'package:campus_transport_assistant/services/reminders.dart';
import 'package:campus_transport_assistant/widgets/status_note.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Registration opens from login and returns without credentials', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    expect(find.byType(RegisterScreen), findsOneWidget);
    await tester.tap(find.text('Already registered? Log in'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('Status animation does not rebuild its parent on each tick', (
    tester,
  ) async {
    final previous = debugOnRebuildDirtyWidget;
    addTearDown(() => debugOnRebuildDirtyWidget = previous);
    int rebuilds = 0;
    debugOnRebuildDirtyWidget = (element, builtOnce) {
      if (element.widget is StatusNote) rebuilds++;
      previous?.call(element, builtOnce);
    };
    Widget view(String message) =>
        MaterialApp(home: Scaffold(body: StatusNote(message)));
    await tester.pumpWidget(view(''));
    await tester.pumpWidget(
      view('Check the connection or open saved advisories.'),
    );
    final count = rebuilds;
    final ticks = await tester.pumpAndSettle(const Duration(milliseconds: 16));
    expect(ticks, greaterThan(1));
    expect(count, greaterThan(0));
    expect(rebuilds - count, 0);
  });
  test('Reminder rolls past midnight at the end of a year', () {
    expect(
      Reminders.nextTime(DateTime(2026, 12, 31, 23, 59), 0, 5),
      DateTime(2027, 1, 1, 0, 5),
    );
  });
  test('A future time stays on the same day', () {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    expect(
      Reminders.nextTime(start, 7, 15),
      start.add(const Duration(hours: 7, minutes: 15)),
    );
  });
  test('Retry transient server errors only', () {
    expect(ApiService.retryable(503), isTrue);
    for (final code in [200, 400, 401, 403, 404, 429]) {
      expect(ApiService.retryable(code), isFalse);
    }
  });
  test('Invalid weather input cannot become a zero-degree reading', () {
    expect(() => ApiService.parse(''), throwsFormatException);
    expect(() => ApiService.parse('{}'), throwsFormatException);
  });
  test('Weather request is HTTPS with local time', () {
    expect(ApiService.weatherUri.scheme, 'https');
    expect(ApiService.weatherUri.queryParameters['timezone'], 'Asia/Karachi');
  });
  testWidgets(
    'Status feedback fits a narrow viewport and clears after animation',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(280, 480));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      Widget note(String text) =>
          MaterialApp(home: Scaffold(body: StatusNote(text)));
      const text = 'Check the connection or open saved advisories.';
      await tester.pumpWidget(note(text));
      expect(find.text(text), findsOneWidget);
      await tester.pumpWidget(note(''));
      await tester.pumpAndSettle();
      expect(find.text(text), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
