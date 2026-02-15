import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../provider/music_provider.dart';
import 'dart:math' as math;

class MusicPlayerWidget extends StatefulWidget {
  const MusicPlayerWidget({super.key});

  @override
  State<MusicPlayerWidget> createState() => _MusicPlayerWidgetState();
}

class _MusicPlayerWidgetState extends State<MusicPlayerWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    // Animation controller ကို သီချင်းဖွင့်နေချိန် icon လေး လည်နေစေရန် ဆောက်သည်
    _controller = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final musicProvider = Provider.of<MusicProvider>(context);

    // သီချင်းဖွင့်နေရင် Animation ကို စတင်ပြီး၊ ရပ်ထားရင် Animation ကို ရပ်မည်
    if (musicProvider.isPlaying) {
      _controller.repeat();
    } else {
      _controller.stop();
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Play/Pause Button with Animation
        GestureDetector(
          onTap: () => musicProvider.togglePlay(),
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return Transform.rotate(
                // ဖွင့်ထားရင် လည်နေမည်၊ ပိတ်ထားရင် မလည်တော့ပါ
                angle: musicProvider.isPlaying ? _controller.value * 2 * math.pi : 0,
                child: child,
              );
            },
            child: Icon(
              musicProvider.isPlaying ? Icons.music_note_rounded : Icons.music_off_rounded,
              color: musicProvider.isPlaying ? Colors.white : Colors.white.withOpacity(0.6),
              size: 28,
            ),
          ),
        ),
        
        // သီချင်းဖွင့်နေတဲ့အချိန်မှာပဲ Next Button ကို ပြချင်ရင် အောက်ပါအတိုင်း ထည့်နိုင်ပါတယ်
        if (musicProvider.isPlaying)
          IconButton(
            constraints: const BoxConstraints(),
            padding: const EdgeInsets.only(left: 8, right: 12),
            icon: const Icon(Icons.skip_next_rounded, color: Colors.white, size: 24),
            onPressed: () => musicProvider.playNext(),
          ),
      ],
    );
  }
}