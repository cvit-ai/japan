import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import '../provider/theme.dart';

class AdminListeningPage extends StatefulWidget {
  const AdminListeningPage({super.key});

  @override
  State<AdminListeningPage> createState() => _AdminListeningPageState();
}

class _AdminListeningPageState extends State<AdminListeningPage> {
  // Controllers
  final _titleController = TextEditingController();
  final _jpController = TextEditingController();
  final _mmController = TextEditingController();
  final _qController = TextEditingController();
  final _optAController = TextEditingController();
  final _optBController = TextEditingController();
  final _optCController = TextEditingController();
  final _optDController = TextEditingController();
  final _correctAnsController = TextEditingController();

  bool _isLoading = false;
  String _selectedLevel = 'N5';
  String _searchQuery = '';
  final List<String> _levels = ['N5', 'N4', 'N3', 'N2', 'N1'];

  final String googleSheetUrl =
      "https://script.google.com/macros/s/AKfycbw1izXCaq-YCjzVmCUS8HKUJXHDNobUNqzgK4B7Q0yrHeczpkvF9Q9sKkEFAHcjGekD/exec";

  // ၁။ Manual သိမ်းဆည်းခြင်း (Title အထပ်မစစ်ဘဲ သိမ်းမည် သို့မဟုတ် Database unique constraint ပေါ်မူတည်မည်)
  Future<void> _saveManual() async {
    if (_jpController.text.isEmpty || _titleController.text.isEmpty) {
      _showSnackBar("ခေါင်းစဉ်နှင့် စာပိုဒ်ကို ဖြည့်ပေးပါ", Colors.orange);
      return;
    }
    setState(() => _isLoading = true);
    try {
      await Supabase.instance.client.from('listening_practice').insert({
        'title': _titleController.text,
        'japanese_content': _jpController.text,
        'myanmar_translation': _mmController.text,
        'level': _selectedLevel,
        'question': _qController.text.trim().isEmpty ? null : _qController.text,
        'option_a': _optAController.text,
        'option_b': _optBController.text,
        'option_c': _optCController.text,
        'option_d': _optDController.text,
        'correct_answer': _correctAnsController.text.toUpperCase(),
      });
      _clearFields();
      _showSnackBar("သင်ခန်းစာ အသစ် သိမ်းဆည်းပြီးပါပြီ", Colors.green);
    } catch (e) {
      _showSnackBar("Error: $e", Colors.red);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ၂။ Google Sheet Import (Duplicate Check & Question Clean Up)
  Future<void> _importFromSheet() async {
    setState(() => _isLoading = true);
    try {
      // Redirect handling with Client
      final client = http.Client();
      final request = http.Request('GET', Uri.parse(googleSheetUrl))..followRedirects = true;
      final streamedResponse = await client.send(request);
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        List<dynamic> data = jsonDecode(response.body);

        // လက်ရှိ database ထဲရှိ Title များကို ဆွဲထုတ်ပြီး ရှိပြီးသားဆိုလျှင် မထည့်ရန် စစ်ဆေးမည်
        final res = await Supabase.instance.client.from('listening_practice').select('title');
        final List<String> existingTitles = List<String>.from(res.map((item) => item['title'].toString()));

        final List<Map<String, dynamic>> uploadData = [];

        for (var item in data) {
          String title = item['title']?.toString() ?? "";
          
          // Title မရှိလျှင် သို့မဟုတ် ရှိပြီးသားဖြစ်လျှင် ကျော်သွားမည် (Duplicate prevent)
          if (title.isEmpty || existingTitles.contains(title)) continue;

          // မေးခွန်းကွက်လပ်ဖြစ်နေလျှင် null အဖြစ်ထားမည်
          String? question = (item['question'] == null || item['question'].toString().trim().isEmpty) 
              ? null : item['question'].toString();

          uploadData.add({
            'title': title,
            'japanese_content': item['japanese'],
            'myanmar_translation': item['myanmar'],
            'level': item['level'] ?? 'N5',
            'question': question,
            'option_a': item['a'],
            'option_b': item['b'],
            'option_c': item['c'],
            'option_d': item['d'],
            'correct_answer': item['answer']?.toString().toUpperCase(),
          });
        }

        if (uploadData.isNotEmpty) {
          await Supabase.instance.client.from('listening_practice').insert(uploadData);
          _showSnackBar("သင်ခန်းစာအသစ် ${uploadData.length} ခု Sync လုပ်ပြီးပါပြီ", Colors.green);
        } else {
          _showSnackBar("ထည့်သွင်းရန် သင်ခန်းစာအသစ် မတွေ့ပါ", Colors.orange);
        }
      }
    } catch (e) {
      _showSnackBar("Import Error: $e", Colors.red);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ၃။ ဒေတာဖျက်ခြင်း
  Future<void> _deleteLesson(dynamic id) async {
    bool confirm = await showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text("ဖျက်ရန် အတည်ပြုပါ"),
            content: const Text("ဤသင်ခန်းစာကို ဖျက်ပစ်ရန် သေချာပါသလား?"),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("မဖျက်တော့ပါ")),
              TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text("ဖျက်မည်", style: TextStyle(color: Colors.red))),
            ],
          ),
        ) ??
        false;

    if (confirm) {
      try {
        await Supabase.instance.client.from('listening_practice').delete().eq('id', id);
        _showSnackBar("ဖျက်သိမ်းပြီးပါပြီ", Colors.blueGrey);
      } catch (e) {
        _showSnackBar("Delete Error: $e", Colors.red);
      }
    }
  }

  // ၄။ Edit Dialog
  void _showEditDialog(Map<String, dynamic> lesson) {
    final editTitle = TextEditingController(text: lesson['title']);
    final editJp = TextEditingController(text: lesson['japanese_content']);
    final editMm = TextEditingController(text: lesson['myanmar_translation']);
    final editQ = TextEditingController(text: lesson['question']);
    final editA = TextEditingController(text: lesson['option_a']);
    final editB = TextEditingController(text: lesson['option_b']);
    final editC = TextEditingController(text: lesson['option_c']);
    final editD = TextEditingController(text: lesson['option_d']);
    final editCorrect = TextEditingController(text: lesson['correct_answer']);
    String editLevel = lesson['level'] ?? 'N5';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => Container(
          height: MediaQuery.of(context).size.height * 0.9,
          padding: EdgeInsets.only(
              left: 20, right: 20, top: 20, bottom: MediaQuery.of(context).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("ပြင်ဆင်ရန်", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close)),
                  ],
                ),
                const Divider(),
                DropdownButtonFormField<String>(
                  value: editLevel,
                  decoration: const InputDecoration(labelText: "JLPT Level"),
                  items: _levels.map((l) => DropdownMenuItem(value: l, child: Text(l))).toList(),
                  onChanged: (val) => setDialogState(() => editLevel = val!),
                ),
                TextField(controller: editTitle, decoration: const InputDecoration(labelText: "ခေါင်းစဉ်")),
                TextField(controller: editJp, maxLines: 3, decoration: const InputDecoration(labelText: "ဂျပန်စာပိုဒ်")),
                TextField(controller: editMm, maxLines: 3, decoration: const InputDecoration(labelText: "မြန်မာပြန်")),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Text("Quiz Section (Optional)", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                ),
                TextField(controller: editQ, decoration: const InputDecoration(labelText: "မေးခွန်း (မရှိလျှင် အလွတ်ထားပါ)")),
                Row(
                  children: [
                    Expanded(child: TextField(controller: editA, decoration: const InputDecoration(labelText: "Option A"))),
                    const SizedBox(width: 10),
                    Expanded(child: TextField(controller: editB, decoration: const InputDecoration(labelText: "Option B"))),
                  ],
                ),
                Row(
                  children: [
                    Expanded(child: TextField(controller: editC, decoration: const InputDecoration(labelText: "Option C"))),
                    const SizedBox(width: 10),
                    Expanded(child: TextField(controller: editD, decoration: const InputDecoration(labelText: "Option D"))),
                  ],
                ),
                TextField(controller: editCorrect, decoration: const InputDecoration(labelText: "အဖြေမှန် (A/B/C/D)")),
                const SizedBox(height: 20),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
                  onPressed: () async {
                    await Supabase.instance.client.from('listening_practice').update({
                      'title': editTitle.text,
                      'japanese_content': editJp.text,
                      'myanmar_translation': editMm.text,
                      'level': editLevel,
                      'question': editQ.text.trim().isEmpty ? null : editQ.text,
                      'option_a': editA.text,
                      'option_b': editB.text,
                      'option_c': editC.text,
                      'option_d': editD.text,
                      'correct_answer': editCorrect.text.toUpperCase(),
                    }).eq('id', lesson['id']);
                    Navigator.pop(ctx);
                    _showSnackBar("Update လုပ်ပြီးပါပြီ", Colors.green);
                  },
                  child: const Text("Update ပြုလုပ်မည်"),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showSnackBar(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: color, behavior: SnackBarBehavior.floating));
  }

  void _clearFields() {
    _titleController.clear(); _jpController.clear(); _mmController.clear();
    _qController.clear(); _optAController.clear(); _optBController.clear();
    _optCController.clear(); _optDController.clear(); _correctAnsController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final adminColor = Provider.of<ThemeProvider>(context).adminColor;

    return Scaffold(
      appBar: AppBar(title: const Text("Listening Manager"), backgroundColor: adminColor, foregroundColor: Colors.white),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  // --- Input Card ---
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.layers, size: 20, color: Colors.blue),
                              const SizedBox(width: 10),
                              DropdownButton<String>(
                                value: _selectedLevel,
                                items: _levels.map((l) => DropdownMenuItem(value: l, child: Text(l))).toList(),
                                onChanged: (val) => setState(() => _selectedLevel = val!),
                              ),
                            ],
                          ),
                          TextField(controller: _titleController, decoration: const InputDecoration(labelText: "Lesson Title", isDense: true)),
                          TextField(controller: _jpController, maxLines: 2, decoration: const InputDecoration(labelText: "Japanese Content", isDense: true)),
                          TextField(controller: _mmController, maxLines: 2, decoration: const InputDecoration(labelText: "Myanmar Translation", isDense: true)),
                          const SizedBox(height: 10),
                          const Text("Quiz Options (မေးခွန်းရှိမှဖြည့်ပါ)", style: TextStyle(fontSize: 12, color: Colors.blue, fontWeight: FontWeight.bold)),
                          TextField(controller: _qController, decoration: const InputDecoration(labelText: "Question", isDense: true)),
                          Row(
                            children: [
                              Expanded(child: TextField(controller: _optAController, decoration: const InputDecoration(labelText: "A", isDense: true))),
                              const SizedBox(width: 5),
                              Expanded(child: TextField(controller: _optBController, decoration: const InputDecoration(labelText: "B", isDense: true))),
                              const SizedBox(width: 5),
                              Expanded(child: TextField(controller: _optCController, decoration: const InputDecoration(labelText: "C", isDense: true))),
                              const SizedBox(width: 5),
                              Expanded(child: TextField(controller: _optDController, decoration: const InputDecoration(labelText: "D", isDense: true))),
                            ],
                          ),
                          TextField(controller: _correctAnsController, decoration: const InputDecoration(labelText: "Correct Answer (A/B/C/D)", isDense: true)),
                          const SizedBox(height: 15),
                          Row(
                            children: [
                              Expanded(child: ElevatedButton(onPressed: _isLoading ? null : _saveManual, child: const Text("Save"))),
                              const SizedBox(width: 10),
                              Expanded(child: ElevatedButton(onPressed: _isLoading ? null : _importFromSheet, style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white), child: const Text("Sync Sheet"))),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),
                  // --- Search ---
                  TextField(
                    decoration: InputDecoration(
                        hintText: "ရှာဖွေရန်...",
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10)),
                    onChanged: (val) => setState(() => _searchQuery = val),
                  ),
                  const SizedBox(height: 10),
                  // --- List ---
                  StreamBuilder<List<Map<String, dynamic>>>(
                    stream: Supabase.instance.client.from('listening_practice').stream(primaryKey: ['id']).order('created_at'),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                      
                      final lessons = snapshot.data?.where((l) => l['title'].toString().toLowerCase().contains(_searchQuery.toLowerCase())).toList() ?? [];

                      return ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: lessons.length,
                        itemBuilder: (context, index) {
                          final lesson = lessons[index];
                          // မေးခွန်းရှိမရှိ စစ်ဆေးခြင်း
                          final bool hasQuiz = lesson['question'] != null && lesson['question'].toString().trim().isNotEmpty;
                          
                          return Card(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: hasQuiz ? Colors.orange : adminColor,
                                child: Text(lesson['level'] ?? 'N5', style: const TextStyle(color: Colors.white, fontSize: 10)),
                              ),
                              title: Text(lesson['title'] ?? "", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                              subtitle: Text(hasQuiz ? "📑 Quiz Included" : "🎧 Listening Only", 
                                  style: TextStyle(fontSize: 12, color: hasQuiz ? Colors.orange : Colors.grey)),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(icon: const Icon(Icons.edit, color: Colors.blue, size: 20), onPressed: () => _showEditDialog(lesson)),
                                  IconButton(icon: const Icon(Icons.delete, color: Colors.red, size: 20), onPressed: () => _deleteLesson(lesson['id'])),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}