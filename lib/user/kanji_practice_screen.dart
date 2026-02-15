import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../provider/theme.dart';
import 'kanji_writing_pad.dart';

class KanjiPracticeList extends StatelessWidget {
  const KanjiPracticeList({super.key});

  // N5 Kanji ၁၀၃ လုံး အားလုံးကို အုပ်စုအလိုက် စုစည်းထားခြင်း
  final List<String> n5Kanji = const [
    // Numbers (၁၃ လုံး)
    '一', '二', '三', '四', '五', '六', '七', '八', '九', '十', '百', '千', '万',

    // Time & Dates (၂၀ လုံး)
    '日', '月', '火', '水', '木', '金', '土', '年', '今', '週', 
    '時', '分', '午', '前', '後', '間', '毎', '先', '来', '半',

    // Nature & Elements (၁၃ လုံး)
    '山', '川', '田', '天', '気', '空', '雨', '電', '海', '花', '木', '草', '石',

    // People & Body (၁၂ လုံး)
    '人', '子', '女', '男', '父', '母', '名', '目', '耳', '口', '手', '足',

    // Directions & Positions (၁၁ လုံး)
    '上', '下', '左', '右', '中', '外', '北', '南', '東', '西', '方',

    // Verbs & Actions (၁၇ လုံး)
    '行', '来', '出', '入', '食', '飲', '見', '聞', '書', '読', '話', '買', '休', '立', '言', '思', '知',

    // School & Society (၁၅ လုံး)
    '学', '校', '先', '生', '友', '本', '文', '字', '語', '社', '国', '店', '道', '駅', '銀',

    // Adjectives & Others (၁၆ လုံး)
    '大', '小', '高', '安', '新', '古', '長', '多', '少', '白', '赤', '青', '黒', '何', '万', '円'
  ];

  @override
  Widget build(BuildContext context) {
    // ThemeProvider ကနေ userColor ကို ယူသုံးခြင်း
    final userColor = Provider.of<ThemeProvider>(context).userColor;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text("N5 Kanji Practice (103 Kanji)"),
        backgroundColor: userColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Container(
        color: isDark ? const Color(0xFF121212) : Colors.white,
        child: GridView.builder(
          padding: const EdgeInsets.all(15),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 5, // တစ်တန်းကို ၅ လုံးစီ ပြမယ်
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
          ),
          itemCount: n5Kanji.length,
          itemBuilder: (context, index) {
            return InkWell(
              onTap: () {
                // Writing Pad ဆီသို့ targetKanji ပို့လိုက်ခြင်း
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => KanjiPadScreen(targetKanji: n5Kanji[index]),
                  ),
                );
              },
              child: Container(
                decoration: BoxDecoration(
                  color: userColor.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: userColor.withOpacity(0.2)),
                ),
                alignment: Alignment.center,
                child: Text(
                  n5Kanji[index],
                  style: TextStyle(
                    fontSize: 26, 
                    fontWeight: FontWeight.bold, 
                    color: userColor
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}