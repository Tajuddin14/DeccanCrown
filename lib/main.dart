import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_fonts/google_fonts.dart';

import 'firebase_options.dart';
import 'package:auth_test/services/auth_session.dart';
import 'package:auth_test/Services/theme_controller.dart';
import 'package:auth_test/theme/premium_theme.dart';

import 'package:auth_test/SplashScreen.dart';
import 'package:auth_test/Verification.dart';
import 'package:auth_test/VerifyOTPScreen.dart';
import 'package:auth_test/HomePage.dart';
import 'package:auth_test/Details.dart';
import 'package:auth_test/Sarees/Interface.dart';
import 'package:auth_test/Widgets/location_gate_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 🔥 THIS IS THE MOST IMPORTANT LINE
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await AuthSession.initialize();
  await ThemeController.initialize();

  SharedPreferences prefs = await SharedPreferences.getInstance();
  bool isUserRegistered = prefs.getBool('isUserRegistered') ?? false;

  runApp(Gigbees(isUserRegistered: isUserRegistered));
}

class Gigbees extends StatefulWidget {
  final bool isUserRegistered;

  const Gigbees({Key? key, required this.isUserRegistered}) : super(key: key);

  @override
  State<Gigbees> createState() => _GigbeesState();
}

class _GigbeesState extends State<Gigbees> {
  late final Widget _home;

  @override
  void initState() {
    super.initState();
    _home = SplashScreen(
      onInitComplete: _resolveLaunchDestination,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.light,
      theme: ThemeData.light(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: PremiumTheme.bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF7A18),
          brightness: Brightness.light,
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: PremiumTheme.bg,
          foregroundColor: PremiumTheme.text,
          elevation: 0,
          scrolledUnderElevation: 0,
          titleTextStyle: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: PremiumTheme.text,
          ),
          iconTheme: const IconThemeData(color: PremiumTheme.text),
        ),
        textTheme: ThemeData.light().textTheme.apply(
              bodyColor: PremiumTheme.text,
              displayColor: PremiumTheme.text,
            ),
        iconTheme: const IconThemeData(color: PremiumTheme.text),
        dividerColor: PremiumTheme.border,
        cardColor: PremiumTheme.surface,
      ),
      home: _home,
      routes: {
        '/send-otp': (context) => const SendOTPScreen(),
        '/verify-otp': (context) {
          final args = ModalRoute.of(context)?.settings.arguments
              as Map<String, String>?;

          return VerifyOTPScreen(
            verificationId: args?['verificationId'] ?? '',
            phoneNumber: args?['phoneNumber'] ?? '',
          );
        },
        '/home': (context) => const HomePage(),
        '/user-details': (context) {
          final args = ModalRoute.of(context)?.settings.arguments
              as Map<String, String>?;

          return UserDetailsScreen(
            phoneNumber: args?['phoneNumber'] ?? '',
          );
        },
        '/intro': (context) => const SareeInterface(),
      },
    );
  }

  Future<Widget> _resolveLaunchDestination() async {
    final prefs = await SharedPreferences.getInstance();
    final isFirstLaunch = prefs.getBool('isFirstLaunch') ?? true;

    Widget destination;
    if (AuthSession.isSignedIn && widget.isUserRegistered) {
      destination = const HomePage();
    } else {
      if (isFirstLaunch) {
        await prefs.setBool('isFirstLaunch', false);
      }
      destination = const SendOTPScreen();
    }

    return LocationGateScreen(
      onAllowed: (_) => destination,
    );
  }
}
