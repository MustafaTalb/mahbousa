import 'package:flutter/material.dart';

import '../audio/sfx.dart';
import '../game/ai.dart';
import '../game/match_controller.dart';
import '../characters/avatar.dart';
import 'board_theme.dart';
import 'character_picker_screen.dart';
import 'settings_screen.dart';
import 'theme_picker_screen.dart';

const _bg = Color(0xFF1B1210);
const _panel = Color(0xFF2A1D19);
const _cream = Color(0xFFF3E5C8);
const _muted = Color(0xFFBCAAA4);
const _gold = Color(0xFFFFCA28);

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int target = 5;

  bool _precached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      precacheAvatars(context);
    }
  }

  void _start(GameMode mode, AiLevel level) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => mode == GameMode.vsComputer
          // ضد الكمبيوتر: طاولة شيطانية حسب الصعوبة
          ? CharacterPickerScreen(
              mode: mode,
              level: level,
              target: target,
              theme: infernalThemes[level.index],
            )
          : ThemePickerScreen(mode: mode, level: level, target: target),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('🎲 الطاولة المحبوسة',
                      style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                          color: _cream)),
                  const SizedBox(height: 4),
                  const Text('الخشب 5 • المارس 2 • العادي 1',
                      style: TextStyle(color: _muted)),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('الشوط لـ:',
                          style: TextStyle(color: _cream, fontSize: 15)),
                      const SizedBox(width: 8),
                      for (final n in const <int>[3, 5, 7])
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: ChoiceChip(
                            label: Text('$n'),
                            selected: target == n,
                            onSelected: (_) {
                              Sfx.play(Sound.click);
                              setState(() => target = n);
                            },
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _card('ضد الشيطان 😈', [
                          _button('سهل: العفريت',
                              () => _start(GameMode.vsComputer, AiLevel.easy)),
                          _button('متوسط: المارد',
                              () => _start(GameMode.vsComputer, AiLevel.medium)),
                          _button('محترف: شيطان العتمة',
                              () => _start(GameMode.vsComputer, AiLevel.hard)),
                        ]),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _card('مع صاحبك', [
                          _button('لاعبين على نفس الجوال',
                              () => _start(GameMode.twoPlayers, AiLevel.hard)),
                          const SizedBox(height: 4),
                          const Text(
                            'كل واحد بيلعب بدوره على نفس الجهاز',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: _muted, fontSize: 12),
                          ),
                        ]),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TextButton.icon(
                        onPressed: () {
                          Sfx.play(Sound.click);
                          _showRules();
                        },
                        icon: const Icon(Icons.menu_book, color: _gold),
                        label: const Text('القوانين وطريقة اللعب',
                            style: TextStyle(color: _gold)),
                      ),
                      const SizedBox(width: 12),
                      TextButton.icon(
                        onPressed: () {
                          Sfx.play(Sound.click);
                          Navigator.of(context).push(MaterialPageRoute<void>(
                              builder: (_) => const SettingsScreen()));
                        },
                        icon: const Icon(Icons.settings, color: _gold),
                        label: const Text('الإعدادات',
                            style: TextStyle(color: _gold)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(String title, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF4E342E)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: _cream, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }

  Widget _button(String label, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: _gold,
          foregroundColor: Colors.black,
          padding: const EdgeInsets.symmetric(vertical: 12),
        ),
        onPressed: () {
          Sfx.play(Sound.click);
          onTap();
        },
        child: Text(label,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
      ),
    );
  }

  void _showRules() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _panel,
        title: const Text('القوانين', style: TextStyle(color: _gold)),
        content: const SingleChildScrollView(
          child: Text(
            '• كل لاعب بيبدأ بـ 15 حجر بخانة وحدة، والاتنين بيمشوا باتجاهين معاكسين.\n'
            '• إذا نزلت على حجر وحيد للخصم بتحبسه، وما بيقدر يتحرك لحتى تقوم عنه.\n'
            '• الخانة اللي فيها حجرين أو أكثر، أو حجر حابس، ما حدا بيقدر ينزل عليها.\n'
            '• الدوبارة بتنلعب 4 مرات. لازم تلعب الزهرين إذا بتقدر، وإذا بتقدر تلعب واحد بس، لازم تلعب الأكبر.\n'
            '• بس تدخّل كل حجارك على بيتك بتبلش تشيل.\n'
            '• خشب: إذا حبست آخر حجر لخصمك بخانة بدايته، بتربح الدق فورًا بـ 5 نقاط.\n'
            '• مارس: إذا شلت كل حجارك قبل ما يشيل خصمك ولا حجر = نقطتين. الربح العادي = نقطة.\n'
            '• الرابح بيبلش الدق اللي بعده.\n'
            '• بين لاعبين ما في تراجع: اللي بينلعب ما بيرجع.\n\n'
            'طريقة اللعب:\n'
            '• اضغط على الحجر، وبعدين على الخانة الخضرا اللي بدك تنقله عليها.\n'
            '• الخانات الخضرا بتشمل مجموع الزهرين (مثلًا 5 و 2 = 7)، يعني بتنقل نفس الحجر بضغطة وحدة.\n'
            '• للشيل اضغط على الصندوق اللي عاليمين.\n'
            '• زر "اقتراح" (ضد الكمبيوتر بس) بيورجيك أحسن نقلة بأسهم برتقالية.\n'
            '• الأسهم الزرقا هي آخر نقلات خصمك.\n'
            '• الحجر اللي حواليه حلقة حمرا يعني محبوس.',
            style: TextStyle(color: _cream, height: 1.6),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Sfx.play(Sound.click);
              Navigator.of(context).pop();
            },
            child: const Text('تمام', style: TextStyle(color: _gold)),
          ),
        ],
      ),
    );
  }
}
