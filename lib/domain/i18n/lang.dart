// لغة الكتابة: كل نص بالعربي والإنجليزي جنب بعض. الإنجليزي هو الأساس.

enum Lang { en, ar }

extension LangText on Lang {
  bool get isAr => this == Lang.ar;

  /// النص باللغة الحالية.
  String t(String ar, String en) => isAr ? ar : en;
}

/// نص بلغتين (للبيانات: الشخصيات، الفصول، الإنجازات...).
class Txt {
  const Txt(this.ar, this.en);

  final String ar;
  final String en;

  String of(Lang lang) => lang.t(ar, en);
}
