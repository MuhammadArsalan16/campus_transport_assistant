import "services/auth_service.dart";
import "screens/login_screen.dart";
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/transport_provider.dart';
import 'screens/home_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AuthService.initialize();
  runApp(const CampusTransportApp());
}

class CampusTransportApp extends StatelessWidget {
  const CampusTransportApp({super.key});

  @override
  Widget build(BuildContext context) {
    if (!AuthService.ready) return _session(null, const HomeScreen());
    return StreamBuilder(
      stream: AuthService.auth.authStateChanges(),
      builder: (_, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _session(
            null,
            const Scaffold(body: Center(child: CircularProgressIndicator())),
          );
        }
        final uid = snapshot.data?.uid;
        return _session(
          uid,
          uid == null ? const LoginScreen() : const HomeScreen(),
        );
      },
    );
  }

  // Reset the navigator and all user state together on account changes.
  Widget _session(String? uid, Widget home) => ChangeNotifierProvider(
    key: ValueKey(uid),
    create: (_) => TransportProvider(uid: uid),
    child: MaterialApp(
      title: 'Campus Transport Assistant',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: home,
    ),
  );
}
