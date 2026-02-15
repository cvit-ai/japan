import 'package:flutter/material.dart';
import 'package:google_mlkit_digital_ink_recognition/google_mlkit_digital_ink_recognition.dart' as ml;
import 'package:provider/provider.dart';
import 'package:flutter_tts/flutter_tts.dart'; 
import '../provider/theme.dart';

class KanjiPadScreen extends StatefulWidget {
  final String? targetKanji;
  const KanjiPadScreen({super.key, this.targetKanji});

  @override
  State<KanjiPadScreen> createState() => _KanjiPadScreenState();
}

class _KanjiPadScreenState extends State<KanjiPadScreen> {
  final ml.Ink _ink = ml.Ink();
  late ml.DigitalInkRecognizer _recognizer;
  final ml.DigitalInkRecognizerModelManager _modelManager = ml.DigitalInkRecognizerModelManager();
  final FlutterTts _flutterTts = FlutterTts();

  bool _isModelDownloaded = false;
  String _status = "Checking Model..."; 
  double _accuracy = 0.0;
  String _recognizedText = "";

  // --- Kanji Dictionary (မြန်မာအဓိပ္ပာယ်များ) ---
  final Map<String, String> kanjiData = {
    '一': 'တစ်ခု', '二': 'နှစ်ခု', '三': 'သုံးခု', '四': 'လေးခု', '五': 'ငါးခု',
    '六': 'ခြောက်ခု', '七': 'ခုနစ်ခု', '八': 'ရှစ်ခု', '九': 'ကိုးခု', '十': 'ဆယ်ခု',
    '人': 'လူ', '子': 'ကလေး', '女': 'မိန်းကလေး', '男': 'ယောက်ျားလေး',
    '日': 'နေ့/နေ', '月': 'လ', '火': 'မီး', '水': 'ရေ', '木': 'သစ်သား',
    '大': 'ကြီးသော', '小': 'ငယ်သော', '本': 'စာအုပ်/မူလ', '学': 'ပညာသင်ကြားခြင်း',
    '先': 'အရင်/ရှေ့', '生': 'မွေးဖွားခြင်း/ရှင်သန်ခြင်း', '何': 'ဘာလဲ',
  };

  @override
  void initState() {
    super.initState();
    _recognizer = ml.DigitalInkRecognizer(languageCode: 'ja');
    _initModel();
  }

  @override
  void dispose() {
    _recognizer.close();
    _flutterTts.stop();
    super.dispose();
  }

  Future<void> _speak(String text) async {
    if (text.isEmpty || text == "-") return;
    await _flutterTts.setLanguage("ja-JP");
    await _flutterTts.setPitch(1.0);
    await _flutterTts.speak(text);
  }

  // အဓိပ္ပာယ် ရှာပေးသည့် Helper Function
  String _getMeaning(String kanji) {
    if (kanji.isEmpty || kanji == "-") return "";
    return kanjiData[kanji] ?? "အဓိပ္ပာယ် ရှာမတွေ့ပါ";
  }

  Future<void> _initModel() async {
    try {
      final isDown = await _modelManager.isModelDownloaded('ja');
      if (!isDown) {
        setState(() => _status = "Downloading Model...");
        await _modelManager.downloadModel('ja');
      }
      if (mounted) {
        setState(() {
          _isModelDownloaded = true;
          _status = "Model Ready ✅";
        });
      }
    } catch (e) {
      if (mounted) setState(() => _status = "Error: $e");
    }
  }

  Future<void> _processWriting() async {
    if (_ink.strokes.isEmpty || !_isModelDownloaded) return;
    try {
      final candidates = await _recognizer.recognize(_ink);
      if (candidates.isNotEmpty) {
        String topResult = candidates.first.text;
        double score = 0.0;

        if (widget.targetKanji != null) {
          int index = candidates.take(5).toList().indexWhere((c) => c.text == widget.targetKanji);
          if (index == 0) {
            score = 100.0;
          } else if (index != -1) {
            score = 80.0;
          }
        }

        if (mounted) {
          setState(() {
            _recognizedText = topResult;
            _accuracy = score;
          });
        }
      }
    } catch (e) {
      debugPrint("Recognition Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final userColor = Provider.of<ThemeProvider>(context).userColor;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF121212) : Colors.white,
      appBar: AppBar(
        title: Text("လေ့ကျင့်ခန်း: ${widget.targetKanji ?? ''}"),
        backgroundColor: userColor,
        foregroundColor: Colors.white,
        actions: [
          if (widget.targetKanji != null)
            IconButton(
              onPressed: () => _speak(widget.targetKanji!),
              icon: const Icon(Icons.volume_up),
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 10),
            Text(_status, style: TextStyle(color: _isModelDownloaded ? Colors.green : Colors.red, fontWeight: FontWeight.w500)),
            
            // --- ၁။ Target Kanji Meaning Card ---
            if (widget.targetKanji != null)
              Container(
                margin: const EdgeInsets.all(15),
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
                decoration: BoxDecoration(
                  color: userColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: userColor.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.lightbulb, color: userColor),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        "အဓိပ္ပာယ်: ${_getMeaning(widget.targetKanji!)}",
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
                      ),
                    ),
                  ],
                ),
              ),

            // Accuracy & Recognized Stats
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildStat("Accuracy", "${_accuracy.toStringAsFixed(0)}%", Colors.green),
                Column(
                  children: [
                    const Text("Recognized", style: TextStyle(fontSize: 12, color: Colors.grey)),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _recognizedText.isEmpty ? "-" : _recognizedText, 
                          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)
                        ),
                        if (_recognizedText.isNotEmpty)
                          IconButton(
                            onPressed: () => _speak(_recognizedText),
                            icon: Icon(Icons.play_circle_fill, color: userColor, size: 28),
                          ),
                      ],
                    ),
                    // --- ၂။ Recognized Meaning ---
                    if (_recognizedText.isNotEmpty)
                      Text(
                        "(${_getMeaning(_recognizedText)})",
                        style: TextStyle(fontSize: 12, color: userColor, fontStyle: FontStyle.italic),
                      ),
                  ],
                ),
              ],
            ),
            
            const SizedBox(height: 20),

            // --- WRITING PAD ---
            Center(
              child: Container(
                width: 300, height: 300,
                decoration: BoxDecoration(
                  border: Border.all(color: userColor, width: 2.5),
                  borderRadius: BorderRadius.circular(20),
                  color: isDark ? Colors.grey[900] : Colors.grey[50],
                ),
                child: Stack(
                  children: [
                    if (widget.targetKanji != null)
                      Center(
                        child: Text(
                          widget.targetKanji!,
                          style: TextStyle(
                            fontSize: 220,
                            color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05),
                          ),
                        ),
                      ),
                    Positioned.fill(
                      child: GestureDetector(
                        onPanStart: (d) => setState(() => _ink.strokes.add(ml.Stroke())),
                        onPanUpdate: (d) {
                          setState(() {
                            final pos = d.localPosition;
                            if (pos.dx >= 0 && pos.dx <= 300 && pos.dy >= 0 && pos.dy <= 300) {
                              _ink.strokes.last.points.add(ml.StrokePoint(
                                x: pos.dx, y: pos.dy, t: DateTime.now().millisecondsSinceEpoch,
                              ));
                            }
                          });
                          _processWriting();
                        },
                        onPanEnd: (d) => _processWriting(),
                        child: CustomPaint(
                          painter: SignaturePainter(_ink, isDark ? Colors.white : Colors.black87),
                          size: const Size(300, 300),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 30),

            ElevatedButton.icon(
              onPressed: () => setState(() {
                _ink.strokes.clear(); _accuracy = 0.0; _recognizedText = "";
              }),
              icon: const Icon(Icons.delete_outline),
              label: const Text("Clear Canvas", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent, foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey, letterSpacing: 1.1)),
        Text(value, style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: color)),
      ],
    );
  }
}

class SignaturePainter extends CustomPainter {
  final ml.Ink ink;
  final Color strokeColor;
  SignaturePainter(this.ink, this.strokeColor);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = strokeColor
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 8.0;

    for (final stroke in ink.strokes) {
      for (int i = 0; i < stroke.points.length - 1; i++) {
        canvas.drawLine(
          Offset(stroke.points[i].x, stroke.points[i].y),
          Offset(stroke.points[i+1].x, stroke.points[i+1].y),
          paint,
        );
      }
    }
  }
  @override
  bool shouldRepaint(SignaturePainter old) => true;
}