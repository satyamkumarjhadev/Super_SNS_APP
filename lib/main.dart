import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:khujo_app/appconstants/appconstants.dart';
import 'package:khujo_app/firebase_options.dart';
import 'package:khujo_app/services/notifiction_service.dart';
import 'package:khujo_app/splash_screen.dart';

// Global navigator key for handling notification
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Enable Firebase App Check to remove reCAPTCHA
  await FirebaseAppCheck.instance.activate(
    androidProvider: AndroidProvider.playIntegrity,
  );

  // Initialize notification service
  await NotificationService.initialize();

  runApp(ProviderScope(child: const MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(432, 960),
      minTextAdapt: true,
      splitScreenMode: true,
      child: MaterialApp(
        navigatorKey: navigatorKey,
        debugShowCheckedModeBanner: false,
        title: AppConstants.appName,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: AppConstants.primaryColor,
          ),
          textTheme: GoogleFonts.poppinsTextTheme(), // ← add this
          scaffoldBackgroundColor: AppConstants.scaffoldColor,
        ),

        home: SplashScreen(),
      ),
    );
  }
}


// Email: admin@supersns.com
// Password: Admin@123456 (ya AdminPassword@123)