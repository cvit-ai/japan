import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../provider/theme.dart';
import '../provider/music_provider.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

// WidgetsBindingObserver ကို သုံးပြီး App အခြေအနေကို စောင့်ကြည့်မည်
class _SettingsPageState extends State<SettingsPage> with WidgetsBindingObserver {
  
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // App ကနေ ထွက်လိုက်ရင် (Background ရောက်ရင်) သီချင်းရပ်ရန်
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      Provider.of<MusicProvider>(context, listen: false).stopMusic();
    }
  }

  String _calculateRemainingTime(dynamic expiryDateStr) {
    if (expiryDateStr == null) return "Free Plan";
    final expiryDate = DateTime.parse(expiryDateStr.toString());
    final difference = expiryDate.difference(DateTime.now());
    if (difference.isNegative) return "Expired";
    return "${difference.inDays} ရက် ${difference.inHours % 24} နာရီ ကျန်ရှိသည်";
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final musicProvider = Provider.of<MusicProvider>(context);
    final userColor = themeProvider.userColor;
    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Settings"),
        backgroundColor: userColor,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        children: [
          _buildSectionHeader("Appearance"),
          SwitchListTile(
            secondary: Icon(Icons.dark_mode, color: userColor),
            title: const Text("Dark Mode"),
            value: themeProvider.themeMode == ThemeMode.dark,
            onChanged: (value) => themeProvider.toggleTheme(value),
          ),
          ListTile(
            leading: Icon(Icons.color_lens, color: userColor),
            title: const Text("App Accent Color"),
            trailing: CircleAvatar(backgroundColor: userColor, radius: 15),
            onTap: () => _showColorPicker(context, themeProvider),
          ),
          
          const Divider(),
          _buildSectionHeader("Premium Status"),

          FutureBuilder(
            future: supabase.from('profiles').select().eq('id', user?.id ?? '').single(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(padding: EdgeInsets.all(16), child: LinearProgressIndicator());
              }
              if (!snapshot.hasData) return const ListTile(title: Text("Login အရင်ဝင်ပေးပါ"));

              final profile = snapshot.data as Map<String, dynamic>;
              final bool isPremium = profile['is_premium'] ?? false;
              final String timerText = _calculateRemainingTime(profile['premium_until']);

              return _buildPremiumCard(isPremium, timerText);
            },
          ),

          const Divider(),
          _buildSectionHeader("Background Music"),

          if (musicProvider.musicList.isEmpty)
            const Center(child: Padding(padding: EdgeInsets.all(30.0), child: CircularProgressIndicator()))
          else
            ...musicProvider.musicList.map((dynamic music) {
              final String musicUrl = music['url']?.toString() ?? "";
              final bool isCurrent = musicProvider.currentUrl == musicUrl;

              return ListTile(
                leading: Icon(
                  (isCurrent && musicProvider.isPlaying) ? Icons.pause_circle_filled : Icons.play_circle_fill,
                  color: isCurrent ? userColor : Colors.grey,
                  size: 32,
                ),
                title: Text(
                  music['title'] ?? 'Unknown Title',
                  style: TextStyle(color: isCurrent ? userColor : null, fontWeight: isCurrent ? FontWeight.bold : null),
                ),
                subtitle: Text(isCurrent && musicProvider.isPlaying ? "Now Playing..." : "Click to play"),
                trailing: isCurrent ? Icon(Icons.equalizer, color: userColor) : null,
                onTap: () {
                  // တစ်ချက်နှိပ်ရုံနဲ့ အလုပ်လုပ်စေရန် (Single Tap Logic)
                  if (isCurrent) {
                    musicProvider.togglePlay();
                  } else {
                    musicProvider.changeMusic(music as Map<String, dynamic>);
                  }
                },
              );
            }).toList(),
          const SizedBox(height: 50),
        ],
      ),
    );
  }

  Widget _buildPremiumCard(bool isPremium, String timerText) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isPremium ? Colors.orange.withOpacity(0.1) : Colors.grey.withOpacity(0.1),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: isPremium ? Colors.orange : Colors.grey.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(isPremium ? Icons.stars : Icons.info_outline, color: isPremium ? Colors.orange : Colors.grey, size: 30),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(isPremium ? "Premium Member 👑" : "Basic User", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Text(isPremium ? timerText : "Premium ဝယ်ယူရန် Admin ကို ဆက်သွယ်ပါ", style: TextStyle(color: isPremium ? Colors.redAccent : Colors.grey, fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Text(title.toUpperCase(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.2)),
    );
  }

  void _showColorPicker(BuildContext context, ThemeProvider themeProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pick a color'),
        content: BlockPicker(
          pickerColor: themeProvider.userColor,
          onColorChanged: (color) {
            themeProvider.setUserColor(color);
            Navigator.pop(context);
          },
        ),
      ),
    );
  }
}