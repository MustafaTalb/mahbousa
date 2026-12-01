// ستايل شاشات القوائم (رعب): ألوان، خطوط، عنصر قائمة نصي، وراس الصفحة.

import 'package:flutter/material.dart';

import 'package:mahbousa/audio/sfx.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';

class MenuColors {
  MenuColors._();

  static const Color bg = Color(0xFF000000);
  static const Color blood = Color(0xFFD7261E);
  static const Color ember = Color(0xFFFF3B2F);
  static const Color bone = Color(0xFFEFE6D4);
  static const Color ash = Color(0xFFBCAE94);
  static const Color dim = Color(0xFF9C917A);
  static const Color gold = Color(0xFFFFD23A);
  static const Color card = Color(0xFF120708);
  static const Color cardEdge = Color(0xFF3A2A22);
}

class MenuText {
  MenuText._();

  static const String title = 'ArefRuqaa';
  static const String body = 'Amiri';

  static TextStyle titleStyle(double size) => TextStyle(
        fontFamily: title,
        fontWeight: FontWeight.w700,
        fontSize: size,
        height: 1.15,
        color: MenuColors.blood,
        shadows: const [
          Shadow(color: Color(0x8CFF2814), blurRadius: 18),
          Shadow(color: Colors.black, offset: Offset(0, 2)),
        ],
      );

  static TextStyle item(double size, {Color color = MenuColors.bone}) => TextStyle(
        fontFamily: body,
        fontWeight: FontWeight.w700,
        fontSize: size,
        height: 1.2,
        color: color,
      );

  static TextStyle small({Color color = MenuColors.dim, double size = 15}) =>
      TextStyle(fontFamily: body, fontSize: size, height: 1.3, color: color);
}

/// عنصر قائمة نصي (بدون زر)، ارتفاعه أقل شي 48.
class MenuItem extends StatefulWidget {
  final String label;
  final String? sub;
  final VoidCallback onTap;
  final bool highlight;
  final double size;

  const MenuItem({
    super.key,
    required this.label,
    required this.onTap,
    this.sub,
    this.highlight = false,
    this.size = 28,
  });

  @override
  State<MenuItem> createState() => _MenuItemState();
}

class _MenuItemState extends State<MenuItem> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final hot = widget.highlight || _down;
    final color = hot ? MenuColors.ember : MenuColors.bone;
    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: () {
          Sfx.play(Sound.click);
          widget.onTap();
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Sp.touch),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: hot ? 10 : 0,
                height: 10,
                margin: EdgeInsetsDirectional.only(end: hot ? Sp.m : 0),
                transform: Matrix4.rotationZ(0.785398),
                transformAlignment: Alignment.center,
                decoration: BoxDecoration(
                  color: MenuColors.ember,
                  boxShadow: hot
                      ? const [BoxShadow(color: MenuColors.ember, blurRadius: 10)]
                      : null,
                ),
              ),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.label,
                        style: MenuText.item(widget.size, color: color).copyWith(
                          shadows: hot
                              ? const [Shadow(color: Color(0x99FF3B2F), blurRadius: 14)]
                              : null,
                        )),
                    if (widget.sub != null)
                      Text(widget.sub!,
                          style: MenuText.small(color: MenuColors.gold, size: 15)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// راس صفحة: سهم رجوع + عنوان. ارتفاعه 48.
class MenuHeader extends StatelessWidget {
  final String title;

  const MenuHeader({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: Sp.touch,
      child: Row(
        children: [
          IconButton(
            onPressed: () {
              Sfx.play(Sound.click);
              Navigator.of(context).maybePop();
            },
            icon: const Icon(Icons.arrow_back),
            color: MenuColors.dim,
            tooltip: 'رجوع',
          ),
          const SizedBox(width: Sp.s),
          Expanded(
            child: Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MenuText.titleStyle(30).copyWith(color: MenuColors.bone, shadows: const [])),
          ),
        ],
      ),
    );
  }
}

/// خلفية الشاشات الفرعية: سواد مع وهج أحمر خفيف من تحت.
const BoxDecoration menuBackdrop = BoxDecoration(
  gradient: RadialGradient(
    center: Alignment(0, 1.4),
    radius: 1.3,
    colors: [Color(0xFF3A0D0A), Color(0xFF0A0203), Colors.black],
    stops: [0, 0.55, 1],
  ),
);
