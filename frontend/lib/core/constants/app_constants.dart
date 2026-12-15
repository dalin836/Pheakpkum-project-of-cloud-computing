class AppConstants {
  AppConstants._();

  static const String appName = 'ពាក់ពាក្យ';
  static const String appTagline = 'Khmer Word Puzzle';
  static const String appNameEn = 'Pheakpkum';

  static const Duration animationDuration = Duration(milliseconds: 300);
  static const Duration splashDuration = Duration(seconds: 3);
  static const Duration loadingDuration = Duration(seconds: 2);

  static const int maxSelectedTiles = 2;

  static const String khmerFontFamily = 'Noto Sans Khmer';
}

// Khmer UI Strings - matching the provided designs
class AppStrings {
  AppStrings._();

  // Splash / Loading
  static const String splashAppName = 'ភាក់ពាក្យ';
  static const String splashSubtitle = 'Khmer Word Puzzle';
  static const String loadingText = 'loading...';

  // Home
  static const String homeTitle = 'ភាក់ពាក្យ';
  static const String homeSubtitle = 'អាចល្បីទៅកាន់ក្នុងពេលរហូស...';
  static const String homePlayButton = 'លាយប្រសាស់';
  static const String homeQuickStart = 'Quick Start';
  static const String homeBrowseAll = 'Browse All Levels';

  // Levels
  static const String levelsTitle = 'ជ្រើសស្នើសម្រាប់';
  static const String levelsSubtitle = 'Pick a difficulty to start playing';
  static const String levelEasy = 'សុខលើក';
  static const String levelMedium = 'ប្រមាណក្នុងរយៈពេល';
  static const String levelHard = 'រាប់រាំង';
  static const String easySubtitle = 'ភាសាខ្មែរ • ប៉ុន្តែងបាន';
  static const String mediumSubtitle = 'ភាសាខ្មែរ • 1–4 នាទី';
  static const String hardSubtitle = 'ភាសាខ្មែរ • 5+ នាទី';

  // Game
  static const String gameHint = 'ស្វែងរក';
  static const String gameAddRows = 'បន្ថែមជួរ';
  static const String gameShuffle = 'បិទ';
  static const String gameTimeUp = 'របៀបអាប់អរណ៍!';
  static const String gameLevelComplete = 'កំពុងកំណត់!';
  static const String gameLevelCompleteSubtitle = 'Level 1 Complete! • ល្អ 9 នាក់បានខ្លួន!';
  static const String gameReplay = 'ល្បីឡើងវិញ (Replay)';
  static const String gameNext = 'លើកឡើងក្នុងក្រងរបៀប →';

  // Profile
  static const String profileTitle = 'គណនីរបស់ខ្ញុំ';
  static const String profileSettings = 'កំណត់ត្រា (Settings)';
  static const String profileSoundFx = 'សម្លេងអាក័ណ៌មូល (Sound FX)';
  static const String profileMusic = 'សម្លេងគ្រែកស៊ីលិច (Music)';
  static const String profileTrophies = 'ផលិតផល';
  static const String profileXp = 'XP ភាគាយក្នុងសាលា';

  // Bottom Nav
  static const String navHome = 'Home';
  static const String navLevel = 'Level';
  static const String navProfile = 'Profile';

  // Auth
  static const String authWelcomeBack = 'Welcome Back';
  static const String authCreateAccount = 'Create Account';
  static const String authSignIn = 'Sign In';
  static const String authSignUp = 'Register';
  static const String authUsername = 'Username';
  static const String authPassword = 'Password';
  static const String authEmail = 'Email';
  static const String authFullName = 'Full Name';
  static const String authAlreadyHave = 'Already have an account?';
  static const String authDontHave = "Don't have an account?";

  // Onboarding
  static const String onboardingWelcome = 'Welcome to ពាក់ពាក្យ';
  static const String onboardingWelcomeDesc = 'Learn Khmer words through fun matching games';
  static const String onboardingMatch = 'Match Word Pieces';
  static const String onboardingMatchDesc = 'Select two tiles that form a complete Khmer word';
  static const String onboardingProgress = 'Track Your Progress';
  static const String onboardingProgressDesc = 'Earn stars, XP, and climb the leaderboard';
  static const String onboardingNext = 'Next';
  static const String onboardingGetStarted = 'Get Started';

  // Level Complete
  static const String levelCompleteTitle = 'កំណត់បានខ្លួន!';
  static const String levelCompleteNext = 'Next Level';
  static const String levelCompleteBack = 'Back to Levels';
}

class RouteNames {
  RouteNames._();

  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String levels = '/levels';
  static const String game = '/game';
  static const String gameResult = '/game-result';
  static const String levelComplete = '/level-complete';
  static const String profile = '/profile';
  static const String settings = '/settings';
  static const String leaderboard = '/leaderboard';
  static const String loading = '/loading';
}
