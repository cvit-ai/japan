import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class PurchaseScreen extends StatelessWidget {
  const PurchaseScreen({super.key});

  // Admin ဆီသို့ Telegram သို့မဟုတ် Facebook မှတစ်ဆင့် ဆက်သွယ်ရန် Function
  Future<void> _contactAdmin() async {
    final Uri url = Uri.parse('https://t.me/Nezha_202'); 
    
    try {
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        throw Exception('Could not launch $url');
      }
    } catch (e) {
      debugPrint("Error launching URL: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(25.0),
        decoration: BoxDecoration(
          // အနောက်မှာ နည်းနည်းလေး မှောင်သွားအောင် Gradient သုံးထားပါတယ်
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white, Colors.grey.shade100],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.stars_rounded, size: 120, color: Colors.orange),
            const SizedBox(height: 20),
            const Text(
              "Premium ရယူပါ",
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 15),
            const Text(
              "သင်၏ ၁ နာရီ Free Trial အချိန်ကုန်ဆုံးသွားပါပြီ။\n\nကျန်ရှိသော JLPT Level အားလုံး၊ စကားလုံးပေါင်း ထောင်ချီနှင့် Quiz များအားလုံးကို ကန့်သတ်ချက်မရှိ လေ့လာနိုင်ရန် Premium ဝယ်ယူပေးပါရန် လိုအပ်ပါသည်။",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: Colors.black87, height: 1.5),
            ),
            const SizedBox(height: 40),
            
            // Admin ဆီ ဆက်သွယ်ရန် ခလုတ်
            ElevatedButton.icon(
              onPressed: _contactAdmin,
              icon: const Icon(Icons.send_rounded),
              label: const Text("Admin ထံသို့ ဆက်သွယ်ရန်", 
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 60),
                backgroundColor: Colors.blueAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                elevation: 5,
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Logout ခလုတ်
            TextButton.icon(
              onPressed: () async {
                await Supabase.instance.client.auth.signOut();
              },
              icon: const Icon(Icons.logout, color: Colors.redAccent),
              label: const Text(
                "အကောင့်မှ ထွက်မည်",
                style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
              ),
            ),
            
            const SizedBox(height: 10),
            const Text(
              "ငွေလွှဲပြီးပါက Admin မှ ခနအတွင်း Premium ဖွင့်ပေးပါမည်။",
              style: TextStyle(fontSize: 12, color: Colors.grey, fontStyle: FontStyle.italic),
            ),
          ],
        ),
      ),
    );
  }
}