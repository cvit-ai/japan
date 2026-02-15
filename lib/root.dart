import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'Login/auth_screen.dart';
import './user/level_selection_screen.dart';
import 'purchase.dart';
import 'admin/admin_dashboard.dart';

class RootPage extends StatelessWidget {
  const RootPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;

    if (user == null) {
      return AuthScreen();
    }


    final List<String> adminEmails = [
      "admin@gmail.com",
      "yha2026@gmail.com",
      "yoshicvit@gmail.com",
      "asherchris@gmail.com",
    ];

    // Admin List ထဲမှာ User ရဲ့ Email ပါသလား စစ်ဆေးမယ်
    if (adminEmails.contains(user.email)) {
      return const AdminDashboard();
    }

    // ၂။ StreamBuilder သုံးပြီး User Profile ကို Real-time စောင့်ကြည့်မယ်
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: Supabase.instance.client
          .from('profiles')
          .stream(primaryKey: ['id'])
          .eq('id', user.id),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const PurchaseScreen();
        }

        final profile = snapshot.data!.first;
        
        final bool isPremium = profile['is_premium'] ?? false;
        final String? trialStartedAt = profile['trial_started_at'];
        
        bool isTrialActive = false;
        
        if (trialStartedAt != null) {
          DateTime startTime = DateTime.parse(trialStartedAt);
          DateTime now = DateTime.now().toUtc();
          
          // Trial သတ်မှတ်ချက် (၆၀ မိနစ်စာ စမ်းသပ်ထားခြင်း)
          int differenceInMinutes = now.difference(startTime).inMinutes;
          isTrialActive = differenceInMinutes >= 0 && differenceInMinutes < 60;
        }

        if (isPremium || isTrialActive) {
          return const LevelSelectionScreen();
        } else {
          return const PurchaseScreen();
        }
      },
    );
  }
}