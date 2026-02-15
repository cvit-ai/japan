import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MusicProvider with ChangeNotifier {
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isPlaying = false;
  bool _isBuffering = false;
  List<dynamic> _musicList = [];
  String? _currentUrl;
  String _currentTitle = "No song selected";

  bool get isPlaying => _isPlaying;
  bool get isBuffering => _isBuffering;
  List<dynamic> get musicList => _musicList;
  String? get currentUrl => _currentUrl;
  String get currentTitle => _currentTitle;

  MusicProvider() {
    fetchMusic();
    
    // Player State ကို စောင့်ကြည့်ခြင်း
    _audioPlayer.onPlayerStateChanged.listen((state) {
      _isPlaying = state == PlayerState.playing;
      // သီချင်းပွင့်ပြီဆိုလျှင် Loading ပိတ်ရန်
      if (state == PlayerState.playing || state == PlayerState.paused || state == PlayerState.stopped) {
        _isBuffering = false;
      }
      notifyListeners();
    });

    // သီချင်းပြီးဆုံးသွားပါက နောက်တစ်ပုဒ် အလိုအလျောက်ဖွင့်ရန် (Auto-next)
    _audioPlayer.onPlayerComplete.listen((event) {
      playNext();
    });
  }

  // ၁။ သီချင်းများကို နောက်ဆုံးတင်သောဖိုင် အပေါ်ဆုံးရောက်အောင် ဆွဲထုတ်ခြင်း
  Future<void> fetchMusic() async {
    try {
      // created_at သို့မဟုတ် id ကို ascending: false ထားခြင်းဖြင့် အသစ်ကို အပေါ်တင်မည်
      final data = await Supabase.instance.client
          .from('music')
          .select()
          .order('created_at', ascending: false); 

      _musicList = data;
      
      if (_musicList.isNotEmpty && _currentUrl == null) {
        _currentUrl = _musicList[0]['url'];
        _currentTitle = _musicList[0]['title'];
      }
      notifyListeners();
    } catch (e) {
      debugPrint("Music Fetch Error: $e");
    }
  }

  // ၂။ Next Track Logic (Auto-next အတွက်)
  void playNext() {
    if (_musicList.isEmpty) return;
    
    int currentIndex = _musicList.indexWhere((m) => m['url'] == _currentUrl);
    // နောက်တစ်ပုဒ် Index (နောက်ဆုံးဆိုလျှင် ပထမဆုံးပြန်သွားမည်)
    int nextIndex = (currentIndex + 1) % _musicList.length;
    
    changeMusic(_musicList[nextIndex] as Map<String, dynamic>);
  }

  void stopMusic() {
    _audioPlayer.stop();
    _isPlaying = false;
    _isBuffering = false;
    notifyListeners();
  }

  void togglePlay() {
    if (_currentUrl == null) return;
    
    if (_isPlaying) {
      _audioPlayer.pause();
    } else {
      _isBuffering = true;
      notifyListeners();
      _audioPlayer.play(UrlSource(_currentUrl!));
    }
  }

  // ၃။ သီချင်းပြောင်းလျှင် အရင်ဟာကို ရပ်ပြီးမှ အသစ်ကို ဖွင့်ခြင်း
  void changeMusic(Map<String, dynamic> music) {
    _isBuffering = true;
    _currentUrl = music['url'];
    _currentTitle = music['title'];
    notifyListeners(); 

    _audioPlayer.stop().then((_) {
      if (_currentUrl != null) {
        _audioPlayer.play(UrlSource(_currentUrl!));
      }
    });
  }

  Future<void> deleteMusic(String id) async {
    try {
      await Supabase.instance.client.from('music').delete().match({'id': id});
      _musicList.removeWhere((item) => item['id'].toString() == id);
      
      if (_currentUrl != null && _musicList.indexWhere((m) => m['url'] == _currentUrl) == -1) {
        stopMusic();
        _currentUrl = null;
        _currentTitle = "No song selected";
      }
      notifyListeners();
    } catch (e) {
      debugPrint("Delete Error: $e");
    }
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }
}