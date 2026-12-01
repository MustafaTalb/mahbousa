// عنصر قائمة نصي (ستايل الرعب).

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/ui/core/theme/menu_theme.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';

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
          context.read<AudioRepository>().play(Sound.click);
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
