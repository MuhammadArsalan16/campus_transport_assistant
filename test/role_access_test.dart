import 'package:campus_transport_assistant/screens/home_screen.dart';
import 'package:campus_transport_assistant/models/bus_route.dart';
import 'package:campus_transport_assistant/providers/transport_provider.dart';
import 'package:campus_transport_assistant/screens/add_route_screen.dart';
import 'package:campus_transport_assistant/screens/edit_route_screen.dart';
import 'package:campus_transport_assistant/screens/route_details_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _Session extends TransportProvider {
  @override
  bool isAdmin = false;

  @override
  Future<void> initializeApp() async {}

  void changeRole(bool admin) {
    isAdmin = admin;
    notifyListeners();
  }
}

void main() {
  final route = BusRoute.fromDbMap({'id': '1'});
  test(
    'Default session rejects all route writes before accessing Firebase',
    () async {
      final session = TransportProvider();
      addTearDown(session.dispose);
      expect(session.isAdmin, isFalse);
      expect(await session.addRoute(route), isFalse);
      expect(await session.updateRoute(route), isFalse);
      expect(await session.deleteRoute(route.id), isFalse);
    },
  );

  testWidgets('Home badge and Add Route follow the active role', (
    tester,
  ) async {
    final session = _Session();
    addTearDown(session.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider<TransportProvider>.value(
        value: session,
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    expect(find.text('Student'), findsOneWidget);
    expect(find.text('Add Route'), findsNothing);
    session.changeRole(true);
    await tester.pumpAndSettle();
    expect(find.text('Admin'), findsOneWidget);
    expect(find.text('Add Route'), findsOneWidget);
  });

  testWidgets('Route controls follow promotion and demotion', (tester) async {
    final session = _Session();
    addTearDown(session.dispose);
    Future<void> show(Widget screen) => tester.pumpWidget(
      ChangeNotifierProvider<TransportProvider>.value(
        value: session,
        child: MaterialApp(home: screen),
      ),
    );
    await show(RouteDetailsScreen(route: route));
    for (final admin in [false, true, false]) {
      session.changeRole(admin);
      await tester.pump();
      for (final action in ['Edit Route', 'Delete Route']) {
        expect(find.byTooltip(action), admin ? findsOneWidget : findsNothing);
      }
    }
    for (final screen in [
      const AddRouteScreen(),
      EditRouteScreen(route: route),
    ]) {
      await show(screen);
      expect(find.text('Admin access required'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
    }
  });
}
