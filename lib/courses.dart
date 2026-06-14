import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voice_courses_app/home.dart';
import 'lectures.dart';

class CoursesPage extends StatefulWidget {
  final String level;
  final String semester;
  final bool fromLectures; // 👈 جديد

  const CoursesPage({
    super.key,
    required this.level,
    required this.semester,
    this.fromLectures = false,
  });

  @override
  State<CoursesPage> createState() => _CoursesPageState();
}

class _CoursesPageState extends State<CoursesPage> {
  final FlutterTts _tts = FlutterTts();
  List<Map<String, String>> _courses = [];
  int _currentIndex = -1;
  bool _isReading = false;
  DateTime? _lastTapTime;

  @override
  void initState() {
    super.initState();
    _initAndAnnounce();
  }

  Future<void> _initAndAnnounce() async {
    await _initTts();
    if (!mounted) return;

    if (!widget.fromLectures) {
      await _speak("أنت الآن في صفحة الكورسات");
      await Future.delayed(const Duration(milliseconds: 300));
    }

    if (!mounted) return;
    _loadCourses();
  }

  Future<void> _initTts() async {
    await _tts.setLanguage("ar-SA");
    await _tts.setSpeechRate(0.45);
    await _tts.setVolume(1.0);
    await _tts.awaitSpeakCompletion(true);
  }

  Future<void> _speak(String text) async {
    if (!mounted) return;
    await _tts.stop();
    await _tts.speak(text);
  }

  Future<void> _loadCourses() async {
    try {
      final snap =
          await FirebaseFirestore.instance
              .collection("levels")
              .doc(widget.level)
              .collection("semesters")
              .doc(widget.semester)
              .collection("courses")
              .get();

      final list =
          snap.docs.map((d) {
            final data = d.data();
            final name = data['name']?.toString() ?? d.id;
            return {'id': d.id, 'name': name};
          }).toList();

      if (!mounted) return;
      setState(() => _courses = list);

      if (_courses.isEmpty) {
        await _speak("لا توجد مواد في هذا المستوى");
      } else {
        await _speak("الآن سأقرأ لك المواد المتاحة");
        _speakCoursesList();
      }
    } catch (e) {
      print("Error loading courses: $e");
      await _speak("حدث خطأ أثناء جلب المواد");
    }
  }

  Future<void> _speakCoursesList() async {
    if (_courses.isEmpty || _isReading || !mounted) return;
    _isReading = true;

    for (int i = 0; i < _courses.length; i++) {
      if (!_isReading || !mounted) break;
      setState(() => _currentIndex = i);
      await _speak(_courses[i]['name']!);
      await Future.delayed(const Duration(milliseconds: 600));
    }

    _isReading = false;
    if (mounted) setState(() => _currentIndex = -1);
  }

  void _handleTap() async {
    final now = DateTime.now();
    if (_lastTapTime == null ||
        now.difference(_lastTapTime!) > const Duration(milliseconds: 400)) {
      // الضغط الأول (نقطة البداية)
      _lastTapTime = now;

      // أولاً نطق رسالة تنبيه قبل القراءة
      await _speak("سأقوم بقراءة المواد المتاحة، اضغط مرتين لاختيار المادة.");

      // ثم نبدأ في قراءة المواد بعد فاصل بسيط
      await Future.delayed(const Duration(milliseconds: 300));
      _speakCoursesList();
    } else {
      // الضغط الثاني (اختيار العنصر)
      _lastTapTime = null;
      if (_currentIndex >= 0) {
        _openCourse(_currentIndex);
      } else {
        await _speak("اضغط مرة واحدة لسماع المواد، واضغط مرتين للاختيار");
      }
    }
  }

  Future<void> _openCourse(int index) async {
    if (index < 0 || index >= _courses.length) return;
    final course = _courses[index];
    await _speak("تم اختيار المادة ${course['name']}");
    await _tts.stop();

    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (_) => LecturesPage(
              level: widget.level,
              semester: widget.semester,
              courseId: course['id']!,
              courseName: course['name']!,
            ),
      ),
    );
  }

  Future<void> _goHome() async {
    await _tts.stop();
    await _speak("تم الي اعادة اختيار التخصص ");
    if (!mounted) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const HomePage(skipSavedCheck: true)),
      (route) => false,
    );
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text("الكورسات"), centerTitle: true),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF0F0F23), Color(0xFF1A1A2E), Color(0xFF16213E)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: SafeArea(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _handleTap,
              onLongPress: _goHome,
              child:
                  _courses.isEmpty
                      ? const Center(
                        child: Text(
                          "لا توجد مواد",
                          style: TextStyle(color: Colors.white70, fontSize: 18),
                        ),
                      )
                      : ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        itemCount: _courses.length,
                        itemBuilder: (context, i) {
                          final course = _courses[i];
                          final isActive = i == _currentIndex;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            margin: const EdgeInsets.symmetric(
                              vertical: 30,
                              horizontal: 16,
                            ),
                            decoration: BoxDecoration(
                              gradient:
                                  isActive
                                      ? const LinearGradient(
                                        colors: [
                                          Color(0xFF6366F1),
                                          Color(0xFF8B5CF6),
                                        ],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      )
                                      : const LinearGradient(
                                        colors: [
                                          Color(0xFF1E1E2E),
                                          Color(0xFF16213E),
                                        ],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color:
                                    isActive
                                        ? const Color(0xFF6366F1)
                                        : const Color(0xFF374151),
                                width: 1.5,
                              ),
                            ),
                            child: ListTile(
                              title: Text(
                                course['name']!,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              trailing: Icon(
                                isActive
                                    ? Icons.arrow_forward_ios
                                    : Icons.book_outlined,
                                color:
                                    isActive
                                        ? Colors.white
                                        : Colors.purpleAccent,
                              ),
                            ),
                          );
                        },
                      ),
            ),
          ),
        ),
      ),
    );
  }
}
