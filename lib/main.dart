import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'core/app_colors.dart';
import 'firebase_options.dart';
import 'screens/home_placeholder.dart';
import 'screens/role_select_screen.dart';
import 'services/auth_service.dart';
import 'services/reminder_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await ReminderService.init();
  runApp(const MyChampApp());
}

class MyChampApp extends StatelessWidget {
  const MyChampApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MyChamp+',
      navigatorKey: ReminderService.navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.navy),
        scaffoldBackgroundColor: AppColors.sky,
        textTheme: GoogleFonts.interTextTheme(),
      ),
      home: const StartupGate(),
    );
  }
}


class StartupGate extends StatelessWidget {
  const StartupGate({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UserRole?>(
      future: AuthService.instance.currentRole(),
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator(color: AppColors.navy)),
          );
        }
        final role = snap.data;
        return role == null
            ? const RoleSelectScreen()
            : HomePlaceholder(role: role);
      },
    );
  }
}