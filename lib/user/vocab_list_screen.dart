import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import 'quiz_screen.dart';
import '../user/quiz_history.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'vocab_detail_screen.dart';
import '../provider/theme.dart';
import './user_listening_list.dart';

class VocabListScreen extends StatefulWidget {
  final String level;
  const VocabListScreen({super.key, required this.level});

  @override
  State<VocabListScreen> createState() => _VocabListScreenState();
}

class _VocabListScreenState extends State<VocabListScreen> {
  final supabase = Supabase.instance.client;
  final FlutterTts flutterTts = FlutterTts();
  
  List<dynamic> _allVocabs = [];      
  List<dynamic> _filteredVocabs = []; 
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchData();
    _initTts();
  }

  // TTS Engine ကို စတင်ပြင်ဆင်ရန်
  Future<void> _initTts() async {
    await flutterTts.setLanguage("ja-JP"); // ဂျပန်ဘာသာ သတ်မှတ်ခြင်း
    await flutterTts.setSpeechRate(0.4);   // အသံနှုန်း
    await flutterTts.setPitch(1.0);        // အနိမ့်အမြင့်
  }

  Future<void> _fetchData() async {
    try {
      final data = await supabase
          .from('vocabulary')
          .select()
          .eq('level', widget.level)
          .order('word', ascending: true);
      
      setState(() {
        _allVocabs = data;
        _filteredVocabs = data;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error fetching data: $e");
      setState(() => _isLoading = false);
    }
  }

  void _filterSearch(String query) {
    setState(() {
      _filteredVocabs = _allVocabs
          .where((v) =>
              v['word'].toString().toLowerCase().contains(query.toLowerCase()) ||
              v['meaning_myanmar'].toString().toLowerCase().contains(query.toLowerCase()))
          .toList();
    });
  }

  Future<void> _speak(String text) async {
    if (text.isNotEmpty) {
      await flutterTts.speak(text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final userColor = Provider.of<ThemeProvider>(context).userColor;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: userColor,
        iconTheme: const IconThemeData(color: Colors.white),
        title: TextField(
          controller: _searchController,
          style: const TextStyle(color: Colors.white, fontSize: 18),
          decoration: const InputDecoration(
            hintText: "စာလုံးရှာရန်...",
            hintStyle: TextStyle(color: Colors.white70),
            border: InputBorder.none,
            prefixIcon: Icon(Icons.search, color: Colors.white),
          ),
          onChanged: _filterSearch,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history, color: Colors.white),
            onPressed: () {
              Navigator.push(
                context, 
                MaterialPageRoute(builder: (context) => const QuizHistoryScreen())
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _filteredVocabs.isEmpty
              ? const Center(child: Text("စာလုံးမရှိသေးပါ"))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  itemCount: _filteredVocabs.length,
                  itemBuilder: (context, index) {
                    final item = _filteredVocabs[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 2,
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                        title: Text(
                          item['word'] ?? "",
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: userColor),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Furigana: ${item['furigana'] ?? ""}", style: const TextStyle(color: Colors.grey)),
                            Text("Romaji: ${item['romaji'] ?? ""}", style: const TextStyle(fontStyle: FontStyle.italic)),
                            const SizedBox(height: 5),
                            Text(item['meaning_myanmar'] ?? "",
                                style: TextStyle(fontSize: 16, color: userColor.withOpacity(0.8))),
                          ],
                        ),
                        trailing: IconButton(
                          icon: Icon(Icons.volume_up, color: userColor, size: 28),
                          onPressed: () => _speak(item['word'] ?? ""),
                        ),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => VocabDetailScreen(vocab: item),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: userColor,
        label: const Text('Quiz စဖြေမယ်', style: TextStyle(color: Colors.white)),
        icon: const Icon(Icons.play_arrow, color: Colors.white),
        onPressed: () => _showTimerDialog(userColor),
      ),
    );
  }

  void _showTimerDialog(Color mainColor) {
  TextEditingController timerController = TextEditingController(text: "15");
  TextEditingController countController = TextEditingController(text: "20");

  // စုစုပေါင်း စာကြောင်းအရေအတွက်ကို အရင်တွက်ကြည့်မယ်
  int totalSentences = 0;
  for (var v in _allVocabs) {
    if (v['example_sentences'] != null) {
      totalSentences += (v['example_sentences'] as List).length;
    }
  }

  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      title: const Text("Quiz Settings"),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text("စုစုပေါင်းစာကြောင်း: $totalSentences ပုဒ် ရှိသည်"),
          const SizedBox(height: 15),
          TextField(
            controller: timerController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: "စက္ကန့် (၁ ပုဒ်စာ)", border: OutlineInputBorder()),
          ),
          const SizedBox(height: 15),
          TextField(
            controller: countController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: "ဖြေဆိုမည့် စာကြောင်းရေ", border: OutlineInputBorder()),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text("ပယ်ဖျက်")),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: mainColor),
          onPressed: () {
            int enteredTime = int.tryParse(timerController.text) ?? 15;
            int requestedCount = int.tryParse(countController.text) ?? 20;

            // --- Logic အသစ်- စာကြောင်းအရေအတွက်အတိုင်း Vocab များကို စုစည်းခြင်း ---
            List<dynamic> shuffledVocabs = List.from(_allVocabs)..shuffle();
            List<dynamic> selectedForQuiz = [];
            int currentSentenceCount = 0;

            for (var vocab in shuffledVocabs) {
              if (currentSentenceCount >= requestedCount) break;

              var sentences = vocab['example_sentences'] as List? ?? [];
              if (sentences.isNotEmpty) {
                selectedForQuiz.add(vocab);
                currentSentenceCount += sentences.length; 
                // မှတ်ချက်- Vocab တစ်ခုမှာ စာကြောင်း ၅ ကြောင်းပါရင် ၅ ကြောင်းလုံး Quiz ထဲ ပါသွားပါမယ်
              }
            }

            Navigator.pop(context);
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => QuizScreen(
                  vocabs: selectedForQuiz, 
                  userTime: enteredTime,
                  limitCount: requestedCount, // အရေအတွက်ကိုပါ ပို့ပေးမယ်
                ),
              ),
            );
          },
          child: const Text("စမယ်", style: TextStyle(color: Colors.white)),
        )
      ],
    ),
  );
}
}