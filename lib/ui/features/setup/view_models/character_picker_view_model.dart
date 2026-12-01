// اختيار الشخصيات. بيتذكر آخر اختيار.

import 'package:flutter/foundation.dart';

import 'package:mahbousa/data/repositories/settings_repository.dart';

class CharacterPickerViewModel extends ChangeNotifier {
  CharacterPickerViewModel(this._settings) : _picks = List<int>.of(_settings.lastPicks);

  final SettingsRepository _settings;
  final List<int> _picks;

  /// [الأبيض، الأسود] (ضد الكمبيوتر الأسود هو الشيطان).
  List<int> get picks => List<int>.unmodifiable(_picks);

  void choose(int player, int index) {
    if (_picks[player] == index) return;
    _picks[player] = index;
    notifyListeners();
  }

  /// بيحفظ الاختيار لمرة الجاية.
  void confirm() => _settings.lastPicks = _picks;
}
