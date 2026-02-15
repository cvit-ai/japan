import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';


import 'Login/auth_screen.dart';
import 'root.dart';
import 'purchase.dart';
import './provider/theme.dart';
import './provider/music_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Supabase ကို Initialize လုပ်ခြင်း
  await Supabase.initialize(
    url: 'https://ofsujiyquhtcaoywjouj.supabase.co',
    anonKey: 'sb_publishable_InhW8YzFQurXOfQS5IqdkA_gnnMgZS0',
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => MusicProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'JLPT Vocabulary App',
      
      themeMode: themeProvider.themeMode,
      theme: ThemeData(
        brightness: Brightness.light,
        primaryColor: themeProvider.userColor,
        colorScheme: ColorScheme.fromSeed(seedColor: themeProvider.userColor),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        primaryColor: themeProvider.userColor,
        colorScheme: ColorScheme.fromSeed(
          seedColor: themeProvider.userColor, 
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),

      // Auth Stream နဲ့ Trial Logic ကို ပေါင်းစပ်စစ်ဆေးခြင်း
      home: StreamBuilder<AuthState>(
        stream: Supabase.instance.client.auth.onAuthStateChange,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          final session = snapshot.data?.session;
          
          if (session != null) {
            // User Login ဝင်ထားရင် Profile Data ကို စစ်ဆေးမယ်
            return FutureBuilder<Map<String, dynamic>?>(
              future: _checkUserStatus(session.user.id),
              builder: (context, statusSnapshot) {
                if (statusSnapshot.connectionState == ConnectionState.waiting) {
                  return const Scaffold(body: Center(child: CircularProgressIndicator()));
                }

                final data = statusSnapshot.data;
                if (data == null) return AuthScreen();

                // Logic: Premium ဖြစ်ရင် သို့မဟုတ် Trial ၁ နာရီ မပြည့်သေးရင် ပေးဝင်မယ်
                bool isPremium = data['is_premium'] ?? false;
                String? trialStartedAt = data['trial_started_at'];
                
                bool isTrialActive = false;
                if (trialStartedAt != null) {
                  DateTime startTime = DateTime.parse(trialStartedAt).toUtc();
                  DateTime now = DateTime.now().toUtc();
                  // အချိန်ခြားနားချက်က မိနစ် ၆၀ (၁ နာရီ) ထက် ငယ်ရမယ်
                  isTrialActive = now.difference(startTime).inMinutes < 60;
                }

                if (isPremium || isTrialActive) {
                  return const RootPage(); // အသုံးပြုခွင့်ရှိသူ
                } else {
                  return const PurchaseScreen(); // အသုံးပြုခွင့်ကုန်ဆုံးသူ
                }
              },
            );
          } else {
            return AuthScreen(); // Login မဝင်ရသေးသူ
          }
        },
      ),
    );
  }

  // Database မှ User Status ကို ဆွဲယူသည့် Function
  Future<Map<String, dynamic>?> _checkUserStatus(String userId) async {
    try {
      final response = await Supabase.instance.client
          .from('profiles')
          .select('is_premium, trial_started_at')
          .eq('id', userId)
          .single();
      return response;
    } catch (e) {
      return null;
    }
  }
}