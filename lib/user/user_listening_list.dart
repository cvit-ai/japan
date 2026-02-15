import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:provider/provider.dart';
import 'package:audioplayers/audioplayers.dart'; 
import '../provider/theme.dart';

// --- Main Screen ---
class UserListeningScreen extends StatefulWidget {
  const UserListeningScreen({super.key});

  @override
  State<UserListeningScreen> createState() => _UserListeningScreenState();
}

class _UserListeningScreenState extends State<UserListeningScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final List<String> _levels = ['N5', 'N4', 'N3', 'N2', 'N1'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _levels.length, vsync: this);
  }

  void _showQuizSettings(String level, Color themeColor) {
    int selectedLimit = 5;
    int selectedSeconds = 30;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text("$level Quiz Settings"),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("ဖြေဆိုမည့် ပုဒ်ရေ"),
              DropdownButton<int>(
                isExpanded: true,
                value: selectedLimit,
                items: [5, 10, 15, 20, 30].map((e) => DropdownMenuItem(value: e, child: Text("$e ပုဒ်"))).toList(),
                onChanged: (val) => setDialogState(() => selectedLimit = val!),
              ),
              const SizedBox(height: 15),
              const Text("တစ်ပုဒ်လျှင် ပေးမည့်စက္ကန့်"),
              DropdownButton<int>(
                isExpanded: true,
                value: selectedSeconds,
                items: [15, 30, 45, 60, 90].map((e) => DropdownMenuItem(value: e, child: Text("$e စက္ကန့်"))).toList(),
                onChanged: (val) => setDialogState(() => selectedSeconds = val!),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text("ပယ်ဖျက်")),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: themeColor),
              onPressed: () async {
                final navigator = Navigator.of(context);
                final messenger = ScaffoldMessenger.of(context);
                navigator.pop(); 

                try {
                  final data = await Supabase.instance.client
                      .from('listening_practice')
                      .select()
                      .eq('level', level)
                      .not('question', 'is', null);

                  if (data.isEmpty) {
                    messenger.showSnackBar(const SnackBar(content: Text("မေးခွန်းများ မရှိသေးပါ")));
                  } else {
                    data.shuffle();
                    final quizList = data.take(selectedLimit).toList();
                    navigator.push(MaterialPageRoute(
                      builder: (context) => QuizPlayerPage(
                        questions: quizList, 
                        level: level, 
                        timerSeconds: selectedSeconds
                      )
                    ));
                  }
                } catch (e) {
                  messenger.showSnackBar(SnackBar(content: Text("Error: ${e.toString()}")));
                }
              },
              child: const Text("စတင်မည်", style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userColor = Provider.of<ThemeProvider>(context).userColor;
    return Scaffold(
      appBar: AppBar(
        title: const Text("Listening Practice"),
        backgroundColor: userColor,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          tabs: _levels.map((l) => Tab(text: l)).toList(),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: _levels.map((level) => ListeningListByLevel(level: level)).toList(),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showQuizSettings(_levels[_tabController.index], userColor),
        backgroundColor: Colors.orange,
        icon: const Icon(Icons.quiz, color: Colors.white),
        label: const Text("မေးခွန်းဖြေမည်", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }
}

// --- List Component ---
class ListeningListByLevel extends StatelessWidget {
  final String level;
  const ListeningListByLevel({super.key, required this.level});

  @override
  Widget build(BuildContext context) {
    final userColor = Provider.of<ThemeProvider>(context).userColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: Supabase.instance.client
          .from('listening_practice')
          .stream(primaryKey: ['id'])
          .eq('level', level)
          .order('created_at', ascending: false),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final lessons = snapshot.data!;
        if (lessons.isEmpty) return Center(child: Text("$level သင်ခန်းစာ မရှိသေးပါ"));

        return ListView.builder(
          itemCount: lessons.length,
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 80),
          itemBuilder: (context, index) {
            return Card(
              elevation: 2,
              margin: const EdgeInsets.symmetric(vertical: 6),
              color: isDark ? Colors.grey[900] : Colors.white,
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: userColor.withOpacity(0.1),
                  child: Icon(Icons.headset, color: userColor),
                ),
                title: Text(lessons[index]['title'] ?? "No Title", 
                  style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                subtitle: Text("Level: ${lessons[index]['level']}", 
                  style: TextStyle(color: isDark ? Colors.white60 : Colors.black54)),
                trailing: Icon(Icons.play_circle_fill, color: userColor, size: 30),
                onTap: () => Navigator.push(context, MaterialPageRoute(
                  builder: (context) => ListeningDetailPage(data: lessons[index])
                )),
              ),
            );
          },
        );
      },
    );
  }
}

// --- Detail Page ---
class ListeningDetailPage extends StatefulWidget {
  final Map<String, dynamic> data;
  const ListeningDetailPage({super.key, required this.data});

  @override
  State<ListeningDetailPage> createState() => _ListeningDetailPageState();
}

class _ListeningDetailPageState extends State<ListeningDetailPage> {
  final FlutterTts _flutterTts = FlutterTts();
  bool isPlaying = false;
  bool isPaused = false; // Pause ဖြစ်မဖြစ် မှတ်ရန်
  bool isPanelOpen = false;

  @override
  void initState() {
    super.initState();
    _initTts();
  }

  void _initTts() {
    // TTS ရဲ့ အခြေအနေတွေကို ခြေရာခံရန်
    _flutterTts.setStartHandler(() {
      setState(() {
        isPlaying = true;
        isPaused = false;
      });
    });

    _flutterTts.setCompletionHandler(() {
      setState(() {
        isPlaying = false;
        isPaused = false;
      });
    });

    _flutterTts.setPauseHandler(() {
      setState(() {
        isPlaying = false;
        isPaused = true;
      });
    });

    _flutterTts.setContinueHandler(() {
      setState(() {
        isPlaying = true;
        isPaused = false;
      });
    });

    _flutterTts.setErrorHandler((msg) {
      setState(() {
        isPlaying = false;
        isPaused = false;
      });
    });
  }

  @override
  void dispose() {
    _flutterTts.stop();
    super.dispose();
  }

  // အသံဖွင့်/ရပ် ပြုလုပ်သည့် Main Logic
  Future<void> _handlePlayPause() async {
    if (isPlaying) {
      // ဖွင့်နေရင် ခေတ္တရပ်မယ်
      await _flutterTts.pause();
    } else {
      // ရပ်ထားရင် (သို့) အစကဖွင့်မှာဆိုရင်
      await _flutterTts.setLanguage("ja-JP");
      await _flutterTts.setSpeechRate(0.4);
      // flutter_tts သည် pause ဖြစ်နေစဉ် speak ပြန်ခေါ်လျှင် 
      // ရောက်ရှိနေသော နေရာမှ အလိုအလျောက် ဆက်ပြောပါသည်။
      await _flutterTts.speak(widget.data['japanese_content'] ?? "");
    }
  }

  @override
  Widget build(BuildContext context) {
    final userColor = Provider.of<ThemeProvider>(context).userColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.data['title'] ?? "Lesson"),
        backgroundColor: userColor,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _buildTextBox("Japanese", widget.data['japanese_content'] ?? "", userColor, isDark),
            const SizedBox(height: 25),
            _buildTextBox("Myanmar", widget.data['myanmar_translation'] ?? "", userColor, isDark, isMm: true),
            const SizedBox(height: 120), 
          ],
        ),
      ),
      
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Audio Control Panel
          if (isPanelOpen)
            Container(
              margin: const EdgeInsets.only(bottom: 15),
              padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 12),
              decoration: BoxDecoration(
                color: isDark ? Colors.grey[850] : Colors.white,
                borderRadius: BorderRadius.circular(40),
                boxShadow: const [
                  BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 4))
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Play/Pause Button
                  GestureDetector(
                    onTap: _handlePlayPause,
                    child: Icon(
                      isPlaying ? Icons.pause_circle_filled : Icons.play_circle_filled,
                      size: 65,
                      color: userColor,
                    ),
                  ),
                  const SizedBox(width: 20),
                  // Stop Button
                  GestureDetector(
                    onTap: () async {
                      await _flutterTts.stop();
                      setState(() {
                        isPlaying = false;
                        isPaused = false;
                      });
                    },
                    child: const Icon(
                      Icons.stop_circle,
                      size: 65,
                      color: Colors.redAccent,
                    ),
                  ),
                ],
              ),
            ),
          
          // Toggle FAB
          FloatingActionButton.extended(
            onPressed: () => setState(() => isPanelOpen = !isPanelOpen),
            backgroundColor: isPanelOpen ? Colors.grey[700] : userColor,
            icon: Icon(isPanelOpen ? Icons.keyboard_arrow_down : Icons.headphones, color: Colors.white),
            label: Text(
              isPanelOpen ? "Hide Controls" : "Listen Lesson", 
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextBox(String label, String content, Color color, bool isDark, {bool isMm = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey)),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: isDark ? Colors.grey[900] : (isMm ? color.withOpacity(0.05) : Colors.white),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: color.withOpacity(0.1)),
          ),
          child: Text(
            content, 
            style: TextStyle(
              fontSize: 19, 
              height: 1.7, 
              color: isDark ? Colors.white : Colors.black87,
              fontFamily: isMm ? 'Pyidaungsu' : null, // Font ရှိလျှင် ထည့်ရန်
            ),
          ),
        ),
      ],
    );
  }
}

// --- Quiz Page with Audio Feedback ---
class QuizPlayerPage extends StatefulWidget {
  final List<dynamic> questions;
  final String level;
  final int timerSeconds;
  const QuizPlayerPage({super.key, required this.questions, required this.level, required this.timerSeconds});

  @override
  State<QuizPlayerPage> createState() => _QuizPlayerPageState();
}

class _QuizPlayerPageState extends State<QuizPlayerPage> {
  int currentIndex = 0;
  int score = 0;
  late int _seconds;
  Timer? _timer;
  bool _isAnswered = false;
  String? _selectedOption;
  final FlutterTts _tts = FlutterTts();
  final AudioPlayer _audioPlayer = AudioPlayer(); // Audio Player instance

  @override
  void initState() {
    super.initState();
    _seconds = widget.timerSeconds;
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_seconds > 0) {
        if (mounted) setState(() => _seconds--);
      } else {
        _handleAnswer(null); 
      }
    });
  }

  // အသံဖွင့်ရန် function
  Future<void> _playSound(bool isCorrect) async {
    String soundFile = isCorrect ? "sounds/correct.mp3" : "sounds/wrong.mp3";
    await _audioPlayer.stop(); // အရင်အသံကိုရပ်
    await _audioPlayer.play(AssetSource(soundFile));
  }

  void _handleAnswer(String? opt) {
    if (_isAnswered || !mounted) return;
    _timer?.cancel();
    
    bool isCorrect = opt == widget.questions[currentIndex]['correct_answer'];
    
    // အဖြေ မှန်/မှား အသံဖွင့်မည်
    _playSound(isCorrect);

    setState(() {
      _selectedOption = opt;
      _isAnswered = true;
      if (isCorrect) score++;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _tts.stop();
    _audioPlayer.dispose(); // Player ကို ပိတ်မည်
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.questions[currentIndex];
    final userColor = Provider.of<ThemeProvider>(context).userColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text("${widget.level} Quiz"),
        backgroundColor: userColor,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            LinearProgressIndicator(
              value: _seconds / widget.timerSeconds, 
              backgroundColor: isDark ? Colors.grey[800] : Colors.grey[200],
              valueColor: AlwaysStoppedAnimation<Color>(userColor),
            ),
            const SizedBox(height: 10),
            Text("အချိန်ကျန်: $_seconds s", 
              style: TextStyle(fontSize: 20, color: _seconds < 10 ? Colors.red : userColor, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            IconButton(
              icon: const Icon(Icons.volume_up, size: 80, color: Colors.orange),
              onPressed: () async {
                await _tts.setLanguage("ja-JP");
                await _tts.speak(q['japanese_content'] ?? "");
              },
            ),
            const SizedBox(height: 20),
            Text(q['question'] ?? "", 
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87), 
              textAlign: TextAlign.center),
            const SizedBox(height: 30),
            ...['A', 'B', 'C', 'D'].map((opt) {
              String? optText = q['option_${opt.toLowerCase()}'];
              if (optText == null || optText.isEmpty) return const SizedBox.shrink();

              bool isCorrect = _isAnswered && opt == q['correct_answer'];
              bool isWrong = _isAnswered && _selectedOption == opt && opt != q['correct_answer'];

              return Card(
                color: isCorrect ? Colors.green[700] : (isWrong ? Colors.red[700] : (isDark ? Colors.grey[900] : Colors.white)),
                child: ListTile(
                  leading: Text(opt, style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white70 : Colors.black54)),
                  title: Text(optText, style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
                  onTap: () => _handleAnswer(opt),
                ),
              );
            }),
            if (_isAnswered)
              Padding(
                padding: const EdgeInsets.only(top: 20),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: userColor,
                    minimumSize: const Size(double.infinity, 50)
                  ),
                  onPressed: () {
                    if (currentIndex < widget.questions.length - 1) {
                      setState(() {
                        currentIndex++;
                        _seconds = widget.timerSeconds;
                        _isAnswered = false;
                        _selectedOption = null;
                        _startTimer();
                      });
                    } else {
                      _showFinalResult();
                    }
                  },
                  child: const Text("ရှေ့ဆက်မည်", style: TextStyle(color: Colors.white, fontSize: 16)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showFinalResult() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text("ရလဒ်"),
        content: Text("စုစုပေါင်းရမှတ် - $score / ${widget.questions.length}"),
        actions: [
          TextButton(
            onPressed: () { 
              Navigator.pop(ctx); 
              Navigator.pop(context); 
            }, 
            child: const Text("အိုကေ")
          )
        ],
      ),
    );
  }
}