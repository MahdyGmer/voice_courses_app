import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'lecture_detail.dart';

class LecturesPage extends StatefulWidget {
  final String level;
  final String semester;
  final String courseId;
  final String courseName;

  const LecturesPage({
    super.key,
    required this.level,
    required this.semester,
    required this.courseId,
    required this.courseName,
  });

  @override
  State<LecturesPage> createState() => _LecturesPageState();
}

class _LecturesPageState extends State<LecturesPage> {
  final FlutterTts _tts = FlutterTts();
  int _currentIndex = -1;
  bool _isReading = false;
  List<Map<String, String>> _lectures = [];
  DateTime? _lastTapTime;

  @override
  void initState() {
    super.initState();
    _initTts();

    // إعلان الصفحة بعد الدخول
    Future.delayed(const Duration(milliseconds: 200), () async {
      if (!mounted) return;
      await _speak(
        "أنت الآن في صفحة محاضرات مادة ${widget.courseName}. اضغط مرة واحدة لقراءة قائمة المحاضرات، واضغط مرتين لاختيار المحاضرة، واضغط مطولاً للرجوع إلى صفحة الكورسات.",
      );
    });

    _loadLectures();
  }

  Future<void> _initTts() async {
    await _tts.setLanguage("ar-SA");
    await _tts.setSpeechRate(0.45);
    await _tts.setVolume(1.0);
    await _tts.awaitSpeakCompletion(true);
  }

  String cleanText(String input) {
    String text = input.replaceAll('_', ' ').replaceAll('-', ' ');
    text = text.replaceAll(RegExp(r'[^\u0621-\u064Aa-zA-Z\s]'), '');
    text = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    return text;
  }

  Future<void> _speak(String text) async {
    if (!mounted) return;
    await _tts.stop();
    await _tts.speak(cleanText(text));
  }

  Future<void> _loadLectures() async {
    try {
      final snap =
          await FirebaseFirestore.instance
              .collection("levels")
              .doc(widget.level)
              .collection("semesters")
              .doc(widget.semester)
              .collection("courses")
              .doc(widget.courseId)
              .collection("lectures")
              .get();

      final list =
          snap.docs.map((d) {
            final data = d.data();
            return {
              'id': d.id,
              'title': data['title']?.toString() ?? d.id,
              'content': data['content']?.toString() ?? '',
            };
          }).toList();

      if (!mounted) return;
      setState(() => _lectures = list);
    } catch (e) {
      print("Error loading lectures: $e");
    }
  }

  Future<void> _speakLecturesList({bool firstTime = false}) async {
    if (_isReading || _lectures.isEmpty || !mounted) return;
    _isReading = true;

    if (firstTime) {
      await _speak("يتم عرض محاضرات مادة ${widget.courseName}");
      await _speak("المحاضرات المتاحة هي:");
    } else {
      await _speak("المحاضرات المتاحة هي:");
    }

    for (int i = 0; i < _lectures.length; i++) {
      if (!_isReading || !mounted) break;
      setState(() => _currentIndex = i);
      await _speak(_lectures[i]['title']!);
      await Future.delayed(const Duration(milliseconds: 700));
    }

    _isReading = false;
    if (mounted) setState(() => _currentIndex = -1);
  }

  void _handleTap() {
    final now = DateTime.now();
    if (_lastTapTime == null ||
        now.difference(_lastTapTime!) > const Duration(milliseconds: 400)) {
      _lastTapTime = now;
      _speakLecturesList();
    } else {
      _lastTapTime = null;
      if (_currentIndex >= 0) _openLecture(_currentIndex);
    }
  }

  Future<void> _openLecture(int index) async {
    if (index < 0 || index >= _lectures.length) return;

    // أوقف أي قراءة حالية
    _isReading = false;
    await _tts.stop();

    final lecture = _lectures[index];
    String cleanTitle = cleanText(lecture['title'] ?? '');

    // ✅ نطق اسم المحاضرة بعد التنظيف
    await _tts.speak("تم اختيار المحاضرة $cleanTitle");

    await _tts.awaitSpeakCompletion(true); // تأكد من انتظار انتهاء النطق

    if (!mounted) return;

    // الانتقال بعد انتهاء النطق بالكامل
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (_) => LectureDetailPage(
              title: lecture['title']!,
              paragraphs: lecture['content']!.split('\n\n'),
            ),
      ),
    );
  }

  Future<void> _goBack() async {
    _isReading = false;
    await _tts.stop();
    if (!mounted) return;

    // النطق بدون انتظار
    _tts.speak("تم الرجوع إلى صفحة الكورسات");

    // الرجوع الفعلي مباشرة
    await Future.delayed(const Duration(seconds: 3));
    Navigator.pop(context);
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
        appBar: AppBar(
          title: Text("محاضرات ${widget.courseName}"),
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _goBack,
          ),
        ),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF0F0F23), Color(0xFF1A1A2E), Color(0xFF16213E)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: SafeArea(
            child:
                _lectures.isEmpty
                    ? const Center(
                      child: Text(
                        "لا توجد محاضرات متاحة",
                        style: TextStyle(color: Colors.white70, fontSize: 18),
                      ),
                    )
                    : GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _handleTap,
                      onLongPress: _goBack,
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        itemCount: _lectures.length,
                        itemBuilder: (context, i) {
                          final lecture = _lectures[i];
                          final isActive = i == _currentIndex;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 400),
                            margin: const EdgeInsets.symmetric(
                              vertical: 8,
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
                                lecture['title']!,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              trailing: Icon(
                                isActive
                                    ? Icons.auto_stories
                                    : Icons.menu_book_outlined,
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
