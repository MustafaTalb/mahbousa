// الشاشة الرئيسية: هل في شوط ما خلص، وشو بينكتب عنه.

import 'package:flutter/foundation.dart';

import 'package:mahbousa/data/repositories/saved_match_repository.dart';
import 'package:mahbousa/domain/models/character.dart';
import 'package:mahbousa/ui/features/game/view_models/game_view_model.dart';

/// معلومات الشوط المحفوظ للعرض.
@immutable
class ResumeInfo {
  /// الحفظ كامل (لبناء شاشة اللعب).
  final Map<String, dynamic> data;

  /// مثلًا: "ضد العفريت • 3 : 1".
  final String line;

  const ResumeInfo(this.data, this.line);
}

class HomeViewModel extends ChangeNotifier {
  HomeViewModel(this._savedMatch) {
    _savedMatch.summary.addListener(notifyListeners);
  }

  final SavedMatchRepository _savedMatch;

  /// null إذا ما في شوط صالح نكمّله.
  ResumeInfo? get resume {
    final d = _savedMatch.data;
    if (d == null) return null;
    final info = GameViewModel.peek(d);
    if (info == null) return null;
    try {
      final ids = (d['players'] as List<dynamic>).cast<String>();
      final all = <Character>[...characters, ...demons];
      final names = <String>[for (final id in ids) all.firstWhere((c) => c.id == id).name];
      final vs = info.mode == GameMode.vsComputer ? 'ضد ${names[1]}' : '${names[0]} ضد ${names[1]}';
      return ResumeInfo(d, '$vs • ${info.score[0]} : ${info.score[1]}');
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    _savedMatch.summary.removeListener(notifyListeners);
    super.dispose();
  }
}
