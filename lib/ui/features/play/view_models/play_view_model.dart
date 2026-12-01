// بعد "العب": طول الشوط، وهل في شوط ما خلص (لازم نسأل قبل ما يروح).

import 'package:flutter/foundation.dart';

import 'package:mahbousa/data/repositories/saved_match_repository.dart';

class PlayViewModel extends ChangeNotifier {
  PlayViewModel(this._savedMatch);

  final SavedMatchRepository _savedMatch;

  static const List<int> lengths = <int>[3, 5, 7];

  int _target = 5;
  int get target => _target;

  bool get hasUnfinishedMatch => _savedMatch.data != null;

  void selectTarget(int value) {
    if (value == _target || !lengths.contains(value)) return;
    _target = value;
    notifyListeners();
  }
}
