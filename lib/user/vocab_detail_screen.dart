import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:provider/provider.dart';
import '../provider/theme.dart';

class VocabDetailScreen extends StatelessWidget {
  final Map<String, dynamic> vocab;
  VocabDetailScreen({super.key, required this.vocab});

  final FlutterTts flutterTts = FlutterTts();

  Future<void> _speak(String text) async {
    await flutterTts.setLanguage("ja-JP");
    await flutterTts.speak(text);
  }

  @override
  Widget build(BuildContext context) {
    // Error Fixed: Provider ကနေ theme color ကို ဆွဲထုတ်ပါတယ်
    final themeProvider = Provider.of<ThemeProvider>(context);
    final userColor = Provider.of<ThemeProvider>(context).userColor;

    // example_sentences ကို List အနေနဲ့ ယူမယ်
    final List examples = vocab['example_sentences'] ?? [];

    return Scaffold(
      appBar: AppBar(
        title: Text(vocab['word']),
        backgroundColor:userColor, // AppBar အရောင်ပါ တစ်ခါတည်း ပြောင်းပေးလိုက်ပါတယ်
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // အပေါ်ဆုံးက စကားလုံးအကြီးကြီး
            Center(
              child: Column(
                children: [
                  Text(vocab['furigana'] ?? "", style: const TextStyle(fontSize: 18, color: Colors.grey)),
                  Text(
                    vocab['word'], 
                    style: TextStyle(fontSize: 45, fontWeight: FontWeight.bold, color: userColor),
                  ),
                  Text(vocab['romaji'] ?? "", style: const TextStyle(fontSize: 18, fontStyle: FontStyle.italic)),
                  const SizedBox(height: 10),
                  Text(
                    vocab['meaning_myanmar'] ?? "", 
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w500),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
            const Text("Example Sentences & Grammar Notes", 
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const Divider(),
            
            // စာကြောင်းများ ထုတ်ပြခြင်း
            ...examples.map((ex) => Card(
              margin: const EdgeInsets.symmetric(vertical: 10),
              color: userColor.withOpacity(0.1), 
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
                side: BorderSide(color: userColor.withOpacity(0.2)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(ex['s'] ?? "", 
                            style: TextStyle(fontSize: 18, color: userColor, fontWeight: FontWeight.bold)),
                        ),
                        IconButton(
                          icon: Icon(Icons.volume_up, color:userColor), 
                          onPressed: () => _speak(ex['s'] ?? ""),
                        ),
                      ],
                    ),
                    if (ex['note'] != null && ex['note'].toString().isNotEmpty) 
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.orange[100], 
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text("💡 ${ex['note']}", 
                          style: const TextStyle(fontSize: 14, color: Colors.brown, fontWeight: FontWeight.w500)),
                      ),
                    Text(ex['m'] ?? "", 
                      style: TextStyle(fontSize: 16, color: Theme.of(context).textTheme.bodyLarge?.color)),
                  ],
                ),
              ),
            )).toList(),
          ],
        ),
      ),
    );
  }
}