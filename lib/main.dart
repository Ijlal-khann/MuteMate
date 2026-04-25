import 'package:flutter/material.dart';
import 'package:mutemate/screens/forgot_password_screen.dart';
import 'package:mutemate/screens/login_screen.dart';
import 'package:mutemate/screens/sign_up_screen.dart';
import 'package:mutemate/theme/app_theme.dart';
import 'package:mutemate/screens/dashboard_screen.dart';
import 'package:mutemate/screens/feature_lecture_screen.dart';
import 'package:mutemate/screens/feature_instructor_screen.dart';
import 'package:mutemate/screens/feature_games_screen.dart';
import 'package:mutemate/screens/feature_translator_screen.dart';
import 'package:mutemate/screens/sign_practice_screen.dart';
import 'package:mutemate/screens/sign_to_speech_screen.dart';
import 'package:mutemate/screens/quiz_screen.dart';
import 'package:mutemate/screens/shop_screen.dart';
import 'package:mutemate/screens/parent_dashboard_screen.dart';
import 'package:mutemate/screens/admin_dashboard_screen.dart';
import 'package:mutemate/screens/user_management_screen.dart';
import 'package:mutemate/screens/lesson_management_screen.dart';
import 'package:mutemate/screens/quiz_management_screen.dart';
import 'package:mutemate/screens/game_settings_screen.dart';
import 'package:mutemate/screens/gamification_screen.dart';
import 'package:mutemate/screens/content_upload_screen.dart';
import 'package:mutemate/screens/signbuddy_ai_screen.dart';
import 'package:mutemate/screens/welcome_screen.dart';
import 'package:mutemate/screens/smart_role_setup_screen.dart';
import 'package:mutemate/screens/rewards_dashboard_screen.dart';
import 'package:mutemate/screens/badges_screen.dart';
import 'package:mutemate/screens/titles_screen.dart';
import 'package:mutemate/screens/certificates_screen.dart';
import 'package:mutemate/screens/achievements_screen.dart';
import 'package:mutemate/screens/milestones_screen.dart';
import 'package:mutemate/screens/avatar_selection_screen.dart';
import 'package:mutemate/screens/avatar_gift_screen.dart';
import 'package:mutemate/screens/avatar_gallery_screen.dart';
import 'package:mutemate/screens/avatar_customizer_screen.dart';
import 'package:mutemate/screens/my_customizations_screen.dart';
import 'package:mutemate/screens/face_enrollment_screen.dart';
import 'package:mutemate/screens/face_verification_screen.dart';
import 'package:mutemate/screens/settings_screen.dart';
import 'package:mutemate/screens/level_map_screen.dart';
import 'package:mutemate/screens/sign_match_game_screen.dart';
import 'package:mutemate/screens/stellar_map_screen.dart';
import 'package:mutemate/screens/celestial_game_screen.dart';
import 'package:mutemate/screens/lecture_video_screen.dart';
import 'package:mutemate/services/app_preferences.dart';
import 'package:mutemate/services/supabase_service.dart';
import 'package:mutemate/config/supabase_config.dart';
import 'package:mutemate/utils/route_transitions.dart';
import 'package:mutemate/widgets/foxie_overlay.dart';





void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Supabase
  await SupabaseService.initialize(
    url: SupabaseConfig.supabaseUrl,
    anonKey: SupabaseConfig.supabaseAnonKey,
  );
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Define routes map first
    final routes = <String, WidgetBuilder>{
        WelcomeScreen.routeName: (_) => const WelcomeScreen(),
        SmartRoleSetupScreen.routeName: (_) => const SmartRoleSetupScreen(),
        LoginScreen.routeName: (_) => const LoginScreen(),
        SignUpScreen.routeName: (BuildContext ctx) {
          return SignUpScreen();
        },
        ForgotPasswordScreen.routeName: (_) => const ForgotPasswordScreen(),
        DashboardScreen.routeName: (BuildContext ctx) {
          // Try to get arguments from route settings
          String role = 'child';
          // Note: In onGenerateRoute, we'll handle arguments differently
          return DashboardScreen(role: role);
        },
        FeatureLectureScreen.routeName: (_) => const FeatureLectureScreen(),
        FeatureInstructorScreen.routeName: (_) => const FeatureInstructorScreen(),
        FeatureGamesScreen.routeName: (_) => const FeatureGamesScreen(),
        FeatureTranslatorScreen.routeName: (_) => const FeatureTranslatorScreen(),
        SignPracticeScreen.routeName: (_) => const SignPracticeScreen(),
        SignToSpeechScreen.routeName: (_) => const SignToSpeechScreen(),
        // QuizScreen intentionally NOT in the routes map: the routes map takes
        // priority over onGenerateRoute, which would drop the QuizArgs we use
        // to switch between alphabets and numbers quizzes. onGenerateRoute
        // below handles QuizScreen.routeName and reads the mode from args.
        ShopScreen.routeName: (_) => const ShopScreen(),
        ParentDashboardScreen.routeName: (_) => const ParentDashboardScreen(),
        AdminDashboardScreen.routeName: (_) => const AdminDashboardScreen(),
        UserManagementScreen.routeName: (_) => const UserManagementScreen(),
        LessonManagementScreen.routeName: (_) => const LessonManagementScreen(),
        QuizManagementScreen.routeName: (_) => const QuizManagementScreen(),
        GameSettingsScreen.routeName: (_) => const GameSettingsScreen(),
        GamificationScreen.routeName: (_) => const GamificationScreen(),
        ContentUploadScreen.routeName: (_) => const ContentUploadScreen(),
        SignBuddyAiScreen.routeName: (_) => const SignBuddyAiScreen(),
        RewardsDashboardScreen.routeName: (_) => const RewardsDashboardScreen(),
        BadgesScreen.routeName: (_) => const BadgesScreen(),
        TitlesScreen.routeName: (_) => const TitlesScreen(),
        CertificatesScreen.routeName: (_) => const CertificatesScreen(),
        AchievementsScreen.routeName: (_) => const AchievementsScreen(),
        MilestonesScreen.routeName: (_) => const MilestonesScreen(),
        AvatarSelectionScreen.routeName: (_) => const AvatarSelectionScreen(),
        AvatarGiftScreen.routeName: (_) => const AvatarGiftScreen(),
        AvatarGalleryScreen.routeName: (_) => const AvatarGalleryScreen(),
        AvatarCustomizerScreen.routeName: (_) => const AvatarCustomizerScreen(),
        MyCustomizationsScreen.routeName: (_) => const MyCustomizationsScreen(),
        SettingsScreen.routeName: (_) => const SettingsScreen(),
        FaceEnrollmentScreen.routeName: (_) => const FaceEnrollmentScreen(),
        FaceVerificationScreen.routeName: (_) => const FaceVerificationScreen(),
        LevelMapScreen.routeName: (_) => const LevelMapScreen(),
        SignMatchGameScreen.routeName: (_) => const SignMatchGameScreen(),
        StellarMapScreen.routeName: (_) => const StellarMapScreen(),
        CelestialGameScreen.routeName: (_) => const CelestialGameScreen(),
    };

    return MaterialApp(
      title: 'MuteMate',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const InitialRoute(),
      onGenerateRoute: (settings) {
        // Use custom transitions for specific routes
        final routeName = settings.name;
        
        // Check if route exists in routes map
        // Handle LectureVideoScreen with arguments (before routes map check)
        if (routeName == LectureVideoScreen.routeName) {
          final rawArgs = settings.arguments;
          String path = '';
          String title = 'Lecture';
          String subtitle = '';
          if (rawArgs is Map) {
            path = rawArgs['path']?.toString() ?? '';
            title = rawArgs['title']?.toString() ?? 'Lecture';
            subtitle = rawArgs['subtitle']?.toString() ?? '';
          }
          final page = LectureVideoScreen(
            assetPath: path,
            title: title,
            subtitle: subtitle,
          );
          return createRoute(
            page,
            transitionType: RouteTransitionType.slideFade,
          );
        }

        // Handle QuizScreen with quiz mode argument (alphabets vs numbers).
        // This must live OUTSIDE the `routes.containsKey` branch because
        // `/quiz` is deliberately not in the routes map - if it were, the
        // routes map would take priority over onGenerateRoute and drop the
        // QuizArgs we depend on.
        if (routeName == QuizScreen.routeName) {
          final args = settings.arguments;
          QuizMode mode = QuizMode.letters;
          if (args is QuizArgs) {
            mode = args.mode;
          }
          final page = QuizScreen(mode: mode);
          return createRoute(
            page,
            transitionType: RouteTransitionType.slideFade,
          );
        }

        if (routes.containsKey(routeName)) {
          final builder = routes[routeName]!;
          
          // Handle DashboardScreen with arguments
          if (routeName == DashboardScreen.routeName) {
            final args = settings.arguments;
            String role = 'child';
            if (args is Map && args['role'] is String) {
              role = args['role'] as String;
            }
            final page = DashboardScreen(role: role);
            return createRoute(
              page,
              transitionType: RouteTransitionType.slideFade,
            );
          }
          
          // For other routes, wrap in Builder to provide context
          final Widget page = Builder(
            builder: (ctx) => builder(ctx),
          );
          
          // Use custom transition for feature screens
          if (routeName?.startsWith('/feature') == true ||
              routeName == ShopScreen.routeName ||
              routeName == QuizScreen.routeName) {
            return createRoute(
              page,
              transitionType: RouteTransitionType.slideFade,
            );
          }
          
          // Default transition for other routes
          return createRoute(
            page,
            transitionType: RouteTransitionType.fade,
          );
        }
        
        return null;
      },
      routes: routes,
      builder: (context, child) {
        return FoxieOverlay(child: child!);
      },
    );
  }
}

// Widget to determine initial route based on first-time user status
class InitialRoute extends StatefulWidget {
  const InitialRoute({super.key});

  @override
  State<InitialRoute> createState() => _InitialRouteState();
}

class _InitialRouteState extends State<InitialRoute> {
  bool _isLoading = true;
  bool _hasSeenWelcome = false;

  @override
  void initState() {
    super.initState();
    _checkFirstLaunch();
  }

  Future<void> _checkFirstLaunch() async {
    final hasSeen = await AppPreferences.hasSeenWelcome();
    setState(() {
      _hasSeenWelcome = hasSeen;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      // Show a loading screen while checking preferences
      return Scaffold(
        backgroundColor: const Color(0xFFF0F4F8),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFD54F).withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.handshake_rounded,
                  size: 60,
                  color: Color(0xFFFFD54F),
                ),
              ),
              const SizedBox(height: 24),
              const CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF64B5F6)),
              ),
            ],
          ),
        ),
      );
    }

    // Navigate to welcome screen if first time, otherwise to login
    if (!_hasSeenWelcome) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pushReplacementNamed(context, WelcomeScreen.routeName);
      });
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pushReplacementNamed(context, LoginScreen.routeName);
      });
    }

    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
}

// Removed counter demo screen; app launches directly into LoginScreen
