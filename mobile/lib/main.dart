import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'config.dart';
import 'core/app_state.dart';
import 'screens/home_shell.dart';
import 'widgets/common.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  runApp(ChangeNotifierProvider(create: (_) => AppState(), child: const WakafApp()));
}

class WakafApp extends StatelessWidget {
  const WakafApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: appName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: kHijau, primary: kHijau),
        scaffoldBackgroundColor: const Color(0xFFF6F8F7),
      ),
      home: const SplashGate(),
    );
  }
}

class SplashGate extends StatefulWidget {
  const SplashGate({super.key});
  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    await context.read<AppState>().init();
    if (mounted) setState(() => _ready = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_ready) return const HomeShell();
    return const Scaffold(
      backgroundColor: kHijau,
      body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.mosque, size: 84, color: Colors.white),
          SizedBox(height: 16),
          Text(appName, style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
          SizedBox(height: 6),
          Text('Wakaf untuk kemajuan pesantren', style: TextStyle(color: Colors.white70)),
          SizedBox(height: 28),
          CircularProgressIndicator(color: Colors.white),
        ]),
      ),
    );
  }
}
