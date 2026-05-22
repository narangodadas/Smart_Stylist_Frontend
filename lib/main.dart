import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

// Import your services
import 'core/services/api_key_service.dart';
import 'core/services/local_auth_service.dart';
import 'core/models/local_user.dart';

// Import your screens
import 'features/auth/screens/login_screen.dart';
import 'features/home/screens/home_screen.dart';
import 'features/onboarding/onboarding_gate.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Initialize local auth (restores session if present)
    await LocalAuthService().initialize();
    debugPrint('✅ Local auth initialized successfully');

    // Load environment variables with error handling
    try {
      await dotenv.load(fileName: "assets/.env");
      debugPrint('✅ Environment variables loaded successfully');
    } catch (e) {
      debugPrint('⚠️ Could not load .env file: $e');
      debugPrint('⚠️ Please create a .env file in the project root with your API keys');
      debugPrint('⚠️ API-dependent features will not work until .env is created');
    }

    // Initialize API keys (will handle missing keys gracefully)
    await ApiKeyService().initializeKeys();
    debugPrint('✅ API keys initialized securely');

  } catch (e) {
    debugPrint('❌ Fatal error during initialization: $e');
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SmartStylist',
      theme: ThemeData(
        primarySwatch: Colors.teal,
        fontFamily: 'Poppins',
        appBarTheme: const AppBarTheme(
          elevation: 0,
          centerTitle: true,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          filled: true,
          fillColor: Colors.grey.shade50,
        ),
      ),
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  final LocalAuthService _authService = LocalAuthService();
  late Future<LocalUser?> _initialUser;

  @override
  void initState() {
    super.initState();
    _initialUser = Future.value(_authService.getCurrentUser());
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<LocalUser?>(
      future: _initialUser,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done) {
          return StreamBuilder<LocalUser?>(
            stream: _authService.authStateChanges(),
            initialData: snapshot.data,
            builder: (context, streamSnapshot) {
              final user = streamSnapshot.data;

              if (user != null) {
                debugPrint('✅ User logged in: ${user.email} (UID: ${user.uid})');
                return OnboardingGate(user: user);
              }

              debugPrint('ℹ️ No user logged in');
              return const LoginScreen();
            },
          );
        }

        return const Scaffold(
          body: Center(
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.teal),
            ),
          ),
        );
      },
    );
  }
}