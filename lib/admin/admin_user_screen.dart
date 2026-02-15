import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import '../provider/theme.dart';

class AdminUserScreen extends StatefulWidget {
  const AdminUserScreen({super.key});

  @override
  State<AdminUserScreen> createState() => _AdminUserScreenState();
}

class _AdminUserScreenState extends State<AdminUserScreen> {
  final supabase = Supabase.instance.client;
  final TextEditingController _searchController = TextEditingController();

  // SnackBar ပြရန်
  void _showStatus(String msg, bool isError) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // Premium Toggle
  Future<void> _togglePremium(String userId, bool currentStatus) async {
    try {
      final bool newStatus = !currentStatus;
      final DateTime? expiryDate = newStatus ? DateTime.now().add(const Duration(days: 30)) : null;

      await supabase.from('profiles').update({
        'is_premium': newStatus,
        'premium_until': expiryDate?.toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', userId);
      
      _showStatus(newStatus ? "Premium ဖွင့်ပြီးပါပြီ" : "Premium ပိတ်လိုက်ပါပြီ", false);
    } catch (e) {
      _showStatus("Update လုပ်၍မရပါ: $e", true);
    }
  }

  // User ဖျက်ခြင်း (Admin Only Logic)
  Future<void> _deleteUser(String userId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("သေချာပါသလား?"),
        content: const Text("ဤ User ကို ဖျက်လိုက်ပါက ပြန်ယူ၍ မရနိုင်တော့ပါ။"),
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
        // Dashboard မှာ Policy သတ်မှတ်ထားတဲ့အတွက် Admin မဟုတ်ရင် ဒီနေရာမှာ Error တက်ပါလိမ့်မယ်
        await supabase.from('profiles').delete().eq('id', userId);
        _showStatus("User ကို အောင်မြင်စွာ ဖျက်လိုက်ပါပြီ", false);
      } catch (e) {
        debugPrint("Delete Error: $e");
        _showStatus("ဖျက်ခွင့်မရှိပါ (သို့မဟုတ်) Error တက်နေပါသည်", true);
      }
    }
  }

  String _calculateRemainingTime(dynamic expiryDateStr) {
    if (expiryDateStr == null) return "";
    try {
      final expiry = DateTime.parse(expiryDateStr.toString());
      final diff = expiry.difference(DateTime.now());
      if (diff.isNegative) return "သက်တမ်းကုန်ပြီ";
      return "${diff.inDays} ရက် ${diff.inHours % 24} နာရီ ကျန်";
    } catch (e) { return ""; }
  }

  @override
  Widget build(BuildContext context) {
    final adminColor = Provider.of<ThemeProvider>(context).adminColor;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: adminColor,
        foregroundColor: Colors.white,
        title: Container(
          height: 40,
          decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(8)),
          child: TextField(
            controller: _searchController,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: "Email ဖြင့်ရှာရန်...",
              hintStyle: TextStyle(color: Colors.white70),
              prefixIcon: Icon(Icons.search, color: Colors.white70),
              border: InputBorder.none,
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        // Real-time Stream: Dashboard > Database > Tables > profiles မှာ Realtime ဖွင့်ထားဖို့ လိုပါသည်
        stream: supabase.from('profiles').stream(primaryKey: ['id']).order('updated_at'),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}"));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          final allUsers = snapshot.data!;
          final query = _searchController.text.toLowerCase();
          final displayUsers = query.isEmpty 
              ? allUsers 
              : allUsers.where((u) => (u['email'] ?? "").toString().toLowerCase().contains(query)).toList();

          return Column(
            children: [
              _buildStatHeader(allUsers, adminColor),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: displayUsers.length,
                  itemBuilder: (context, index) {
                    final user = displayUsers[index];
                    final userId = user['id'].toString();
                    final isPremium = user['is_premium'] ?? false;

                    return Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: isPremium ? Colors.orange : Colors.grey.shade200),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: isPremium ? Colors.orange.withOpacity(0.1) : Colors.grey.shade50,
                          child: Icon(Icons.person, color: isPremium ? Colors.orange : Colors.grey),
                        ),
                        title: Text(user['email'] ?? "No Email", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        subtitle: Text(isPremium ? "Premium (${_calculateRemainingTime(user['premium_until'])})" : "Free User",
                            style: TextStyle(color: isPremium ? Colors.orange : Colors.grey, fontSize: 12)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Switch(
                              value: isPremium,
                              activeColor: Colors.orange,
                              onChanged: (_) => _togglePremium(userId, isPremium),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                              onPressed: () => _deleteUser(userId),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatHeader(List<Map<String, dynamic>> users, Color color) {
    final premium = users.where((u) => u['is_premium'] == true).length;
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          _statBox("Total", users.length.toString(), color),
          const SizedBox(width: 10),
          _statBox("Premium", premium.toString(), Colors.orange),
        ],
      ),
    );
  }

  Widget _statBox(String label, String val, Color col) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: col.withOpacity(0.05), borderRadius: BorderRadius.circular(12)),
        child: Column(children: [
          Text(val, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: col)),
          Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
        ]),
      ),
    );
  }
}