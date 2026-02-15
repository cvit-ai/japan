import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import '../provider/theme.dart';

class AdminNotificationScreen extends StatefulWidget {
  const AdminNotificationScreen({super.key});

  @override
  State<AdminNotificationScreen> createState() => _AdminNotificationScreenState();
}

class _AdminNotificationScreenState extends State<AdminNotificationScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();
  bool _isSending = false;

  // စာတိုအသစ်ပို့ရန်
  Future<void> _sendNotification() async {
    if (_titleController.text.trim().isEmpty || _messageController.text.trim().isEmpty) return;
    setState(() => _isSending = true);

    try {
      await Supabase.instance.client.from('notifications').insert({
        'title': _titleController.text.trim(),
        'message': _messageController.text.trim(),
        'created_at': DateTime.now().toIso8601String(),
      });
      _titleController.clear();
      _messageController.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Notification ပို့ပြီးပါပြီ"), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  // ဖျက်ရန် အတည်ပြုချက်တောင်းခြင်း
  Future<void> _confirmDelete(Map<String, dynamic> noti) async {
    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("သေချာပါသလား?"),
        content: Text("'${noti['title']}' ကို ဖျက်ပစ်ပါမည်။"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("မဖျက်တော့ပါ")),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await Supabase.instance.client.from('notifications').delete().match({'id': noti['id']});
            },
            child: const Text("ဖျက်မည်", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final adminColor = Provider.of<ThemeProvider>(context).adminColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    const Text("စာတိုအသစ်ပို့ရန်", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                    TextField(
                      controller: _titleController,
                      decoration: const InputDecoration(labelText: "Title (ခေါင်းစဉ်)"),
                    ),
                    TextField(
                      controller: _messageController,
                      decoration: const InputDecoration(labelText: "Message (အကြောင်းအရာ)"),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isSending ? null : _sendNotification,
                        icon: const Icon(Icons.send),
                        label: Text(_isSending ? "ပို့နေသည်..." : "Send Notification"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: adminColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text("ပို့ပြီးသားစာများ", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ),
          const Divider(),
          StreamBuilder<List<Map<String, dynamic>>>(
            stream: Supabase.instance.client
                .from('notifications')
                .stream(primaryKey: ['id'])
                .order('created_at', ascending: false),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final data = snapshot.data ?? [];
              if (data.isEmpty) {
                return const Center(child: Padding(
                  padding: EdgeInsets.all(20.0),
                  child: Text("စာရင်းမရှိသေးပါ", style: TextStyle(color: Colors.grey)),
                ));
              }

              return ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: data.length,
                itemBuilder: (context, index) {
                  final noti = data[index];
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                    child: ListTile(
                      title: Text(noti['title'], style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(noti['message'], maxLines: 1, overflow: TextOverflow.ellipsis),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        onPressed: () => _confirmDelete(noti),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}