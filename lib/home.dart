import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'courses.dart';

enum Stage { level, semester }

class HomePage extends StatefulWidget {
  final bool skipSavedCheck;
  const HomePage({super.key, this.skipSavedCheck = false});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final FirebaseFirestore _fire = FirebaseFirestore.instance;
  final FlutterTts _tts = FlutterTts();

  List<Map<String, String>> _levelData = [];
  List<String> _levelOptions = [];
  int _currentLevelIndex = 0;
  String? _selectedLevel;

  List<Map<String, String>> _semesterData = [];
  List<String> _semesterOptions = [];
  int _currentSemesterIndex = 0;
  String? _selectedSemester;

  Stage _stage = Stage.level;
  bool _isReading = false;

  // ====== عداد النقرات ======
  Timer? _tapTimer;

  @override
  void initState() {
    super.initState();
    _initTts();
    if (!widget.skipSavedCheck) {
      _checkSavedChoices();
    } else {
      _loadLevels();
    }
  }

  Future<void> _initTts() async {
    await _tts.setLanguage("ar-SA");
    await _tts.setSpeechRate(0.45);
    await _tts.setVolume(1.0);
    await _tts.awaitSpeakCompletion(true);
  }

  Future<void> _checkSavedChoices() async {
    final prefs = await SharedPreferences.getInstance();
    final level = prefs.getString('level');
    final semester = prefs.getString('semester');

    if (level != null &&
        semester != null &&
        level.isNotEmpty &&
        semester.isNotEmpty) {
      await _tts.stop();
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => CoursesPage(level: level, semester: semester),
        ),
      );
    } else {
      _loadLevels();
    }
  }

  String cleanText(String input) {
    return input
        .replaceAll('_', ' ')
        .replaceAll('-', ' ')
        .replaceAll(':', ' ')
        .replaceAll(RegExp(r'[^\u0621-\u064Aa-zA-Z\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  Future<void> _speak(String text) async {
    await _tts.speak(cleanText(text));
  }

  // ====================== المستويات ======================
  Future<void> _loadLevels() async {
    if (!mounted) return;
    setState(() {
      _levelData = [];
      _levelOptions = [];
      _currentLevelIndex = 0;
      _selectedLevel = null;
      _stage = Stage.level;
      _isReading = false;
    });

    try {
      final snap = await _fire.collection('levels').orderBy('order').get();

      final List<String> namesForSpeaking = [];
      final List<Map<String, String>> fullData = [];

      for (var d in snap.docs) {
        final name = d.data()['name']?.toString() ?? d.id.toString();
        fullData.add({'id': d.id.toString(), 'name': name});
        namesForSpeaking.add(name);
      }

      if (fullData.isEmpty) {
        await _speak("لا توجد مستويات متاحة");
        return;
      }

      if (!mounted) return;
      setState(() {
        _levelData = fullData;
        _levelOptions = namesForSpeaking;
      });
      await _speak("اختر المستوى الدراسي");
      await _speak("اضغط مرتين على الشاشة عند سماع الاختيار");
      await Future.delayed(const Duration(milliseconds: 700));
      _speakAndIterateLevels();
    } catch (e) {
      print("Error loading levels: $e");
      await _speak("حدث خطأ أثناء جلب المستويات");
    }
  }

  Future<void> _speakAndIterateLevels() async {
    if (_levelOptions.isEmpty) return;
    if (!mounted) return;
    setState(() => _isReading = true);

    for (int i = 0; i < _levelOptions.length; i++) {
      if (!_isReading) break;
      if (!mounted) return;
      setState(() => _currentLevelIndex = i);
      await _speak(_levelOptions[i]);
      await Future.delayed(const Duration(milliseconds: 700));
    }

    if (!mounted) return;
    setState(() => _isReading = false);
  }

  // ====================== السمسترات ======================
  Future<void> _loadSemesters() async {
    if (_selectedLevel == null) return;
    if (!mounted) return;

    setState(() {
      _semesterData = [];
      _semesterOptions = [];
      _currentSemesterIndex = 0;
      _selectedSemester = null;
      _stage = Stage.semester;
      _isReading = false;
    });

    try {
      final snap =
          await _fire
              .collection('levels')
              .doc(_selectedLevel)
              .collection('semesters')
              .orderBy('order')
              .get();

      final List<String> namesForSpeaking = [];
      final List<Map<String, String>> fullData = [];

      for (var d in snap.docs) {
        final name = d.data()['name'] as String? ?? d.id.toString();
        fullData.add({'id': d.id.toString(), 'name': name});
        namesForSpeaking.add(name);
      }

      if (fullData.isEmpty) {
        await _speak("لا توجد فصول دراسية لهذا المستوى");
        return;
      }

      if (!mounted) return;
      setState(() {
        _semesterData = fullData;
        _semesterOptions = namesForSpeaking;
      });

      await _speak("الآن اختر الفصل الدراسي");
      await Future.delayed(const Duration(milliseconds: 700));
      _speakAndIterateSemesters();
    } catch (e) {
      print("Error loading semesters: $e");
      await _speak("حدث خطأ أثناء جلب الفصول الدراسية");
    }
  }

  Future<void> _speakAndIterateSemesters() async {
    if (_semesterOptions.isEmpty) return;
    if (!mounted) return;
    setState(() => _isReading = true);

    for (int i = 0; i < _semesterOptions.length; i++) {
      if (!_isReading) break;
      if (!mounted) return;
      setState(() => _currentSemesterIndex = i);
      await _speak(_semesterOptions[i]);
      await Future.delayed(const Duration(milliseconds: 700));
    }

    if (!mounted) return;
    setState(() => _isReading = false);
  }

  Future<void> _onTapSelect() async {
    await _tts.stop();

    if (_stage == Stage.level) {
      if (_levelData.isEmpty) return;
      final idx =
          (_currentLevelIndex >= 0 && _currentLevelIndex < _levelData.length)
              ? _currentLevelIndex
              : 0;
      final chosenLevelData = _levelData[idx];
      _selectedLevel = chosenLevelData['id']!;
      await _speak("تم اختيار ${chosenLevelData['name']}");
      await Future.delayed(const Duration(seconds: 1));
      await _loadSemesters();
    } else if (_stage == Stage.semester) {
      if (_semesterData.isEmpty) return;
      final idx =
          (_currentSemesterIndex >= 0 &&
                  _currentSemesterIndex < _semesterData.length)
              ? _currentSemesterIndex
              : 0;
      final chosenSemesterData = _semesterData[idx];
      _selectedSemester = chosenSemesterData['id']!;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('level', _selectedLevel!);
      await prefs.setString('semester', _selectedSemester!);

      final levelName =
          _levelData.firstWhere((e) => e['id'] == _selectedLevel)['name'];
      await _speak(
        "تم اختيار $levelName، ${chosenSemesterData['name']}. جاري الانتقال للكورسات.",
      );
      await Future.delayed(const Duration(seconds: 1));

      await _tts.stop();
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder:
              (_) => CoursesPage(
                level: _selectedLevel!,
                semester: _selectedSemester!,
              ),
        ),
      );
    }
  }

  Future<void> _restartSelection() async {
    await _tts.stop();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    if (!mounted) return;
    setState(() {
      _selectedLevel = null;
      _selectedSemester = null;
      _stage = Stage.level;
      _isReading = false;
      _currentLevelIndex = 0;
      _currentSemesterIndex = 0;
      _levelData = [];
      _semesterData = [];
    });

    // await _speak("تمت إعادة الاختيار. دعنا نبدأ من جديد.");
    await Future.delayed(const Duration(seconds: 2));
    _loadLevels();
  }

  @override
  void dispose() {
    _tapTimer?.cancel();
    _tts.stop();
    super.dispose();
  }

  // ====================== واجهة المستخدم ======================
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onLongPress: () async {
              await _speak("تمت إعادة الاختيار، دعنا نبدأ من جديد.");
              await _restartSelection();
            },
            onTap: () async {
              if (_isReading) {
                setState(() => _isReading = false);
                await _tts.stop();
                return;
              }

              if (_stage == Stage.level) {
                await _speak(" اختر المستوى الدراسي");
                _speakAndIterateLevels();
              } else if (_stage == Stage.semester) {
                await _speak(
                  "يمكنك الضغط مطولا على الشاشة لإعادة الإختيار من جديد ",
                );
                _speakAndIterateSemesters();
              }
            },
            onDoubleTap: _onTapSelect,
            child: const Center(child: Icon(Icons.headset_rounded, size: 120)),
          ),
        ),
      ),
    );
  }
}
