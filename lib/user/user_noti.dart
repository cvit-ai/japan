import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import '../provider/theme.dart';
import 'package:intl/intl.dart';

class NotificationPage extends StatelessWidget {
  const NotificationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final userColor = Provider.of<ThemeProvider>(context).userColor;
    // လက်ရှိ Theme က Dark လား Light လားဆိုတာ စစ်ဆေးခြင်း
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Messages", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: userColor,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: Supabase.instance.client
            .from('notifications')
            .stream(primaryKey: ['id'])
            .order('created_at', ascending: false),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: userColor));
          }
          
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.mail_lock_outlined, size: 80, color: userColor.withOpacity(0.2)),
                  const SizedBox(height: 10),
                  Text(
                    "စာတိုများ မရှိသေးပါ", 
                    style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600]),
                  ),
                ],
              ),
            );
          }

          final messages = snapshot.data!;

          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            itemCount: messages.length,
            itemBuilder: (context, index) {
              final msg = messages[index];
              return _buildNotificationItem(context, msg, userColor, isDark);
            },
          );
        },
      ),
    );
  }

  Widget _buildNotificationItem(BuildContext context, Map<String, dynamic> msg, Color userColor, bool isDark) {
    // Theme အလိုက် ပြောင်းလဲမည့် စာသားအရောင်များ
    final titleColor = isDark ? Colors.white : Colors.black87;
    final messageColor = isDark ? Colors.white70 : Colors.black;
    final cardBgColor = isDark ? Colors.grey[900] : Colors.white;

    return Card(
      elevation: 2,
      color: cardBgColor, // Dark mode အတွက် Card နောက်ခံအရောင်
      shadowColor: userColor.withOpacity(0.1),
      margin: const EdgeInsets.only(bottom: 15),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: userColor.withOpacity(isDark ? 0.3 : 0.1), width: 1),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
          // ExpansionTile နှိပ်လိုက်ရင် ထွက်လာမယ့် Highlight အရောင်ကို ထိန်းညှိခြင်း
          colorScheme: ColorScheme.fromSeed(
            seedColor: userColor,
            brightness: isDark ? Brightness.dark : Brightness.light,
          ),
        ),
        child: ExpansionTile(
          leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: userColor.withOpacity(isDark ? 0.2 : 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.mark_email_unread_rounded, color: userColor, size: 24),
          ),
          title: Text(
            msg['title'] ?? 'No Title',
            style: TextStyle(
              fontWeight: FontWeight.bold, 
              fontSize: 16,
              color: titleColor, // ခေါင်းစဉ်အရောင်
            ),
          ),
          subtitle: Text(
  // ISO string ကို DateTime အဖြစ်ပြောင်းပြီး Format ချခြင်း
  DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.parse(msg['created_at']).toLocal()),
  style: TextStyle(
    fontSize: 11, 
    color: isDark ? Colors.grey[500] : Colors.grey[600]
  ),
),
          iconColor: userColor,
          collapsedIconColor: isDark ? Colors.grey[400] : Colors.grey,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.only(left: 20, right: 20, bottom: 20, top: 10),
              decoration: BoxDecoration(
                color: userColor.withOpacity(isDark ? 0.05 : 0.03),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
              ),
              child: Text(
                msg['message'] ?? '',
                style: TextStyle(
                  color: messageColor, // စာသားအရောင် (Dark mode မှာ ဝါးမသွားအောင်)
                  height: 1.6,
                  fontSize: 15,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(String isoDate) {
    try {
      final date = DateTime.parse(isoDate).toLocal();
      final day = date.day.toString().padLeft(2, '0');
      final month = date.month.toString().padLeft(2, '0');
      final hour = date.hour.toString().padLeft(2, '0');
      final minute = date.minute.toString().padLeft(2, '0');
      
      return "$day/$month/${date.year} • $hour:$minute";
    } catch (e) {
      return isoDate;
    }
  }
}