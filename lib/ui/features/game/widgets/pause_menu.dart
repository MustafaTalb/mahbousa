// قائمة الإيقاف: كمّل، سلّم الدق، عيد الشوط، الإعدادات، اطلع (أزرار بنص القائمة).

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:mahbousa/ui/core/lang.dart';
import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/ui/core/theme/menu_theme.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';

enum PauseChoice { resume, resign, restart, settings, exit }

/// شو اختار من القائمة، ومع التسليم قديش نقطة.
typedef PauseResult = ({PauseChoice choice, int points});

class PauseMenu extends StatelessWidget {
  const PauseMenu({super.key, required this.resignLabel, required this.resignCost});

  /// نص زر التسليم، أو null إذا ما في دق عم ينلعب.
  final String? resignLabel;

  /// قديش بيكلّف التسليم (1 أو 2)، بيوصل بعد لحظة من الشبكة.
  final Future<int>? resignCost;

  @override
  Widget build(BuildContext context) {
    final l = context.lang;
    void close(PauseChoice c, [int points = 0]) =>
        Navigator.of(context).pop<PauseResult>((choice: c, points: points));
    const gap = SizedBox(height: Sp.s);
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: Sp.xl, vertical: Sp.m),
      backgroundColor: const Color(0xF20E0506),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Sp.m),
        side: const BorderSide(color: MenuColors.cardEdge),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 300),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Sp.m),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.t('اللعب واقف', 'Paused'),
                  textAlign: TextAlign.center, style: MenuText.titleStyle(24)),
              const SizedBox(height: Sp.m),
              _PauseButton(
                key: const Key('pause_resume'),
                label: l.t('كمّل', 'Continue'),
                main: true,
                onTap: () => close(PauseChoice.resume),
              ),
              if (resignLabel != null && resignCost != null) ...[
                gap,
                FutureBuilder<int>(
                  future: resignCost,
                  builder: (context, snap) {
                    final pts = snap.data;
                    return _PauseButton(
                      key: const Key('pause_resign'),
                      label: resignLabel!,
                      note: switch (pts) {
                        null => '...',
                        2 => l.t('بنقطتين', '2 points'),
                        _ => l.t('بنقطة', '1 point'),
                      },
                      onTap: pts == null ? null : () => close(PauseChoice.resign, pts),
                    );
                  },
                ),
              ],
              gap,
              _PauseButton(
                key: const Key('pause_restart'),
                label: l.t('عيد الشوط', 'Restart match'),
                note: l.t('من صفر', 'from zero'),
                onTap: () => close(PauseChoice.restart),
              ),
              gap,
              _PauseButton(
                key: const Key('pause_settings'),
                label: l.t('الإعدادات', 'Settings'),
                onTap: () => close(PauseChoice.settings),
              ),
              gap,
              _PauseButton(
                key: const Key('pause_exit'),
                label: l.t('اطلع', 'Exit'),
                danger: true,
                onTap: () => close(PauseChoice.exit),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// زر بالقائمة: إطار غامق والكتابة بالنص، و[note] صغيرة ذهبية جنبها.
class _PauseButton extends StatefulWidget {
  const _PauseButton({
    super.key,
    required this.label,
    required this.onTap,
    this.note,
    this.main = false,
    this.danger = false,
  });

  final String label;
  final String? note;
  final VoidCallback? onTap;
  final bool main;
  final bool danger;

  @override
  State<_PauseButton> createState() => _PauseButtonState();
}

class _PauseButtonState extends State<_PauseButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final edge = widget.main
        ? MenuColors.gold.withValues(alpha: 0.8)
        : widget.danger
            ? MenuColors.blood.withValues(alpha: 0.7)
            : MenuColors.cardEdge;
    final text = widget.danger ? MenuColors.ember : MenuColors.bone;
    final note = widget.note;
    return Semantics(
      button: true,
      enabled: widget.onTap != null,
      label: note == null ? widget.label : '${widget.label}${context.lang.t('، ', ', ')}$note',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.onTap == null
            ? null
            : () {
                context.read<AudioRepository>().play(Sound.click);
                widget.onTap!();
              },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          height: 44,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: Sp.m),
          decoration: BoxDecoration(
            color: _down
                ? const Color(0xFF2A1210)
                : widget.main
                    ? const Color(0xFF241A0C)
                    : MenuColors.card,
            borderRadius: BorderRadius.circular(Sp.s),
            border: Border.all(color: edge, width: widget.main ? 1.5 : 1),
          ),
          child: Text.rich(
            TextSpan(
              text: widget.label,
              style: MenuText.item(18, color: text),
              children: [
                if (note != null)
                  TextSpan(
                    text: '  $note',
                    style: MenuText.small(color: MenuColors.gold, size: 14),
                  ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
