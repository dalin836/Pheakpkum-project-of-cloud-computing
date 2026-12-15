import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/constants/app_constants.dart';
import '../features/levels/domain/game_level.dart';
import '../features/levels/presentation/levels_screen.dart';
import '../providers/auth_provider.dart';
import '../providers/game_provider.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/loading/loading_screen.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/splash/splash_screen.dart';

class MatchingWordsApp extends StatelessWidget {
  const MatchingWordsApp({this.levelLoader, super.key});

  final Future<List<GameLevel>> Function()? levelLoader;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => GameProvider()),
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme(),
        initialRoute: RouteNames.splash,
        routes: {
          RouteNames.splash: (context) => const SplashScreen(),
          RouteNames.loading: (context) => const LoadingScreen(),
          RouteNames.onboarding: (context) => const OnboardingScreen(),
          RouteNames.login: (context) => const LoginScreen(),
          RouteNames.register: (context) => const RegisterScreen(),
          RouteNames.home: (context) => const HomeScreen(),
          RouteNames.levels: (context) =>
              LevelsScreen(levelLoader: levelLoader),
        },
        onGenerateRoute: (settings) {
          return MaterialPageRoute(builder: (context) => const SplashScreen());
        },
      ),
    );
  }
}
