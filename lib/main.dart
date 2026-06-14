import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:voice_courses_app/intro_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // اعدادات firebase للاتصال
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: "AIzaSyBRwnh3O2P3ShtzWJyXMNGApPxQo6WDC5A",
      appId: "1:22526007672:android:6b28575a770759b20dd08d",
      messagingSenderId: "22526007672",
      projectId: "server-ad4b4",
      storageBucket: "server-ad4b4.firebasestorage.app",
    ),
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'المكتبة',
        theme: ThemeData.dark().copyWith(
          primaryColor: const Color(0xFF6366F1), // Vibrant indigo
          secondaryHeaderColor: const Color(0xFF8B5CF6), // Purple accent
          scaffoldBackgroundColor: const Color(0xFF0F0F23), // Deep dark blue-black
          appBarTheme: AppBarTheme(
            backgroundColor: const Color(0xFF1A1A2E),
            elevation: 0,
            shadowColor: Colors.transparent,
            titleTextStyle: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
            iconTheme: const IconThemeData(color: Colors.white, size: 24),
            toolbarHeight: 70,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(20),
                bottomRight: Radius.circular(20),
              ),
            ),
          ),
          cardTheme: CardTheme(
            color: const Color(0xFF1E1E2E),
            elevation: 12,
            shadowColor: const Color(0xFF6366F1).withOpacity(0.3),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6366F1),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 28),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              elevation: 8,
              shadowColor: const Color(0xFF6366F1).withOpacity(0.5),
              textStyle: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
          ),
          floatingActionButtonTheme: const FloatingActionButtonThemeData(
            backgroundColor: Color(0xFF6366F1),
            foregroundColor: Colors.white,
            elevation: 12,
            shape: CircleBorder(),
          ),
          textTheme: const TextTheme(
            bodyLarge: TextStyle(color: Colors.white, fontSize: 16, height: 1.6),
            bodyMedium: TextStyle(color: Color(0xFFE2E8F0), fontSize: 14, height: 1.5),
            titleLarge: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
            titleMedium: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
            titleSmall: TextStyle(
              color: Color(0xFFE2E8F0),
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          progressIndicatorTheme: const ProgressIndicatorThemeData(
            linearTrackColor: Color(0xFF374151),
            color: Color(0xFF6366F1),
            linearMinHeight: 6,
          ),
          iconTheme: const IconThemeData(
            color: Color(0xFF6366F1),
            size: 24,
          ),
          dividerTheme: const DividerThemeData(
            color: Color(0xFF374151),
            thickness: 1,
            space: 24,
          ),
        ),
        home: const IntroPage(),
      ),
    );
  }
}
