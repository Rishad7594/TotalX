import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/services/firebase_initializer.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/user_repository.dart';
import 'presentation/providers/auth_provider.dart';
import 'presentation/providers/user_provider.dart';
import 'presentation/screens/home_screen.dart';
import 'presentation/screens/login_screen.dart';
import 'presentation/screens/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseInitializer.initialize();

  final authRepository = FirebaseInitializer.isInitialized
      ? FirebaseAuthRepository()
      : LocalDemoAuthRepository();

  final userRepository = LocalStorageUserRepository();

  runApp(
    TotalXApp(
      authRepository: authRepository,
      userRepository: userRepository,
    ),
  );
}

/// Root application widget configuring Provider dependencies and auth routing.
class TotalXApp extends StatelessWidget {
  const TotalXApp({
    super.key,
    required this.authRepository,
    required this.userRepository,
    this.showSplash = true,
  });

  final AuthRepository authRepository;
  final UserRepository userRepository;
  final bool showSplash;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(authRepository: authRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => UserProvider(userRepository: userRepository),
        ),
      ],
      child: MaterialApp(
        title: 'Total-X',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: showSplash ? const _SplashGate() : const _AuthGate(),
      ),
    );
  }
}

class _SplashGate extends StatefulWidget {
  const _SplashGate();

  @override
  State<_SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<_SplashGate> {
  bool _showSplash = true;

  @override
  Widget build(BuildContext context) {
    if (_showSplash) {
      return SplashScreen(
        onFinished: () {
          if (mounted) {
            setState(() => _showSplash = false);
          }
        },
      );
    }
    return const _AuthGate();
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final isAuthenticated =
        context.select<AuthProvider, bool>((p) => p.isAuthenticated);
    return isAuthenticated ? const HomeScreen() : const LoginScreen();
  }
}
