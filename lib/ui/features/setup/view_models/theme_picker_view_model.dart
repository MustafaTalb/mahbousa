// اختيار شكل الطاولة (بين لاعبين). بيتذكر آخر اختيار.
// طاولات سكان البيت بتظهر بس بعد ما يربح اللاعب فصل الساكن بالقصة (نجمة وحدة عالأقل).

import 'package:flutter/foundation.dart';

import 'package:mahbousa/data/repositories/settings_repository.dart';
import 'package:mahbousa/data/repositories/story_repository.dart';
import 'package:mahbousa/domain/story/chapter.dart';
import 'package:mahbousa/ui/core/theme/board_theme.dart';

class ThemePickerViewModel extends ChangeNotifier {
  ThemePickerViewModel(this._settings, this._story) {
    final last = _settings.lastTheme;
    _selected = available.contains(last) ? last : 0;
  }

  final SettingsRepository _settings;
  final StoryRepository _story;
  late int _selected;

  /// رقم الشكل المختار بـ [pickerThemes].
  int get selected => _selected;

  BoardTheme get theme => pickerThemes[_selected];

  /// الشكل مفتوح: الكلاسيكية دايمًا، وطاولة الساكن إذا فصله انربح.
  bool isUnlocked(int index) {
    if (index < 0 || index >= pickerThemes.length) return false;
    final name = pickerThemes[index].name;
    if (index < boardThemes.length) return true;
    for (final c in chapters) {
      if (c.themeName == name) return _story.stars(c.id) > 0;
    }
    return false;
  }

  /// أرقام الأشكال اللي بتنعرض (بـ [pickerThemes]).
  List<int> get available => <int>[
        for (var i = 0; i < pickerThemes.length; i++)
          if (isUnlocked(i)) i,
      ];

  void select(int index) {
    if (index == _selected || !isUnlocked(index)) return;
    _selected = index;
    notifyListeners();
  }

  /// بيحفظ الاختيار لمرة الجاية.
  void confirm() => _settings.lastTheme = _selected;
}
