import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../provider/theme.dart';
import 'package:provider/provider.dart';

class AdminAddScreen extends StatefulWidget {
  const AdminAddScreen({super.key});

  @override
  State<AdminAddScreen> createState() => _AdminAddScreenState();
}

class _AdminAddScreenState extends State<AdminAddScreen> {
  final _wordController = TextEditingController();
  final _furiganaController = TextEditingController();
  final _romajiController = TextEditingController();
  final _meaningController = TextEditingController();
  String _selectedLevel = 'N5';
  bool _isPremium = false;
  bool _isSaving = false;

  final List<TextEditingController> _sentenceControllers =
      List.generate(10, (_) => TextEditingController());
  final List<TextEditingController> _keywordControllers =
      List.generate(10, (_) => TextEditingController());
  final List<TextEditingController> _translationControllers =
      List.generate(10, (_) => TextEditingController());

  final supabase = Supabase.instance.client;

  Future<void> _saveToDatabase() async {
    if (_wordController.text.isEmpty || _meaningController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("စာလုံးနှင့် အဓိပ္ပာယ် ဖြည့်ပါ")));
      return;
    }

    setState(() => _isSaving = true);

    List<Map<String, String>> exampleList = [];
    for (int i = 0; i < 10; i++) {
      if (_sentenceControllers[i].text.isNotEmpty) {
        exampleList.add({
          's': _sentenceControllers[i].text,
          'k': _keywordControllers[i].text,
          'm': _translationControllers[i].text,
        });
      }
    }

    try {
      await supabase.from('vocabulary').insert({
        'word': _wordController.text.trim(),
        'furigana': _furiganaController.text.trim(),
        'romaji': _romajiController.text.trim(),
        'meaning_myanmar': _meaningController.text.trim(),
        'level': _selectedLevel,
        'is_premium': _isPremium,
        'example_sentences': exampleList,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("သိမ်းဆည်းပြီးပါပြီ"), backgroundColor: Colors.green));
        _clearForm();
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _clearForm() {
    _wordController.clear();
    _furiganaController.clear();
    _romajiController.clear();
    _meaningController.clear();
    for (var c in _sentenceControllers) { c.clear(); }
    for (var c in _keywordControllers) { c.clear(); }
    for (var c in _translationControllers) { c.clear(); }
    setState(() {
      _isPremium = false;
      _selectedLevel = 'N5';
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final adminColor = themeProvider.adminColor;
    final bool isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text("စကားလုံးအသစ်ထည့်ရန်"),
        backgroundColor: adminColor,
        foregroundColor: Colors.white,
        actions: [
          _isSaving
              ? const Center(
                  child: Padding(
                      padding: EdgeInsets.all(10),
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)))
              : IconButton(onPressed: _saveToDatabase, icon: const Icon(Icons.save))
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildBasicInfoFields(adminColor, isDarkMode),
            const SizedBox(height: 30),
            Row(
              children: [
                Icon(Icons.lightbulb_outline, color: adminColor),
                const SizedBox(width: 8),
                Text("ဥပမာစာကြောင်းများ (Max 10)",
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isDarkMode ? Colors.white : adminColor)),
              ],
            ),
            const Divider(thickness: 1),
            _buildSentenceList(adminColor, isDarkMode),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: _isSaving ? null : _saveToDatabase,
              style: ElevatedButton.styleFrom(
                  backgroundColor: adminColor,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 55),
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12))),
              child: _isSaving
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text("ဒေတာများသိမ်းဆည်းမည်", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildBasicInfoFields(Color adminColor, bool isDarkMode) {
    InputDecoration customInput(String label) => InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: isDarkMode ? Colors.white70 : Colors.black87),
          focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: adminColor, width: 2)),
          enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: adminColor.withOpacity(0.3))),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        );

    return Column(
      children: [
        TextField(controller: _wordController, decoration: customInput("ဂျပန်စာလုံး (ဥပမာ- 先生)")),
        const SizedBox(height: 15),
        TextField(controller: _furiganaController, decoration: customInput("ဖတ်ပုံ (Furigana)")),
        const SizedBox(height: 15),
        TextField(controller: _romajiController, decoration: customInput("Romaji")),
        const SizedBox(height: 15),
        TextField(controller: _meaningController, decoration: customInput("မြန်မာအဓိပ္ပာယ်")),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: adminColor.withOpacity(0.05),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: adminColor.withOpacity(0.2))
          ),
          child: Row(
            children: [
              const Text("Level Selection: ", style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(width: 10),
              DropdownButton<String>(
                value: _selectedLevel,
                underline: const SizedBox(),
                dropdownColor: isDarkMode ? Colors.grey[900] : Colors.white,
                onChanged: (val) => setState(() => _selectedLevel = val!),
                items: ['N5', 'N4', 'N3', 'N2', 'N1']
                    .map((l) => DropdownMenuItem(value: l, child: Text(l)))
                    .toList(),
              ),
              const Spacer(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSentenceList(Color adminColor, bool isDarkMode) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 10,
      itemBuilder: (context, index) {
        return Card(
          elevation: isDarkMode ? 4 : 8,
          shadowColor: adminColor.withOpacity(isDarkMode ? 0.6 : 0.4),
          margin: const EdgeInsets.symmetric(vertical: 12, horizontal: 2),
          color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
            side: BorderSide(
              color: isDarkMode ? adminColor.withOpacity(0.7) : adminColor,
              width: 1.5,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 12,
                      backgroundColor: adminColor,
                      child: Text("${index + 1}",
                          style: const TextStyle(fontSize: 12, color: Colors.white)),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      "ဝါကျ #${index + 1} ထည့်ရန်",
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isDarkMode ? Colors.white : adminColor),
                    ),
                  ],
                ),
                const Divider(height: 25),
                TextField(
                  controller: _sentenceControllers[index],
                  style: TextStyle(color: isDarkMode ? Colors.white : Colors.black),
                  decoration: InputDecoration(
                    labelText: "ဂျပန်ဝါကျ",
                    labelStyle: TextStyle(color: adminColor.withOpacity(0.8)),
                    focusedBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: adminColor, width: 2)),
                    enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: adminColor.withOpacity(0.2))),
                  ),
                ),
                const SizedBox(height: 15),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _keywordControllers[index],
                        style: TextStyle(color: isDarkMode ? Colors.white : Colors.black),
                        decoration: InputDecoration(
                          labelText: "Keyword",
                          labelStyle: TextStyle(color: adminColor.withOpacity(0.7), fontSize: 13),
                          focusedBorder: UnderlineInputBorder(
                              borderSide: BorderSide(color: adminColor)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: TextField(
                        controller: _translationControllers[index],
                        style: TextStyle(color: isDarkMode ? Colors.white : Colors.black),
                        decoration: InputDecoration(
                          labelText: "မြန်မာပြန်",
                          labelStyle: TextStyle(color: adminColor.withOpacity(0.7), fontSize: 13),
                          focusedBorder: UnderlineInputBorder(
                              borderSide: BorderSide(color: adminColor)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}