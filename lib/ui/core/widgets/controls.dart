// أزرار وخيارات اللعبة كلها بلغة وحدة: لون مميّز واحد هو النحاس (متل ميداليات اللعب وإطارات الكروت)،
// والأحمر بس للخطر (اطلع، استسلم) وللعناوين. الخط Amiri (والإنجليزي IM Fell).

import 'package:material_ui/material_ui.dart';

import 'package:mahbousa/ui/core/theme/bronze.dart';
import 'package:mahbousa/ui/core/theme/menu_theme.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';

enum ButtonKind {
  /// الكبسة الرئيسية بالشاشة (ادخل، يلا نلعب، كمّل): عتمة حمرا بحافة نحاس.
  main,

  /// زر عادي: عتمة بحافة نحاس.
  normal,

  /// خطر (اطلع، استسلم): حافة ونص أحمر.
  danger,
}

/// ستايل زر بلغة اللعبة.
ButtonStyle menuButtonStyle([ButtonKind kind = ButtonKind.normal]) {
  final (fill, edge, text) = switch (kind) {
    ButtonKind.main => (const Color(0xFF4A0C09), bronzeLight, MenuColors.bone),
    ButtonKind.normal => (const Color(0xFF140C08), bronzeLine, MenuColors.bone),
    ButtonKind.danger => (const Color(0xFF140708), MenuColors.blood, MenuColors.ember),
  };
  return ElevatedButton.styleFrom(
    backgroundColor: fill,
    foregroundColor: text,
    disabledBackgroundColor: const Color(0xFF0E0806),
    disabledForegroundColor: MenuColors.dim,
    elevation: 0,
    minimumSize: const Size(Sp.touch * 2, Sp.touch),
    padding: const EdgeInsets.symmetric(horizontal: Sp.l, vertical: Sp.s),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Sp.s),
      side: BorderSide(color: edge, width: kind == ButtonKind.main ? 1.6 : 1.2),
    ),
    textStyle: MenuText.item(18),
  ).copyWith(
    overlayColor: WidgetStatePropertyAll(bronzeLight.withValues(alpha: 0.12)),
    shadowColor: const WidgetStatePropertyAll(Colors.transparent),
  );
}

/// زر بلغة اللعبة (بدون صوت؛ اللي بيستعمله بيشغّل الكبسة).
class MenuButton extends StatelessWidget {
  const MenuButton(this.label,
      {super.key, required this.onPressed, this.kind = ButtonKind.normal, this.icon});

  final String label;
  final VoidCallback? onPressed;
  final ButtonKind kind;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final style = menuButtonStyle(kind);
    final text = Text(label, maxLines: 1, overflow: TextOverflow.ellipsis);
    return icon == null
        ? ElevatedButton(style: style, onPressed: onPressed, child: text)
        : ElevatedButton.icon(
            style: style, onPressed: onPressed, icon: Icon(icon, size: 20), label: text);
  }
}

/// خيار من مجموعة (لغة، مستوى، طول الشوط): المختار بحافة نحاس فاتحة، والباقي هادي.
class ChoiceTile extends StatelessWidget {
  const ChoiceTile(
      {super.key, required this.label, required this.selected, required this.onTap, this.leading});

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          padding: const EdgeInsets.symmetric(horizontal: Sp.m),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF22160C) : const Color(0x99120A08),
            borderRadius: BorderRadius.circular(Sp.s),
            border: Border.all(
                color: selected ? bronzeLight : MenuColors.cardEdge, width: selected ? 1.5 : 1),
            boxShadow: selected
                ? [BoxShadow(color: bronzeLight.withValues(alpha: 0.18), blurRadius: 10)]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: Sp.xs)],
              Flexible(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MenuText.item(16, color: selected ? MenuColors.bone : MenuColors.dim)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// شكل النوافذ (القوانين، الإيقاف، التأكيد): عتمة بإطار نحاس.
ShapeBorder get bronzeDialogShape => RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Sp.m),
      side: const BorderSide(color: bronzeLine, width: 1.2),
    );

const Color dialogFill = Color(0xF50E0806);

/// ثيم التطبيق: الخط، والأزرار والنوافذ والمفاتيح بالنحاس.
ThemeData mahbousaTheme() {
  const scheme = ColorScheme.dark(
    primary: bronzeLight,
    onPrimary: Colors.black,
    secondary: bronzeLine,
    surface: MenuColors.card,
    onSurface: MenuColors.bone,
    error: MenuColors.ember,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: MenuText.body,
    fontFamilyFallback: const [MenuText.latin],
    scaffoldBackgroundColor: MenuColors.bg,
    elevatedButtonTheme: ElevatedButtonThemeData(style: menuButtonStyle()),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: MenuColors.ash,
        textStyle: MenuText.item(16),
        minimumSize: const Size(Sp.touch, Sp.touch),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: MenuColors.ash),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: dialogFill,
      shape: bronzeDialogShape,
      titleTextStyle: MenuText.titleStyle(24),
      contentTextStyle: MenuText.small(color: MenuColors.bone, size: 16),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: MenuColors.card,
      contentTextStyle: MenuText.small(color: MenuColors.bone, size: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Sp.s),
        side: const BorderSide(color: bronzeLine),
      ),
      behavior: SnackBarBehavior.floating,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? bronzeLight : MenuColors.dim),
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? bronzeDeep : const Color(0xFF221814)),
      trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? bronzeLine : MenuColors.cardEdge),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: bronzeLine,
      inactiveTrackColor: MenuColors.cardEdge,
      thumbColor: bronzeLight,
      overlayColor: bronzeLight.withValues(alpha: 0.12),
      trackHeight: 3,
    ),
  );
}
