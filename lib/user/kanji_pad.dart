import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_mlkit_digital_ink_recognition/google_mlkit_digital_ink_recognition.dart' as ml;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../provider/theme.dart';

class KanjiPadScreen extends StatefulWidget {
  const KanjiPadScreen({super.key});

  @override
  State<KanjiPadScreen> createState() => _KanjiPadScreenState();
}

class _KanjiPadScreenState extends State<KanjiPadScreen> {
  final ml.Ink _ink = ml.Ink();
  late ml.DigitalInkRecognizer _recognizer;
  final ml.DigitalInkRecognizerModelManager _modelManager = ml.DigitalInkRecognizerModelManager();
  
  List<Map<String, dynamic>> _searchResults = [];
  bool _isLoading = false;
  bool _isModelDownloaded = false;

  @override
  void initState() {
    super.initState();
    _recognizer = ml.DigitalInkRecognizer(languageCode: 'ja');
    _checkAndDownloadModel();
  }

  @override
  void dispose() {
    _recognizer.close();
    super.dispose();
  }

  Future<void> _checkAndDownloadModel() async {
    final bool isDownloaded = await _modelManager.isModelDownloaded('ja');
    if (!isDownloaded) {
      await _modelManager.downloadModel('ja');
    }
    if (mounted) setState(() => _isModelDownloaded = true);
  }

  // ၁။ လက်ရေးကို Candidates ၅ ခုလုံး ယူမယ်
  Future<void> _recognizeAndSearch() async {
    if (_ink.strokes.isEmpty) return;
    try {
      final candidates = await _recognizer.recognize(_ink);
      if (candidates.isNotEmpty) {
        // ထိပ်ဆုံးက အဖြစ်နိုင်ဆုံး ၅ ခုကို ယူမယ်
        List<String> terms = candidates.take(5).map((c) => c.text).toList();
        _searchInSupabase(terms);
      }
    } catch (e) {
      debugPrint("Recognition Error: $e");
    }
  }

  // ၂။ Database မှာ Loop ပတ်ပြီး Fuzzy Search လုပ်မယ်
  Future<void> _searchInSupabase(List<String> terms) async {
    setState(() => _isLoading = true);
    try {
      List<Map<String, dynamic>> finalResults = [];
      Set<dynamic> seenIds = {}; // Duplicate တွေ မပါလာအောင် စစ်ဖို့

      // Term တစ်ခုချင်းစီကို Database မှာ ilike နဲ့ လိုက်ရှာမယ်
      for (String term in terms) {
        final data = await Supabase.instance.client
            .from('vocabulary')
            .select()
            // ilike နဲ့ %term% ကိုသုံးထားလို့ နည်းနည်းတူတာနဲ့ ပေါ်လာမှာပါ
            .or('word.ilike.%$term%,furigana.ilike.%$term%') 
            .limit(10); // တစ်ခုချင်းစီအတွက် အများဆုံး ၁၀ ခုစီပဲ ယူမယ်

        if (data != null) {
          for (var item in data) {
            if (!seenIds.contains(item['id'])) {
              finalResults.add(item);
              seenIds.add(item['id']);
            }
          }
        }
      }

      // Ranking: AI ကပေးတဲ့ terms တွေနဲ့ အနီးစပ်ဆုံးတူတဲ့ စကားလုံးကို အပေါ်ပို့မယ်
      finalResults.sort((a, b) {
        // term တစ်ခုခုနဲ့ အတိအကျတူရင် အပေါ်ဆုံးရောက်စေချင်လို့ပါ
        bool exactA = terms.contains(a['word']);
        bool exactB = terms.contains(b['word']);
        if (exactA && !exactB) return -1;
        if (!exactA && exactB) return 1;
        return 0;
      });

      setState(() {
        _searchResults = finalResults;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Supabase Error: $e");
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final userColor = Provider.of<ThemeProvider>(context).userColor;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Kanji Handwriting Search"),
        backgroundColor: userColor,
        foregroundColor: Colors.white,
      ),
      body: !_isModelDownloaded 
        ? const Center(child: CircularProgressIndicator())
        : Column(
            children: [
              Container(
                height: 300,
                width: double.infinity,
                margin: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: userColor, width: 2),
                  borderRadius: BorderRadius.circular(15),
                  color: Colors.white,
                  boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
                ),
                child: GestureDetector(
                  onPanStart: (details) => setState(() => _ink.strokes.add(ml.Stroke())),
                  onPanUpdate: (details) {
                    setState(() {
                      final pos = details.localPosition;
                      _ink.strokes.last.points.add(ml.StrokePoint(
                        x: pos.dx, 
                        y: pos.dy, 
                        t: DateTime.now().millisecondsSinceEpoch
                      ));
                    });
                  },
                  onPanEnd: (_) => _recognizeAndSearch(),
                  child: CustomPaint(
                    painter: SignaturePainter(_ink, userColor),
                    size: Size.infinite,
                  ),
                ),
              ),
              
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton.icon(
                    onPressed: () => setState(() { _ink.strokes.clear(); _searchResults.clear(); }),
                    icon: const Icon(Icons.refresh),
                    label: const Text("Clear"),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
                  ),
                ],
              ),
              const Divider(height: 30),
              Expanded(
                child: _isLoading 
                  ? const Center(child: CircularProgressIndicator())
                  : _searchResults.isEmpty 
                    ? const Center(child: Text("ရှာမတွေ့ပါ သေချာပြန်ရေးကြည့်ပါ"))
                    : ListView.builder(
                        itemCount: _searchResults.length,
                        itemBuilder: (context, index) {
                          final item = _searchResults[index];
                          return Card(
                            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                            child: ListTile(
                              title: Text(item['word'] ?? "", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                              subtitle: Text(item['meaning_myanmar'] ?? ""),
                              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (context) => WordDetailScreen(vocab: item)),
                                );
                              },
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
    );
  }
}

class WordDetailScreen extends StatefulWidget {
  final Map<String, dynamic> vocab;
  const WordDetailScreen({super.key, required this.vocab});

  @override
  State<WordDetailScreen> createState() => _WordDetailScreenState();
}

class _WordDetailScreenState extends State<WordDetailScreen> {
  final FlutterTts _flutterTts = FlutterTts();

  @override
  void initState() {
    super.initState();
    _initTts();
  }

  // TTS Setting ကို သီးသန့် function နဲ့ ခေါ်ပေးရပါတယ်
  Future<void> _initTts() async {
    await _flutterTts.setLanguage("ja-JP");
    await _flutterTts.setSpeechRate(0.4); // အသံထွက်ကို နည်းနည်းနှေးပေးထားပါတယ်
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);
  }

  Future<void> _speak(String text) async {
    if (text.isNotEmpty) {
      await _flutterTts.speak(text);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Example sentences တွေကို ပိုမိုခိုင်မာစွာ decode လုပ်ခြင်း
    List<dynamic> examples = [];
    var rawExamples = widget.vocab['example_sentences'];
    
    if (rawExamples != null) {
      if (rawExamples is String) {
        try {
          examples = jsonDecode(rawExamples);
        } catch (e) {
          debugPrint("JSON Decode Error: $e");
        }
      } else if (rawExamples is List) {
        examples = rawExamples;
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Detail Info")),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.vocab['word'] ?? "", style: const TextStyle(fontSize: 45, fontWeight: FontWeight.bold)),
                    Text(widget.vocab['furigana'] ?? "", style: const TextStyle(fontSize: 22, color: Colors.blueGrey)),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.volume_up, size: 45, color: Colors.blue),
                onPressed: () => _speak(widget.vocab['word'] ?? ""),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Text(widget.vocab['meaning_myanmar'] ?? "", style:  TextStyle(fontSize: 24, color:Provider.of<ThemeProvider>(context).userColor)),
          
          const Divider(height: 50, thickness: 1),
          const Text("Example Sentences", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.blue)),
          const SizedBox(height: 15),

          if (examples.isEmpty) 
            const Text("ဥပမာစာကြောင်းမရှိပါ။", style: TextStyle(color: Colors.grey)),

          ...examples.map((ex) {
            // ex က Map ဟုတ်မဟုတ် ထပ်စစ်ပါတယ်
            String sentence = ex is Map ? (ex['s'] ?? "") : "";
            String meaning = ex is Map ? (ex['m'] ?? "") : "";

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                title: Text(sentence, style: const TextStyle(fontSize: 18)),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 8.0), 
                  child: Text(meaning, style:  TextStyle(color:Provider.of<ThemeProvider>(context).userColor)),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.play_circle_fill, color: Colors.blue, size: 30),
                  onPressed: () => _speak(sentence),
                ),
              ),
            );
          }).toList(),
        ],
      ),
    );
  }
}

class SignaturePainter extends CustomPainter {
  final ml.Ink ink;
  final Color color;
  SignaturePainter(this.ink, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 5.0;

    for (final stroke in ink.strokes) {
      for (int i = 0; i < stroke.points.length - 1; i++) {
        canvas.drawLine(
          Offset(stroke.points[i].x, stroke.points[i].y),
          Offset(stroke.points[i + 1].x, stroke.points[i + 1].y),
          paint,
        );
      }
    }
  }
  @override
  bool shouldRepaint(SignaturePainter oldDelegate) => true;
}