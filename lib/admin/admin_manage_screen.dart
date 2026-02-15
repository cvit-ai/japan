import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../provider/theme.dart';
import 'package:provider/provider.dart'; 

class AdminManageScreen extends StatefulWidget {
  const AdminManageScreen({super.key});

  @override
  State<AdminManageScreen> createState() => _AdminManageScreenState();
}

class _AdminManageScreenState extends State<AdminManageScreen> {
  final supabase = Supabase.instance.client;
  final TextEditingController _searchController = TextEditingController();

  // စကားလုံး ဖျက်ပစ်ရန် Function
  Future<void> _deleteVocab(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("သေချာပါသလား?"),
        content: const Text("ဤစကားလုံးကို ဖျက်ပစ်ပါမည်။"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("မဖျက်တော့ပါ")),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("ဖျက်မည်", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        // ဖျက်လိုက်တာနဲ့ Stream က သိပြီး UI ကနေ အလိုအလျောက် ပျောက်သွားပါလိမ့်မယ်
        await supabase.from('vocabulary').delete().eq('id', id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("ဖျက်ပြီးပါပြီ")),
          );
        }
      } catch (e) {
        debugPrint("Error deleting: $e");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final adminColor = Provider.of<ThemeProvider>(context).adminColor;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: adminColor,
        foregroundColor: Colors.white,
        title: Container(
          height: 45,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
          ),
          child: TextField(
            controller: _searchController,
            style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w500),
            decoration: const InputDecoration(
              hintText: "စာလုံးရှာရန်...",
              hintStyle: TextStyle(color: Color.fromARGB(255, 100, 100, 100), fontSize: 15),
              prefixIcon: Icon(Icons.search, color: Color.fromARGB(255, 27, 3, 3)),
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(vertical: 10),
            ),
            onChanged: (value) => setState(() {}), 
          ),
        ),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        // 🔥 အဓိက ပြင်ဆင်ချက်: primaryKey ကို ['id'] လို့ တိတိကျကျ ပေးထားပြီး 
        // Real-time Update တွေကို 'created_at' အလိုက် descending စီခိုင်းထားပါတယ်။
        stream: supabase
            .from('vocabulary')
            .stream(primaryKey: ['id'])
            .order('created_at', ascending: false), 
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }

          final allVocabs = snapshot.data ?? [];
          
          if (allVocabs.isEmpty) {
            return const Center(child: Text("စကားလုံးများ မရှိသေးပါ"));
          }

          // Search filtering logic
          final displayVocabs = _searchController.text.isEmpty
              ? allVocabs
              : allVocabs.where((v) {
                  final word = (v['word'] ?? "").toString().toLowerCase();
                  final meaning = (v['meaning_myanmar'] ?? "").toString().toLowerCase();
                  final query = _searchController.text.toLowerCase();
                  return word.contains(query) || meaning.contains(query);
                }).toList();

          return ListView.builder(
            // Key ထည့်ပေးခြင်းဖြင့် Flutter က UI element တွေကို ပိုမြန်မြန် update လုပ်နိုင်ပါတယ်
            key: ValueKey(displayVocabs.length), 
            itemCount: displayVocabs.length,
            itemBuilder: (context, index) {
              final item = displayVocabs[index];
              return Card(
                elevation: 1,
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                child: ListTile(
                  title: Text(item['word'] ?? "", style: TextStyle(fontWeight: FontWeight.bold, color: adminColor)),
                  subtitle: Text("${item['level'] ?? ""} - ${item['meaning_myanmar'] ?? ""}"),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => AdminEditForm(vocab: item),
                            ),
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _deleteVocab(item['id']),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// Edit Form Section
class AdminEditForm extends StatefulWidget {
  final Map<String, dynamic> vocab;
  const AdminEditForm({super.key, required this.vocab});

  @override
  State<AdminEditForm> createState() => _AdminEditFormState();
}

class _AdminEditFormState extends State<AdminEditForm> {
  final supabase = Supabase.instance.client;
  late TextEditingController _wordController;
  late TextEditingController _meaningController;
  late List<TextEditingController> _sControllers;
  late List<TextEditingController> _kControllers;
  late List<TextEditingController> _mControllers;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _wordController = TextEditingController(text: widget.vocab['word']);
    _meaningController = TextEditingController(text: widget.vocab['meaning_myanmar']);
    
    // Example Sentences တွေကို Load လုပ်ခြင်း
    List<dynamic> existingSentences = widget.vocab['example_sentences'] ?? [];
    _sControllers = List.generate(10, (i) => TextEditingController(text: i < existingSentences.length ? existingSentences[i]['s'] : ""));
    _kControllers = List.generate(10, (i) => TextEditingController(text: i < existingSentences.length ? existingSentences[i]['k'] : ""));
    _mControllers = List.generate(10, (i) => TextEditingController(text: i < existingSentences.length ? existingSentences[i]['m'] : ""));
  }

  Future<void> _updateVocab() async {
    if (_wordController.text.isEmpty) return;

    setState(() => _isSaving = true);
    
    try {
      List<Map<String, String>> exampleList = [];
      for (int i = 0; i < 10; i++) {
        if (_sControllers[i].text.isNotEmpty) {
          exampleList.add({
            's': _sControllers[i].text, 
            'k': _kControllers[i].text, 
            'm': _mControllers[i].text
          });
        }
      }

      // Update လုပ်လိုက်တာနဲ့ AdminManageScreen ရဲ့ Stream က အလိုအလျောက် update ဖြစ်သွားပါလိမ့်မယ်
      await supabase.from('vocabulary').update({
        'word': _wordController.text,
        'meaning_myanmar': _meaningController.text,
        'example_sentences': exampleList,
      }).eq('id', widget.vocab['id']);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("ပြင်ဆင်ပြီးပါပြီ")));
        Navigator.pop(context);
      }
    } catch (e) {
      debugPrint("Update Error: $e");
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  void dispose() {
    _wordController.dispose();
    _meaningController.dispose();
    for (var c in _sControllers) {
      c.dispose();
    }
    for (var c in _kControllers) {
      c.dispose();
    }
    for (var c in _mControllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final adminColor = Provider.of<ThemeProvider>(context).adminColor;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Edit Vocabulary"),
        backgroundColor: adminColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _isSaving ? null : _updateVocab, 
            icon: _isSaving 
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) 
                : const Icon(Icons.check)
          )
        ]
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _wordController, 
              decoration: InputDecoration(labelText: "Word (စာလုံး)", labelStyle: TextStyle(color: adminColor))
            ),
            TextField(
              controller: _meaningController, 
              decoration: InputDecoration(labelText: "Meaning (အဓိပ္ပာယ်)", labelStyle: TextStyle(color: adminColor))
            ),
            const SizedBox(height: 25),
            ...List.generate(10, (index) => Card(
  // Light/Dark Mode အလိုက် Card အရောင်ကို ပြောင်းလဲခြင်း
  color: Theme.of(context).brightness == Brightness.dark 
      ? Colors.grey[900] // Dark Mode ဖြစ်လျှင် မီးခိုးရင့်
      : Colors.grey[50],  // Light Mode ဖြစ်လျှင် မီးခိုးနု
  elevation: 0,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
    side: BorderSide(
      color: Theme.of(context).dividerColor.withOpacity(0.1), 
      width: 1
    ),
  ),
  margin: const EdgeInsets.symmetric(vertical: 8),
  child: Padding(
    padding: const EdgeInsets.all(12.0),
    child: Column(
      children: [
        Text(
          "ဥပမာစာကြောင်း ${index + 1}",
          style: TextStyle(
            color: adminColor, // Theme အရောင်အတိုင်း သုံးထားသည်
            fontWeight: FontWeight.bold,
            fontSize: 14,
          )
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _sControllers[index],
          decoration: const InputDecoration(
            labelText: "Sentence",
            hintText: "စာကြောင်း ရေးရန်",
          )
        ),
        TextField(
          controller: _kControllers[index],
          decoration: const InputDecoration(
            labelText: "Keyword",
            hintText: "စာလုံး ရေးရန်",
          )
        ),
        TextField(
          controller: _mControllers[index],
          decoration: const InputDecoration(
            labelText: "Myanmar Meaning",
            hintText: "မြန်မာအဓိပ္ပာယ် ရေးရန်",
          )
        ),
      ],
    ),
  ),
)),
          ],
        ),
      ),
    );
  }
}