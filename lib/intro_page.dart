import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'home.dart';
import 'courses.dart';

class IntroPage extends StatefulWidget {
  const IntroPage({super.key});

  @override
  State<IntroPage> createState() => _IntroPageState();
}

class _IntroPageState extends State<IntroPage> {
  final FlutterTts _tts = FlutterTts();
  bool _hasSpoken = false;

  @override
  void initState() {
    super.initState();
    _initTts();
    _checkUserStatus();
  }

  Future<void> _initTts() async {
    await _tts.setLanguage("ar-SA");
    await _tts.setSpeechRate(0.45);
    await _tts.setVolume(1.0);
    await _tts.awaitSpeakCompletion(true);
  }

  Future<void> _checkUserStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final level = prefs.getString('level');
    final semester = prefs.getString('semester');

    if (level != null && semester != null && level.isNotEmpty && semester.isNotEmpty) {
      // ✅ المستخدم لديه اختيارات محفوظة مسبقًا
      await _speak(
        "مرحبًا بك من جديد! "
        "أنت الآن في صفحة الكورسات الخاصة بك. "
        "اضغط على الشاشة للانتقال إلى الكورسات.",
      );

      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => CoursesPage(level: level, semester: semester),
        ),
      );
    } else {
      // 🚀 مستخدم جديد
      await _speak(
        "أهلًا بك في المساعد الدراسي الذكي. "
        "أنا هنا لمساعدتك في الوصول إلى موادك الدراسية بسهولة. "
        "اضغط على الشاشة للبدء بتحديد المستوى الدراسي.",
      );
    }
  }

  Future<void> _speak(String text) async {
    if (_hasSpoken) return;
    _hasSpoken = true;
    await Future.delayed(const Duration(milliseconds: 400));
    await _tts.speak(text);
  }

  Future<void> _goToNext() async {
    await _tts.stop();
    if (!mounted) return;

    final prefs = await SharedPreferences.getInstance();
    final level = prefs.getString('level');
    final semester = prefs.getString('semester');

    if (level != null && semester != null && level.isNotEmpty && semester.isNotEmpty) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => CoursesPage(level: level, semester: semester),
        ),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomePage()),
      );
    }
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _goToNext,
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF0F0F23), Color(0xFF16213E)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.school, color: Colors.white, size: 120),
                const SizedBox(height: 20),
                const Text(
                  "المساعد الدراسي الذكي",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  "اضغط على الشاشة للمتابعة",
                  style: TextStyle(color: Colors.white70, fontSize: 18),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
