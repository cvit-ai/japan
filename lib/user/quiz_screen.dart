import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:provider/provider.dart';
import '../provider/theme.dart';

class QuizScreen extends StatefulWidget {
  final List<dynamic> vocabs; // Vocab List
  final int userTime; // စက္ကန့်
  final int limitCount; // User ရွေးလိုက်သော အပုဒ်ရေ

  const QuizScreen({
    super.key,
    required this.vocabs,
    required this.userTime,
    this.limitCount = 20,
  });

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  final FlutterTts _flutterTts = FlutterTts();
  final supabase = Supabase.instance.client;
  final AudioPlayer _audioPlayer = AudioPlayer();

  int _currentIndex = 0;
  int _score = 0;
  late int _timerValue;
  Timer? _timer;
  List<String> _options = [];

  String _selectedAnswer = "";
  bool _isAnswered = false;
  
  // Flattened Question List
  List<Map<String, dynamic>> _flatQuizList = [];
  List<Map<String, dynamic>> _wrongQuestions = [];

  @override
  void initState() {
    super.initState();
    _initTts();
    _prepareQuestions();
  }

  // ၁။ စာကြောင်းများကို တစ်ကြောင်းချင်းစီ ဖြန့်ထုတ်ပြီး အပုဒ်ရေ အတိအကျ ဖြတ်ယူခြင်း
  void _prepareQuestions() {
    List<Map<String, dynamic>> allAvailableSentences = [];

    for (var vocab in widget.vocabs) {
      final List sentences = vocab['example_sentences'] ?? [];
      for (var ex in sentences) {
        allAvailableSentences.add({
          'word': vocab['word'],
          'furigana': vocab['furigana'] ?? vocab['word'],
          'romaji': vocab['romaji'] ?? "",
          'meaning_myanmar': vocab['meaning_myanmar'] ?? "",
          'sentence': ex['s'] ?? "",
          'translation': ex['m'] ?? "",
          'keyword': ex['k'] ?? vocab['word'],
          'note': ex['note'] ?? "",
          'level': vocab['level'] ?? 'N/A',
        });
      }
    }

    // ရောမွှေမယ်
    allAvailableSentences.shuffle();

    // User ရွေးလိုက်တဲ့ အပုဒ်ရေအတိုင်း အတိအကျ ယူမယ်
    setState(() {
      _flatQuizList = allAvailableSentences.take(widget.limitCount).toList();
    });

    if (_flatQuizList.isNotEmpty) {
      _startNextQuestion();
    }
  }

  void _initTts() async {
    await _flutterTts.setLanguage("ja-JP");
    await _flutterTts.setSpeechRate(0.5);
  }

  void _speak(String text) async {
    if (text.isNotEmpty) await _flutterTts.speak(text);
  }

  void _playSound(bool isCorrect) async {
    try {
      String soundPath = isCorrect ? 'sounds/correct.mp3' : 'sounds/wrong.mp3';
      await _audioPlayer.stop();
      await _audioPlayer.play(AssetSource(soundPath));
    } catch (e) {
      debugPrint("Audio Error: $e");
    }
  }

  // ၂။ မေးခွန်းအသစ် စတင်ခြင်း
  void _startNextQuestion() {
    if (!mounted) return;

    setState(() {
      _timerValue = widget.userTime;
      _isAnswered = false;
      _selectedAnswer = "";
    });

    _generateOptions();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        if (_timerValue > 0) {
          _timerValue--;
        } else {
          _timer?.cancel();
          _checkAnswer(""); // အချိန်ပြည့်သွားလျှင် အမှားဟု သတ်မှတ်
        }
      });
    });
  }

  // ၃။ အဖြေရွေးချယ်စရာများ ထုတ်ပေးခြင်း
  void _generateOptions() {
  final current = _flatQuizList[_currentIndex];
  String correctAns = current['furigana'];

  // ၁။ လက်ရှိ Quiz ထဲမှာပါတဲ့ အခြားစာလုံးတွေရဲ့ ဖတ်ပုံကို အရင်ယူမယ်
  Set<String> wrongOptionsSet = {};

  // ၂။ မူရင်း Vocab list တစ်ခုလုံးထဲက အဖြေမှားတွေကို အရင်နှိုက်မယ်
  for (var v in widget.vocabs) {
    String f = (v['furigana'] ?? v['word']).toString();
    if (f != correctAns) {
      wrongOptionsSet.add(f);
    }
  }

  // ၃။ (အရေးကြီး) အကယ်၍ အဖြေမှားက ၃ ခု မပြည့်သေးရင်...
  // ကျန်တဲ့စာလုံးတွေကို ဂျပန်စာ အခြေခံ စကားလုံးတွေနဲ့ အစားထိုးဖြည့်မယ် (Dummy data မဟုတ်ဘဲ)
  List<String> fillers = ["食べる", "行く", "見る", "くる", "いい", "する", "読む", "書く"];
  int fillerIndex = 0;
  
  while (wrongOptionsSet.length < 3 && fillerIndex < fillers.length) {
    if (fillers[fillerIndex] != correctAns) {
      wrongOptionsSet.add(fillers[fillerIndex]);
    }
    fillerIndex++;
  }

  // ၄။ Shuffle လုပ်ပြီး အဖြေ ၄ ခု ထုတ်မယ်
  List<String> finalWrongOptions = wrongOptionsSet.toList();
  finalWrongOptions.shuffle();

  setState(() {
    _options = [correctAns, ...finalWrongOptions.take(3)];
    _options.shuffle();
  });
}

  void _checkAnswer(String selected) {
    if (_isAnswered) return;
    _timer?.cancel();

    final current = _flatQuizList[_currentIndex];
    bool isCorrect = selected == current['furigana'];

    setState(() {
      _selectedAnswer = selected;
      _isAnswered = true;
      if (isCorrect) {
        _score++;
      } else {
        _wrongQuestions.add(current);
      }
    });

    _playSound(isCorrect);

    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      if (_currentIndex < _flatQuizList.length - 1) {
        setState(() {
          _currentIndex++;
          _startNextQuestion();
        });
      } else {
        _showResult();
      }
    });
  }

  Future<void> _saveQuizResult() async {
    final user = supabase.auth.currentUser;
    if (user == null || _flatQuizList.isEmpty) return;

    final double percentage = (_score / _flatQuizList.length) * 100;

    try {
      await supabase.from('quiz_results').insert({
        'user_id': user.id,
        'level': _flatQuizList[0]['level'],
        'score': _score,
        'total_questions': _flatQuizList.length,
        'percentage': percentage.roundToDouble(),
      });
    } catch (e) {
      debugPrint("DB Save Error: $e");
    }
  }

  void _showResult() {
    _saveQuizResult();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('စစ်ဆေးမှုပြီးဆုံးပါပြီ', textAlign: TextAlign.center),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.emoji_events, color: Colors.orange, size: 60),
            const SizedBox(height: 15),
            Text('ရမှတ်: $_score / ${_flatQuizList.length}',
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          if (_wrongQuestions.isNotEmpty)
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(
                  builder: (context) => ReviewPage(wrongQuestions: _wrongQuestions)));
              },
              child: const Text('မှားတာတွေပြန်ကြည့်မယ်'),
            ),
          TextButton(onPressed: () {
            Navigator.pop(context);
            Navigator.pop(context);
          }, child: const Text('ပိတ်မည်')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_flatQuizList.isEmpty) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    final current = _flatQuizList[_currentIndex];
    final userColor = Provider.of<ThemeProvider>(context).userColor;

    return Scaffold(
      appBar: AppBar(
        title: Text('အချိန်ကျန်: $_timerValue s'),
        centerTitle: true,
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 20),
              child: Text("${_currentIndex + 1} / ${_flatQuizList.length}",
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          )
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 20),
            _buildQuestionArea(current, userColor),
            const SizedBox(height: 30),
            ..._options.map((opt) => _buildOptionButton(opt, current['furigana'])),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionArea(Map<String, dynamic> data, Color userColor) {
    String rawSentence = data['sentence'];
    String keyword = data['keyword'];
    List<String> parts = rawSentence.split(keyword);

    return Column(
      children: [
        Text("အရောင်ပြောင်းထားသော စာလုံး၏ ဖတ်ပုံကို ရွေးပါ",
            style: TextStyle(color: userColor, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(25),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, 5))],
              border: Border.all(color: userColor.withOpacity(0.2)),
            ),
            child: Column(
              children: [
                RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: TextStyle(
                      fontSize: 24,
                      height: 1.6,
                      fontWeight: FontWeight.w500,
                      color: Theme.of(context).textTheme.bodyLarge?.color,
                    ),
                    children: [
                      if (parts.isNotEmpty) TextSpan(text: parts[0]),
                      TextSpan(
                        text: keyword,
                        style: TextStyle(
                          color: userColor,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          backgroundColor: userColor.withOpacity(0.1),
                        ),
                      ),
                      if (parts.length > 1) TextSpan(text: parts[1]),
                    ],
                  ),
                ),
                if (_isAnswered) ...[
                  const Divider(height: 30),
                  Text(data['translation'],
                      style: const TextStyle(fontSize: 18, color: Colors.blueGrey)),
                  if (data['note'].toString().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text("💡 ${data['note']}",
                          style: const TextStyle(fontSize: 14, color: Colors.orange, fontWeight: FontWeight.bold)),
                    ),
                ]
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        IconButton(
          icon: Icon(Icons.volume_up, color: userColor, size: 45),
          onPressed: () => _speak(rawSentence),
        ),
      ],
    );
  }

  Widget _buildOptionButton(String opt, String correctAns) {
    final userColor = Provider.of<ThemeProvider>(context).userColor;
    Color btnColor = userColor;
    Color txtColor = Colors.white;

    if (_isAnswered) {
      if (opt == correctAns) {
        btnColor = Colors.green;
      } else if (opt == _selectedAnswer) {
        btnColor = Colors.red;
      } else {
        btnColor = Colors.grey.shade300;
        txtColor = Colors.grey;
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 35, vertical: 8),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: btnColor,
          foregroundColor: txtColor,
          minimumSize: const Size(double.infinity, 65),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        ),
        onPressed: () => _checkAnswer(opt),
        child: Text(opt, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _flutterTts.stop();
    _audioPlayer.dispose();
    super.dispose();
  }
}

// ၄။ မှားခဲ့သော မေးခွန်းများကို ပြန်လည်ကြည့်ရှုရန် Page
class ReviewPage extends StatelessWidget {
  final List<Map<String, dynamic>> wrongQuestions;
  const ReviewPage({super.key, required this.wrongQuestions});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("မှားခဲ့သော ဝါကျများ")),
      body: ListView.builder(
        itemCount: wrongQuestions.length,
        itemBuilder: (context, index) {
          final item = wrongQuestions[index];
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
            child: ListTile(
              title: Text(item['sentence'], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              subtitle: Text("အဖြေမှန်: ${item['furigana']}\nအဓိပ္ပာယ်: ${item['translation']}"),
              trailing: const Icon(Icons.error_outline, color: Colors.red),
            ),
          );
        },
      ),
    );
  }
}