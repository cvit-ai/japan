import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../provider/theme.dart';

class QuizHistoryScreen extends StatefulWidget {
  const QuizHistoryScreen({super.key});

  @override
  State<QuizHistoryScreen> createState() => _QuizHistoryScreenState();
}

class _QuizHistoryScreenState extends State<QuizHistoryScreen> {
  final supabase = Supabase.instance.client;
  bool _isLoading = true;
  List<dynamic> _results = [];

  @override
  void initState() {
    super.initState();
    _fetchHistory();
  }

  Future<void> _fetchHistory() async {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    try {
      final data = await supabase
          .from('quiz_results')
          .select()
          .eq('user_id', user.id)
          .order('created_at', ascending: false);

      setState(() {
        _results = data;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error fetching history: $e");
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Error Fixed: Provider ကနေ mainColor ကို ဆွဲထုတ်ပါတယ်
    final themeProvider = Provider.of<ThemeProvider>(context);
    final userColor = Provider.of<ThemeProvider>(context).userColor;

    return Scaffold(
      appBar: AppBar(
        title: const Text("ဖြေဆိုခဲ့မှု မှတ်တမ်းများ"),
        // AppBar အရောင်ကို User ရွေးထားတဲ့အရောင်ပေးလိုက်ပါပြီ
        backgroundColor: userColor,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _results.isEmpty
              ? const Center(child: Text("မှတ်တမ်းမရှိသေးပါ။"))
              : ListView.builder(
                  itemCount: _results.length,
                  itemBuilder: (context, index) {
                    final res = _results[index];
                    
                    // DateTime format ကို safely handle လုပ်ခြင်း
                    DateTime date;
                    try {
                      date = DateTime.parse(res['created_at']).toLocal();
                    } catch (e) {
                      date = DateTime.now();
                    }
                    final formattedDate = DateFormat('yyyy-MM-dd HH:mm').format(date);

                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      elevation: 3,
                      child: ListTile(
                        leading: CircleAvatar(
                          // အမှတ်ပေါ်မူတည်ပြီး အဝိုင်းအရောင်ပြောင်းမယ်
                          backgroundColor: _getScoreColor(res['percentage']),
                          child: Text("${res['score']}", style: const TextStyle(color: Colors.white)),
                        ),
                        title: Text("Level: ${res['level']}", style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text("ရက်စွဲ: $formattedDate"),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text("${res['percentage']}%", 
                              style: TextStyle(
                                fontSize: 18, 
                                fontWeight: FontWeight.bold,
                                color: _getScoreColor(res['percentage'])
                              )
                            ),
                            const Text("အောင်မြင်မှု", style: TextStyle(fontSize: 10)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }

  Color _getScoreColor(dynamic percent) {
    // percentage က int ဖြစ်နေရင် double ပြောင်းပေးဖို့ safely handle လုပ်ခြင်း
    double p = 0.0;
    if (percent is int) {
      p = percent.toDouble();
    } else if (percent is double) {
      p = percent;
    } else if (percent is String) {
      p = double.tryParse(percent) ?? 0.0;
    }

    if (p >= 80) return Colors.green;
    if (p >= 50) return Colors.orange;
    return Colors.red;
  }
}