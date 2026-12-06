/// جملة شخصية: النص اللي بينعرض، والـ id هو اسم ملف الصوت.
class VoiceLine {
  final String id;
  final String text;

  /// لمين الحكي: 'm' لشب، 'f' لبنت (نفس الجملة بصيغتين)، أو null إذا بتصلح للتنين.
  final String? to;

  const VoiceLine(this.id, this.text, {this.to});
}
