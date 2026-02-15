import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io'; 

// Screens imports
import 'admin_add_screen.dart';    
import 'admin_manage_screen.dart'; 
import 'admin_user_screen.dart';
import 'admin_listening_upload.dart'; 
import 'settings_page.dart'; 
import '../user/level_selection_screen.dart';
import '../provider/theme.dart';
import 'admin_noti.dart'; // သီးသန့်ခွဲထားသော Notification Screen ဖိုင်

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _page = 0;
  bool _isUploading = false;

  // ၁။ Page အစီအစဉ် (AdminNotificationScreen ကို Index 3 တွင် အစားထိုးထားသည်)
  final List<Widget> _pages = [
    const AdminAddScreen(),          // Index 0
    const AdminManageScreen(),       // Index 1
    const AdminListeningPage(),      // Index 2
    const AdminNotificationScreen(), // Index 3 (သီးသန့် Screen ကို အသုံးပြုထားသည်)
    const AdminUserScreen(),         // Index 4
  ];

  final String googleSheetUrl = "https://script.google.com/macros/s/AKfycbwRRSDLZYY4C-QunFje8wA4kGadhiyPeHv8Wo6lSvVsSW6fcPVwF2Fr7FahK1bdECcDQA/exec";

  // Google Sheets မှ Data ဆွဲယူပြီး Supabase သို့ ပို့မည့် Function
  Future<void> fetchAndUploadFromSheet() async {
    try {
      final client = http.Client();
      final request = http.Request('GET', Uri.parse(googleSheetUrl))
        ..followRedirects = true; 

      final streamedResponse = await client.send(request).timeout(const Duration(seconds: 20));
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final List<dynamic> rawData = json.decode(response.body);

        if (rawData.isEmpty) throw "Sheet ထဲတွင် Data မရှိပါ။";

        // Supabase Conflict Error ကို ရှင်းရန်
        final Map<String, dynamic> uniqueMap = {};
        for (var item in rawData) {
          if (item['word'] != null) {
            uniqueMap[item['word'].toString()] = item;
          }
        }
        final List<Map<String, dynamic>> finalData = List<Map<String, dynamic>>.from(uniqueMap.values);

        await Supabase.instance.client
            .from('vocabulary')
            .upsert(finalData, onConflict: 'word');

        if (mounted) {
          _showSnackBar("Data ${finalData.length} ခုကို အောင်မြင်စွာ Update လုပ်ပြီးပါပြီ!", Colors.green);
        }
      } else {
        throw "Google Sheet ချိတ်ဆက်မှုမရပါ။ Status Code: ${response.statusCode}";
      }
    } on SocketException {
      if (mounted) _showSnackBar("အင်တာနက်လိုင်းမကောင်းပါ", Colors.red);
    } catch (e) {
      if (mounted) _showSnackBar("Error: $e", Colors.red);
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color),
    );
  }

  void _showImportConfirmDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: !_isUploading, 
      builder: (ctx) => AlertDialog(
        title: const Text("Google Sheets မှ Import လုပ်မှာလား?"),
        content: const Text("Cloud ပေါ်ရှိ Vocabulary Data များကို ဆွဲယူပြီး Update လုပ်ပါမည်။"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("မလုပ်တော့ပါ")),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              setState(() => _isUploading = true); 
              await fetchAndUploadFromSheet(); 
              if (mounted) setState(() => _isUploading = false);
            },
            child: const Text("စတင်မည်", style: TextStyle(color: Colors.orange)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final adminColor = Provider.of<ThemeProvider>(context).adminColor;
    final bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final scaffoldBgColor = isDarkMode ? const Color(0xFF121212) : Colors.white;

    return Scaffold(
      backgroundColor: scaffoldBgColor,
      appBar: AppBar(
        title: const Text("Admin Dashboard"),
        backgroundColor: adminColor,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.remove_red_eye), 
          onPressed: () {
            Navigator.push(context, MaterialPageRoute(builder: (context) => const LevelSelectionScreen()));
          },
        ),
        actions: [
          _isUploading 
          ? const Center(child: Padding(padding: EdgeInsets.all(15), child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)))
          : IconButton(icon: const Icon(Icons.cloud_download), onPressed: () => _showImportConfirmDialog(context)),
          IconButton(icon: const Icon(Icons.settings), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const AdminSettingsPage()))),
        ],
      ),
      body: IndexedStack(
        index: _page,
        children: _pages,
      ),
      bottomNavigationBar: CurvedNavigationBar(
        index: _page,
        height: 65.0,
        items: const <Widget>[
          Icon(Icons.add_box, size: 28, color: Colors.white), 
          Icon(Icons.edit_document, size: 28, color: Colors.white), 
          Icon(Icons.headset, size: 28, color: Colors.white), 
          Icon(Icons.notifications_active, size: 28, color: Colors.white),
          Icon(Icons.supervisor_account, size: 28, color: Colors.white),
        ],
        color: adminColor,
        buttonBackgroundColor: adminColor,
        backgroundColor: scaffoldBgColor, 
        onTap: (index) {
          setState(() { _page = index; });
        },
      ),
    );
  }
}