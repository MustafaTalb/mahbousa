// اختيار شكل الطاولة (بين لاعبين). بيتذكر آخر اختيار.

import 'package:flutter/foundation.dart';

import 'package:mahbousa/data/repositories/settings_repository.dart';

class ThemePickerViewModel extends ChangeNotifier {
  ThemePickerViewModel(this._settings) : _selected = _settings.lastTheme;

  final SettingsRepository _settings;
  int _selected;

  int get selected => _selected;

  void select(int index) {
    if (index == _selected) return;
    _selected = index;
    notifyListeners();
  }

  /// بيحفظ الاختيار لمرة الجاية.
  void confirm() => _settings.lastTheme = _selected;
}
