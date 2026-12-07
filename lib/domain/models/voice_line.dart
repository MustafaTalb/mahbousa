import 'package:mahbousa/domain/i18n/lang.dart';

/// جملة شخصية: النص اللي بينعرض، والـ id هو اسم ملف الصوت.
class VoiceLine {
  final String id;
  final String text;

  /// النص بالإنجليزي (`text_en` بـ lines.json). الصوت لسا عربي.
  final String? textEn;

  /// لمين الحكي: 'm' لشب، 'f' لبنت (نفس الجملة بصيغتين)، أو null إذا بتصلح للتنين.
  final String? to;

  const VoiceLine(this.id, this.text, {this.to, this.textEn});

  String textOf(Lang lang) => lang.isAr ? text : (textEn ?? text);
}
