import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Screens imports
import 'vocab_list_screen.dart';
import 'settings_page.dart';
import 'kanji_pad.dart'; 
import 'kanji_practice_screen.dart'; 
import '../provider/theme.dart';
import 'music_player.dart';
import 'user_listening_list.dart';
import 'user_noti.dart'; 
import '../purchase.dart'; 

class LevelSelectionScreen extends StatefulWidget {
  const LevelSelectionScreen({super.key});

  @override
  State<LevelSelectionScreen> createState() => _LevelSelectionScreenState();
}

// Music ရပ်ဖို့အတွက် WidgetsBindingObserver ကို mixin ထည့်ထားပါတယ်
class _LevelSelectionScreenState extends State<LevelSelectionScreen> with WidgetsBindingObserver {
  StreamSubscription? _notificationSubscription;
  Timer? _trialUpdateTimer;
  int unreadCount = 0;
  String? lastReadId;
  
  bool _isPremiumUser = false;
  String? _trialStartedAt;
  bool _isLoadingStatus = true;
  
  Map<String, int> vocabCounts = {};

  final List<Map<String, dynamic>> levels = const [
    {'title': 'N5', 'desc': 'အခြေခံ (Beginner)', 'color': Colors.green},
    {'title': 'N4', 'desc': 'အခြေခံအထက် (Elementary)', 'color': Colors.blue},
    {'title': 'N3', 'desc': 'အလယ်အလတ် (Intermediate)', 'color': Colors.orange},
    {'title': 'N2', 'desc': 'အဆင့်မြင့် (Advanced)', 'color': Colors.red},
    {'title': 'N1', 'desc': 'ကျွမ်းကျင် (Expert)', 'color': Colors.purple},
  ];

  @override
  void initState() {
    super.initState();
    // Lifecycle စောင့်ကြည့်ဖို့ Register လုပ်ခြင်း
    WidgetsBinding.instance.addObserver(this);
    
    _initData();
    _trialUpdateTimer = Timer.periodic(const Duration(minutes: 1), (timer) {
      if (mounted) setState(() {}); 
    });
  }

  // --- Music Stop Logic When App is in Background ---
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    // App က နောက်ကွယ်ရောက်သွားရင် (သို့) ပိတ်လိုက်ရင် သီချင်းရပ်မည်
    if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      // ဒီနေရာမှာ သင့် Music Player ရဲ့ Stop function ကို ခေါ်ပေးရပါမယ်
      // ဥပမာ - Provider သုံးထားရင် Provider.of<MusicProvider>(context, listen: false).stopMusic();
    }
  }

  @override
  void dispose() {
    // Observer ကို ပြန်ဖြုတ်ခြင်း
    WidgetsBinding.instance.removeObserver(this);
    _notificationSubscription?.cancel();
    _trialUpdateTimer?.cancel();
    super.dispose();
  }

  Future<void> _initData() async {
    await _fetchUserPremiumStatus();
    await _fetchAllCounts(); // သင်ပေးထားတဲ့ logic နဲ့ စာလုံးရေတွက်မည်
    final prefs = await SharedPreferences.getInstance();
    lastReadId = prefs.getString('last_read_noti_id');
    _setupNotificationListener();
  }

  // --- သင်ပေးထားတဲ့ Mark As Read Logic ---
  Future<void> _markAsRead(String latestId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('last_read_noti_id', latestId);
    if (mounted) {
      setState(() {
        lastReadId = latestId;
        unreadCount = 0;
      });
    }
  }

  // --- သင်ပေးထားတဲ့ Vocab Count Logic ---
  Future<void> _fetchAllCounts() async {
    for (var level in levels) {
      int count = await _getVocabCount(level['title']);
      if (mounted) {
        setState(() {
          vocabCounts[level['title']] = count;
        });
      }
    }
  }

  Future<int> _getVocabCount(String level) async {
    try {
      final response = await Supabase.instance.client
          .from('vocabulary')
          .select()
          .eq('level', level); 
      
      return (response as List).length;
    } catch (e) {
      debugPrint("Error loading count: $e");
      return 0;
    }
  }

  // --- Premium & Trial Check ---
  Future<void> _fetchUserPremiumStatus() async {
    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) return;

      final data = await Supabase.instance.client
          .from('profiles')
          .select('is_premium, trial_started_at')
          .eq('id', userId)
          .single();

      if (mounted) {
        setState(() {
          _isPremiumUser = data['is_premium'] ?? false;
          _trialStartedAt = data['trial_started_at'];
          _isLoadingStatus = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingStatus = false);
    }
  }

  bool get _hasFullAccess => _isPremiumUser || _isTrialActive;

  bool get _isTrialActive {
    if (_trialStartedAt == null) return false;
    DateTime startTime = DateTime.parse(_trialStartedAt!).toUtc();
    DateTime now = DateTime.now().toUtc();
    return now.difference(startTime).inMinutes < 60;
  }

  void _setupNotificationListener() {
    _notificationSubscription = Supabase.instance.client
        .from('notifications')
        .stream(primaryKey: ['id'])
        .listen((List<Map<String, dynamic>> data) {
      if (data.isNotEmpty && mounted) {
        int count = 0;
        if (lastReadId == null) {
          count = data.length;
        } else {
          final lastIndex = data.indexWhere((item) => item['id'].toString() == lastReadId);
          count = lastIndex != -1 ? data.length - (lastIndex + 1) : data.length;
        }
        setState(() => unreadCount = count < 0 ? 0 : count);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final userColor = Provider.of<ThemeProvider>(context).userColor;
    final bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        leading: StreamBuilder<List<Map<String, dynamic>>>(
          stream: Supabase.instance.client.from('notifications').stream(primaryKey: ['id']),
          builder: (context, snapshot) {
            return Stack(
              alignment: Alignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.notifications_active_outlined),
                  onPressed: () {
                    if (snapshot.hasData && snapshot.data!.isNotEmpty) {
                      _markAsRead(snapshot.data!.last['id'].toString());
                    }
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const NotificationPage()),
                    );
                  },
                ),
                if (unreadCount > 0)
                  Positioned(
                    right: 10,
                    top: 10,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                      child: Text(
                        '$unreadCount',
                        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            );
          }
        ),
        title: const Text('Yoshi', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: userColor,
        foregroundColor: Colors.white,
        actions: [
          const MusicPlayerWidget(),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              if (_hasFullAccess) {
                Navigator.push(context, MaterialPageRoute(builder: (context) => const SettingsPage()));
              } else {
                _showPremiumDialog();
              }
            },
          ),
        ],
      ),
      body: _isLoadingStatus 
          ? const Center(child: CircularProgressIndicator())
          : CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
  child: Column(
    children: [
      _buildTrialBanner(),
      _buildAdaptiveCard(
        context,
        title: 'Kanji Handwriting Search',
        subtitle: 'လက်ရေးရေးပြီး စကားလုံးရှာဖွေရန်',
        icon: Icons.search,
        // Mode ရဲ့ ဆန့်ကျင်ဘက်အရောင်ဖြစ်အောင် ဒီမှာ logic စစ်ထားပါတယ်
        titleColor: Theme.of(context).brightness == Brightness.dark 
            ? Colors.white  // Dark Mode ဆိုရင် စာသားဖြူ
            : Colors.black, // Light Mode ဆိုရင် စာသားမည်း
        subtitleColor: Theme.of(context).brightness == Brightness.dark 
            ? Colors.white70 
            : Colors.black54,
        iconColor: userColor,
        borderColor: userColor,
        onTap: () {
          if (_hasFullAccess) {
            Navigator.push(context, MaterialPageRoute(builder: (context) => const KanjiPadScreen()));
          } else {
            _showPremiumDialog();
          }
        },
      ),
      _buildAdaptiveCard(
        context,
        title: 'Kanji Handwriting Practice',
        subtitle: 'N5 Kanji(၁၁၀) လုံး လက်ရေး လေ့ကျင့်ရန်',
        icon: Icons.auto_fix_high_rounded,
        titleColor: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black,
        subtitleColor: Theme.of(context).brightness == Brightness.dark ? Colors.white70 : Colors.black54,
        iconColor: userColor,
        borderColor: userColor,
        onTap: () {
            Navigator.push(context, MaterialPageRoute(builder: (context) => const KanjiPracticeList()));
        },
      ),
      _buildAdaptiveCard(
        context,
        title: 'Listening Practice',
        subtitle: 'စာပိုဒ်များကို နားထောင်ရန်',
        icon: Icons.headphones_rounded,
        titleColor: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black,
        subtitleColor: Theme.of(context).brightness == Brightness.dark ? Colors.white70 : Colors.black54,
        iconColor: Colors.blueAccent,
        borderColor: Colors.blueAccent,
        onTap: () {
          if (_hasFullAccess) {
            Navigator.push(context, MaterialPageRoute(builder: (context) => const UserListeningScreen()));
          } else {
            _showPremiumDialog();
          }
        },
      ),
      Padding(
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 5),
        child: Divider(color: isDarkMode ?  const Color.fromARGB(158, 110, 110, 110) : const Color.fromARGB(131, 0, 0, 0),),
      ),
    ],
  ),
),
                
                SliverPadding(
                  padding:  EdgeInsets.only(bottom: 20),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => _buildLevelCard(levels[index], userColor),
                      childCount: levels.length,
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  // --- UI Builders (မပြောင်းလဲပါ) ---

  Widget _buildAdaptiveCard(BuildContext context, {
    required String title, required String subtitle, required IconData icon, 
    required Color iconColor, required Color borderColor, required VoidCallback onTap,Color? titleColor,
  Color? subtitleColor,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _hasFullAccess ? borderColor.withOpacity(0.6) : Colors.white10, width: 1.2),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
        leading: Opacity(
          opacity: _hasFullAccess ? 1.0 : 0.4,
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: iconColor.withOpacity(0.1), shape: BoxShape.circle),
            child: Icon(icon, color: iconColor, size: 26),
          ),
        ),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: _hasFullAccess ? titleColor : Colors.grey)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        trailing: _hasFullAccess 
            ? Icon(Icons.arrow_forward_ios, size: 16, color: subtitleColor)
            : const Icon(Icons.lock_outline, size: 18, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }

  Widget _buildLevelCard(Map<String, dynamic> levelItem, Color userColor) {
  final String levelTitle = levelItem['title'];
  final int count = vocabCounts[levelTitle] ?? 0;
  
  // Light/Dark mode ကို စစ်ဆေးခြင်း
  final bool isDarkMode = Theme.of(context).brightness == Brightness.dark;

  return Container(
    margin: const EdgeInsets.symmetric(vertical: 5, horizontal: 18),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(15),
      border: Border.all(
        color: _hasFullAccess 
            ? userColor.withOpacity(0.4) 
            : (isDarkMode ? Colors.white10 : Colors.black12), 
        width: 1.2
      ),
    ),
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      leading: Opacity(
        opacity: _hasFullAccess ? 1.0 : 0.4,
        child: CircleAvatar(
          radius: 20,
          backgroundColor: levelItem['color'],
          child: Text(levelTitle, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
        ),
      ),
      // --- Title Color (Dark မှာ ဖြူ၊ Light မှာ မည်း) ---
      title: Text(
        '$levelTitle Level', 
        style: TextStyle(
          fontWeight: FontWeight.bold, 
          fontSize: 16, 
          color: _hasFullAccess 
              ? (isDarkMode ? Colors.white : Colors.black87) 
              : Colors.grey
        )
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Subtitle (Description) အရောင် ညှိခြင်း
          Text(
            levelItem['desc'], 
            style: TextStyle(
              fontSize: 12, 
              color: isDarkMode ? Colors.grey : Colors.black54
            )
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Icon(
                Icons.menu_book_rounded,
                size: 14,
                color: _hasFullAccess
              ? (isDarkMode ? Colors.white : const Color.fromARGB(221, 27, 27, 27))
              : Colors.grey
              ),
              const SizedBox(width: 5),
              // ကိန်းဂဏန်းစာသား အရောင် ညှိခြင်း
              Text(
                "စုစုပေါင်း: $count လုံး",
                style: TextStyle(
                  fontSize: 12,
                  color: _hasFullAccess
              ? (isDarkMode ? Colors.white : Colors.black87)
              : Colors.grey,
                  fontWeight: FontWeight.w500
                )
              ),
            ],
          ),
        ],
      ),
      trailing: _hasFullAccess 
          ? Icon(Icons.arrow_forward_ios, size: 18, color: userColor)
          : const Icon(Icons.lock_outline, size: 20, color: Colors.grey),
      onTap: () {
        if (_hasFullAccess) {
          Navigator.push(context, MaterialPageRoute(builder: (context) => VocabListScreen(level: levelTitle)));
        } else {
          _showPremiumDialog();
        }
      },
    ),
  );
}

  Widget _buildTrialBanner() {
    if (_isPremiumUser || !_isTrialActive) return const SizedBox.shrink();
    DateTime startTime = DateTime.parse(_trialStartedAt!).toUtc();
    int minutesLeft = 60 - DateTime.now().toUtc().difference(startTime).inMinutes;
    if (minutesLeft < 0) minutesLeft = 0;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.orange.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orangeAccent.withOpacity(0.5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.bolt, color: Colors.orangeAccent, size: 20),
          const SizedBox(width: 8),
          Text("Free Trial: $minutesLeft မိနစ် ကျန်ပါသည်", style: const TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold, fontSize: 12)),
        ],
      ),
    );
  }

  void _showPremiumDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Premium ဝယ်ယူရန်"),
        content: const Text("သင်၏ ၁ နာရီ Trial အချိန်ကုန်ဆုံးသွားပါပြီ။ N5 အပါအဝင် App တစ်ခုလုံးကို ဆက်လက်အသုံးပြုရန် Premium ဝယ်ယူပေးပါ။"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("မဝယ်သေးပါ")),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (context) => const PurchaseScreen()));
            },
            child: const Text("ဝယ်ယူမည်"),
          ),
        ],
      ),
    );
  }
}