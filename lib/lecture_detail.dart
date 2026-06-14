import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_tts/flutter_tts.dart';

class LectureDetailPage extends StatefulWidget {
  final String title;
  final List<String> paragraphs;

  const LectureDetailPage({
    super.key,
    required this.title,
    required this.paragraphs,
  });

  @override
  State<LectureDetailPage> createState() => _LectureDetailPageState();
}

class _LectureDetailPageState extends State<LectureDetailPage> {
  final FlutterTts flutterTts = FlutterTts();
  TtsState ttsState = TtsState.stopped;

  int currentParagraphIndex = 0;
  late ScrollController _scrollController;
  late List<GlobalKey> _paragraphKeys;

  bool isAutoStarted = false;
  Timer? _autoStartTimer;

  bool _userStoppedPlayback = false;
  bool _isReReadingAfterAsk = false;
  int? _savedParagraphIndexForAsk;
  bool _isHandlingAsk = false;
  bool _announcementCompleted = false;
  bool _isSpeakingAnnouncement = false;
  bool _awaitingRestartTap = false; // انتظار نقرة لإعادة التشغيل

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _paragraphKeys = List.generate(
      widget.paragraphs.length,
      (_) => GlobalKey(),
    );
    initTts();

    // إعلان الصفحة
    Future.delayed(const Duration(milliseconds: 200), () async {
      if (!mounted) return;
      await flutterTts.setSpeechRate(0.6);
      await flutterTts.speak(
        "أنت الآن في صفحة عرض المحاضرات ، اضغط مرة واحدة على الشاشة للإيقاف المؤقت ، اضغط مرتين لطلب شرح الفقرة الحالية ، و اضغط ضغطة مطولة للرجوع لصفحة المحاضرات ، و إسحب شاشة الي اليمين للرجوع للفقرة السابقة ، والي اليسار للفقرة التالية",
      );
      await flutterTts.awaitSpeakCompletion(true);
      _announcementCompleted = true;
      await flutterTts.setSpeechRate(0.45);
    });

    // Scroll to center the first paragraph initially
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _scrollToIndex(currentParagraphIndex);
      }
    });

    if (!isAutoStarted) {
      _autoStartTimer = Timer(const Duration(milliseconds: 1500), () {
        if (mounted && !isAutoStarted && _announcementCompleted) {
          isAutoStarted = true;
          _speak();
        }
      });
    }
  }

  void initTts() {
    flutterTts.setLanguage("ar-SA");
    flutterTts.setSpeechRate(0.45);
    flutterTts.setVolume(1.0);
    flutterTts.awaitSpeakCompletion(true);

    flutterTts.setCompletionHandler(() async {
      if (!mounted || _userStoppedPlayback || _isSpeakingAnnouncement) return;

      if (_isReReadingAfterAsk) {
        _isReReadingAfterAsk = false;
        await Future.delayed(
          const Duration(milliseconds: 500),
        ); // وقت بسيط بعد الشرح
        _handleNextParagraph(); // 🔥 الآن ننتقل تلقائيًا للفقرة التالية بعد إعادة القراءة
        return;
      }

      _handleNextParagraph();
    });

    flutterTts.setStartHandler(() {
      if (mounted) setState(() => ttsState = TtsState.playing);
    });

    flutterTts.setCancelHandler(() {
      if (mounted) setState(() => ttsState = TtsState.stopped);
    });

    flutterTts.setErrorHandler((msg) {
      _speakAnnouncement("حدث خطأ في القراءة.");
    });
  }

  Future<void> _handleNextParagraph() async {
    if (_isReReadingAfterAsk) {
      _isReReadingAfterAsk = false;
      return;
    }

    if (currentParagraphIndex < widget.paragraphs.length - 1) {
      setState(() => currentParagraphIndex++);
      _scrollToIndex(currentParagraphIndex);
      _speak();
    } else {
      // عند الانتهاء من آخر فقرة
      _awaitingRestartTap = true; // الآن ننتظر نقرة المستخدم
      await _speakAnnouncement(
        "انتهت المحاضرة. اضغط على الشاشة للبدء من جديد.",
      );
      setState(() => ttsState = TtsState.stopped);
    }
  }

  String cleanTextForTTS(String text) {
    String cleaned = text.replaceAll('#', ' ');
    cleaned = cleaned.replaceAll(RegExp(r'[^\u0621-\u064Aa-zA-Z\s]'), '');
    cleaned = cleaned.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (cleaned.isEmpty) cleaned = "فقرة فارغة";
    return cleaned;
  }

  Future<void> _speak() async {
    _userStoppedPlayback = false;
    _autoStartTimer?.cancel();
    _autoStartTimer = null;

    if (widget.paragraphs.isEmpty) return;

    if (currentParagraphIndex < 0) {
      currentParagraphIndex = 0;
    } else if (currentParagraphIndex >= widget.paragraphs.length) {
      currentParagraphIndex = widget.paragraphs.length - 1;
    }

    flutterTts.stop();
    setState(() => ttsState = TtsState.playing);
    await flutterTts.speak(
      cleanTextForTTS(widget.paragraphs[currentParagraphIndex]),
    );
  }

  Future<void> _pause() async {
    var result = await flutterTts.pause();
    if (result == 1 && mounted) {
      _autoStartTimer?.cancel();
      _autoStartTimer = null;
      setState(() => ttsState = TtsState.paused);
      isAutoStarted = false;
      _userStoppedPlayback = true;
      await _speakAnnouncement(
        "تم الإيقاف المؤقت. اضغط مرة ثانية للإستمرار في القراءة",
      );
    }
  }

  Future<void> _nextParagraph() async {
    if (_isHandlingAsk) return;
    if (currentParagraphIndex < widget.paragraphs.length - 1) {
      _autoStartTimer?.cancel();
      setState(() => currentParagraphIndex++);
      _scrollToIndex(currentParagraphIndex);
      _speak();
    } else {
      await _speakAnnouncement("أنت في آخر فقرة.");
    }
  }

  Future<void> _previousParagraph() async {
    if (_isHandlingAsk) return;
    if (currentParagraphIndex > 0) {
      _autoStartTimer?.cancel();
      setState(() => currentParagraphIndex--);
      _scrollToIndex(currentParagraphIndex);
      await _speakAnnouncement("الفقرة السابقة.");
      _speak();
    } else {
      await _speakAnnouncement("أنت في أول فقرة.");
    }
  }

  Future<void> _speakAnnouncement(String text) async {
    _isSpeakingAnnouncement = true;
    await flutterTts.setSpeechRate(0.5);
    await flutterTts.setVolume(1.0);
    await flutterTts.speak(text);
    await flutterTts.awaitSpeakCompletion(true);
    _isSpeakingAnnouncement = false;
    await flutterTts.setSpeechRate(0.45);
  }

  void _scrollToIndex(int index) {
    if (index < 0 || index >= _paragraphKeys.length || !mounted) return;

    final context = _paragraphKeys[index].currentContext;
    if (context != null) {
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        alignment: 0.0,
      );
    }
  }

  @override
  void dispose() {
    _autoStartTimer?.cancel();
    _scrollController.dispose();
    flutterTts.stop();
    super.dispose();
  }

  Future<void> askGemini() async {
    if (_isHandlingAsk) return;
    _isHandlingAsk = true;

    var connectivityResult = await Connectivity().checkConnectivity();
    if (connectivityResult == ConnectivityResult.none) {
      await flutterTts.speak("لا يوجد اتصال بالإنترنت. جارٍ استئناف القراءة.");
      _isHandlingAsk = false;
      _speak();
      return;
    }

    _savedParagraphIndexForAsk = currentParagraphIndex;
    final String apiKey = "AIzaSyDyo94LsdNsZzVEeNKSCbapIKn-uQWxHA0";
    final String paragraph = widget.paragraphs[currentParagraphIndex];

    final url = Uri.https(
      'generativelanguage.googleapis.com',
      '/v1beta/models/gemini-2.5-flash:generateContent',
      {'key': apiKey},
    );

    try {
      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              "contents": [
                {
                  "parts": [
                    {
                      "text":
                          "اشرح الفقرة التالية بشكل مبسط جدًا في جملتين: $paragraph",
                    },
                  ],
                },
              ],
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        String explanation = "لم يتم توليد شرح لهذه الفقرة.";

        try {
          if (data['candidates'] != null &&
              data['candidates'].isNotEmpty &&
              data['candidates'][0]['content']['parts'][0]['text'] != null) {
            explanation = data['candidates'][0]['content']['parts'][0]['text'];
          }
        } catch (_) {}

        await flutterTts.speak("الشرح:");
        await flutterTts.awaitSpeakCompletion(true);
        await flutterTts.speak(explanation);
        await flutterTts.awaitSpeakCompletion(true);
        await flutterTts.speak("انتهى الشرح. إعادة قراءة الفقرة الحالية.");
        await flutterTts.awaitSpeakCompletion(true);

        if (_savedParagraphIndexForAsk != null) {
          setState(() => currentParagraphIndex = _savedParagraphIndexForAsk!);
          _scrollToIndex(currentParagraphIndex);
          _isReReadingAfterAsk = true;
          _speak();
        }
      } else {
        await flutterTts.speak("تعذر الحصول على شرح من الذكاء الاصطناعي.");
        _speak();
      }
    } catch (_) {
      await flutterTts.speak("حدث خطأ تقني. جارٍ استئناف القراءة.");
      _speak();
    } finally {
      _isHandlingAsk = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () async {
              _autoStartTimer?.cancel();
              _userStoppedPlayback = true;
              await flutterTts.stop();
              await _speakAnnouncement("تم الرجوع إلى صفحة المحاضرات.");
              if (mounted) {
                Navigator.pop(context);
              }
            },
          ),
          title: Text(widget.title),
          centerTitle: true,
        ),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF0F0F23),
                Color(0xFF1A1A2E),
                Color(0xFF16213E),
                Color(0xFF0F0F23),
              ],
              stops: [0.0, 0.3, 0.7, 1.0],
            ),
          ),
          child: SafeArea(
            child: GestureDetector(
              onTapDown: (details) {
              },
              onTapUp: (details) async {
                if (_awaitingRestartTap) {
                  setState(() {
                    currentParagraphIndex = 0;
                    _awaitingRestartTap = false;
                  });
                  _scrollToIndex(currentParagraphIndex);
                  _speak();
                  return;
                }

                if (_isHandlingAsk) return; // تجاهل أثناء شرح Gemini

                // تأخير بسيط لاكتشاف إذا كانت ضغطة مزدوجة
                await Future.delayed(const Duration(milliseconds: 200));
                if (_isHandlingAsk) return; // يعني كانت double tap

                if (ttsState == TtsState.playing) {
                  _pause();
                } else {
                  _speak();
                }
              },
              onDoubleTap: () async {
                _userStoppedPlayback = true;
                await flutterTts.stop();
                await flutterTts.awaitSpeakCompletion(true);
                await flutterTts.speak("جارٍ طلب شرح الفقرة الحالية   ...");
                await flutterTts.awaitSpeakCompletion(true);
                await askGemini();
              },
              onLongPress: () async {
                _autoStartTimer?.cancel();
                _userStoppedPlayback = true;
                await flutterTts.stop();
                await _speakAnnouncement("تم الرجوع إلى صفحة المحاضرات.");
                if (mounted) {
                  Navigator.pop(context);
                }
              },
              onHorizontalDragEnd: (details) {
                if (details.primaryVelocity == null) return;
                if (details.primaryVelocity! < 0) {
                  _nextParagraph();
                } else if (details.primaryVelocity! > 0) {
                  _previousParagraph();
                }
              },

              child: Column(
                children: [
                  // شريط تقدم القراءة
                  Container(
                    height: 8,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.grey[800]!, Colors.grey[600]!],
                      ),
                    ),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor:
                          widget.paragraphs.isEmpty
                              ? 0.0
                              : ((currentParagraphIndex + 1) /
                                      widget.paragraphs.length)
                                  .clamp(0.0, 1.0),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              const Color(0xFF6366F1),
                              const Color(0xFF8B5CF6),
                              const Color(0xFF6366F1).withOpacity(0.8),
                            ],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF6366F1).withOpacity(0.6),
                              blurRadius: 8,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (int i = 0; i < widget.paragraphs.length; i++)
                            AnimatedContainer(
                              key: _paragraphKeys[i],
                              duration: const Duration(milliseconds: 400),
                              curve: Curves.easeOutCubic,
                              margin: const EdgeInsets.only(bottom: 20),
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                gradient:
                                    i == currentParagraphIndex
                                        ? LinearGradient(
                                          colors: [
                                            const Color(0xFF6366F1),
                                            const Color(0xFF8B5CF6),
                                            const Color(
                                              0xFF6366F1,
                                            ).withOpacity(0.8),
                                          ],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        )
                                        : LinearGradient(
                                          colors: [
                                            const Color(0xFF1E1E2E),
                                            const Color(
                                              0xFF16213E,
                                            ).withOpacity(0.8),
                                            const Color(0xFF1A1A2E),
                                          ],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        ),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color:
                                      i == currentParagraphIndex
                                          ? const Color(
                                            0xFF6366F1,
                                          ).withOpacity(0.8)
                                          : const Color(
                                            0xFF374151,
                                          ).withOpacity(0.3),
                                  width: i == currentParagraphIndex ? 3 : 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (i == currentParagraphIndex)
                                    Row(
                                      children: [
                                        AnimatedOpacity(
                                          opacity:
                                              ttsState == TtsState.playing
                                                  ? 1.0
                                                  : 0.7,
                                          duration: const Duration(
                                            milliseconds: 300,
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(
                                                0xFF6366F1,
                                              ).withOpacity(0.2),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              border: Border.all(
                                                color: const Color(
                                                  0xFF6366F1,
                                                ).withOpacity(0.5),
                                                width: 1,
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  ttsState == TtsState.playing
                                                      ? Icons.volume_up
                                                      : Icons.volume_off,
                                                  size: 16,
                                                  color: const Color(
                                                    0xFF6366F1,
                                                  ),
                                                ),
                                                const SizedBox(width: 4),
                                                const Text(
                                                  'قراءة الآن',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w600,
                                                    color: Color(0xFF6366F1),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  if (i == currentParagraphIndex)
                                    const SizedBox(height: 12),
                                  Text(
                                    widget.paragraphs[i],
                                    style: TextStyle(
                                      fontSize: 18,
                                      height: 1.8,
                                      color:
                                          i == currentParagraphIndex
                                              ? Colors.white
                                              : const Color(0xFFE2E8F0),
                                      fontWeight:
                                          i == currentParagraphIndex
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                      letterSpacing: 0.3,
                                    ),
                                    textAlign: TextAlign.right,
                                    textDirection: TextDirection.rtl,
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum TtsState { playing, stopped, paused }
