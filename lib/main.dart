import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/app_state.dart';
import 'screens/login_screen.dart';
import 'screens/connection_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ChangeNotifierProvider(
      create: (context) => AppState(),
      child: const KneeApp(),
    ),
  );
}

class KneeApp extends StatelessWidget {
  const KneeApp({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final Widget homeWidget = appState.username.isNotEmpty ? const ConnectionScreen() : const LoginScreen();

    return MaterialApp(
      title: 'KneeApp',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primaryColor: const Color(0xFF4CAF50), 
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF4CAF50),
          secondary: Color(0xFFFF5722), 
          surface: Color(0xFF1D2635), 
        ),
        scaffoldBackgroundColor: const Color(0xFF1D2635),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1D2635),
        ),
        useMaterial3: true,
      ),
      home: homeWidget,
    );
  }
}