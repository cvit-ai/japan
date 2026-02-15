import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import '../provider/theme.dart';
import '../provider/music_provider.dart';

class AdminSettingsPage extends StatelessWidget {
  const AdminSettingsPage({super.key});

  static final supabase = Supabase.instance.client;

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final musicProvider = Provider.of<MusicProvider>(context); // MusicProvider ထည့်သွင်းခြင်း
    final adminColor = themeProvider.adminColor;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Admin Settings"),
        backgroundColor: adminColor,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => musicProvider.fetchMusic(),
          )
        ],
      ),
      body: ListView(
        children: [
          // ၁။ Appearance & Theme Section
          _buildSectionHeader("Appearance & Theme", adminColor),
          SwitchListTile(
            secondary: Icon(Icons.dark_mode, color: adminColor),
            title: const Text("Dark Mode"),
            subtitle: const Text("App တစ်ခုလုံးကို Dark/Light ပြောင်းရန်"),
            value: themeProvider.themeMode == ThemeMode.dark,
            onChanged: (value) => themeProvider.toggleTheme(value),
          ),
          ListTile(
            leading: Icon(Icons.palette, color: adminColor),
            title: const Text("Dashboard Theme Color"),
            subtitle: const Text("Admin panel ရဲ့ အရောင်ကို ပြောင်းရန်"),
            trailing: CircleAvatar(backgroundColor: adminColor, radius: 15),
            onTap: () => _showColorPicker(context, themeProvider),
          ),

          const Divider(),

          // ၂။ Music Management Section
          _buildSectionHeader("Music Management", adminColor),
          ListTile(
            leading: const Icon(Icons.add_to_photos, color: Colors.orange),
            title: const Text("Add New Background Music"),
            subtitle: const Text("သီချင်းအသစ်များကို URL ဖြင့် ထည့်ရန်"),
            trailing: const Icon(Icons.add_circle, color: Colors.orange),
            onTap: () => _addMusicDialog(context, musicProvider),
          ),

          // သီချင်းစာရင်းကို Admin ဖျက်နိုင်အောင် ဒီမှာ ပြသခြင်း
          _buildSectionHeader("Current Music List (Tap to Delete)", adminColor),
          if (musicProvider.musicList.isEmpty)
            const Center(child: Padding(
              padding: EdgeInsets.all(20.0),
              child: Text("သီချင်းစာရင်း မရှိသေးပါ"),
            ))
          else
            ...musicProvider.musicList.map((music) {
              return ListTile(
                leading: const Icon(Icons.music_note, color: Colors.grey),
                title: Text(music['title'] ?? 'Unknown'),
                subtitle: Text(music['url'] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_sweep, color: Colors.redAccent),
                  onPressed: () => _confirmDelete(context, musicProvider, music['id'].toString(), music['title']),
                ),
              );
            }).toList(),
          
          const Divider(),

          // ၃။ Admin Actions & System Section
          _buildSectionHeader("System Actions", adminColor),
          const ListTile(
            leading: Icon(Icons.info_outline, color: Colors.blue),
            title: Text("App Version"),
            trailing: Text("1.0.4 (Stable)"),
          ),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text("Sign Out", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
            onTap: () async {
              await supabase.auth.signOut();
              if (context.mounted) Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, Color color) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Text(title.toUpperCase(),
        style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 1.2),
      ),
    );
  }

  // အရောင်ရွေးချယ်သည့် Dialogue
  void _showColorPicker(BuildContext context, ThemeProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Admin Theme Color ရွေးချယ်ပါ'),
        content: SingleChildScrollView(
          child: BlockPicker(
            pickerColor: provider.adminColor,
            onColorChanged: (color) {
              provider.setAdminColor(color);
              Navigator.pop(context);
            },
          ),
        ),
      ),
    );
  }

  // သီချင်းဖျက်ရန် အတည်ပြုချက်တောင်းခြင်း
  void _confirmDelete(BuildContext context, MusicProvider provider, String id, String title) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("သီချင်းဖျက်ရန်"),
        content: Text("'$title' ကို အပြီးအပိုင် ဖျက်မှာ သေချာပါသလား?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () async {
              await provider.deleteMusic(id);
              if (context.mounted) Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("ဖျက်သိမ်းပြီးပါပြီ")));
            },
            child: const Text("ဖျက်မည်"),
          ),
        ],
      ),
    );
  }

  // သီချင်းအသစ်ထည့်သည့် Dialogue
  Future<void> _addMusicDialog(BuildContext context, MusicProvider musicProvider) async {
    final titleController = TextEditingController();
    final urlController = TextEditingController();

    return showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.music_note, color: Colors.orange),
            SizedBox(width: 12),
            Text("သီချင်းအသစ်ထည့်ရန်", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController, 
              decoration: const InputDecoration(labelText: "သီချင်းအမည်", prefixIcon: Icon(Icons.title))
            ),
            const SizedBox(height: 16),
            TextField(
              controller: urlController, 
              decoration: const InputDecoration(labelText: "Direct URL (MP3 Link)", prefixIcon: Icon(Icons.link))
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white),
            onPressed: () async {
              if (titleController.text.isNotEmpty && urlController.text.isNotEmpty) {
                try {
                  await supabase.from('music').insert({
                    'title': titleController.text.trim(),
                    'url': urlController.text.trim(),
                  });
                  await musicProvider.fetchMusic(); // စာရင်းပြန်ဆွဲခြင်း
                  if (ctx.mounted) Navigator.pop(ctx);
                } catch (e) {
                  debugPrint("Error: $e");
                }
              }
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }
}