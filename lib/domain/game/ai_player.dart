// اللاعب الآلي كخدمة قابلة للحقن: بالتطبيق بيفكّر بـ isolate لحاله، وبالاختبارات مباشرة.

import 'dart:isolate';
import 'dart:math';

import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/domain/game/resign.dart' as resign;
import 'package:mahbousa/domain/game/resign.dart' show ResignAdvice;
import 'package:mahbousa/domain/story/cursed_dice.dart';

/// بيختار دور كامل للاعب [player] بالزهر [dice].
abstract interface class AiPlayer {
  Future<TurnOption> choose(BoardState board, int player, List<int> dice, AiLevel level, int seed);

  /// نصيحة تسليم لـ [human] (دوره يرمي)، أو null.
  Future<ResignAdvice?> adviseResign(BoardState board, int human, int seed);

  /// الزهر الملعون (وضع القصة): بدّه يعيد الرمية؟
  Future<bool> wantsReroll(BoardState board, int player, int d1, int d2);

  /// فرصة ربح [forPlayer] ودور [toMove] يرمي (الرهان بوضع القصة).
  Future<double> winChance(BoardState board, int toMove, int forPlayer, int seed);
}

/// التفكير بـ isolate منفصل، لحتى ما يعلّق الأنميشن (المحترف بيحسب ردود الخصم).
class IsolateAiPlayer implements AiPlayer {
  const IsolateAiPlayer();

  @override
  Future<TurnOption> choose(
          BoardState board, int player, List<int> dice, AiLevel level, int seed) =>
      Isolate.run(() => chooseTurn(board, player, dice, level, Random(seed)));

  @override
  Future<ResignAdvice?> adviseResign(BoardState board, int human, int seed) =>
      Isolate.run(() => resign.adviseResign(board, human, Random(seed)));

  @override
  Future<bool> wantsReroll(BoardState board, int player, int d1, int d2) =>
      Isolate.run(() => shouldReroll(board, player, d1, d2));

  @override
  Future<double> winChance(BoardState board, int toMove, int forPlayer, int seed) =>
      Isolate.run(() => resign.estimateWinChance(board, toMove, forPlayer, Random(seed)));
}

/// نفس الحساب بدون isolate (للاختبارات).
class InlineAiPlayer implements AiPlayer {
  const InlineAiPlayer();

  @override
  Future<TurnOption> choose(
          BoardState board, int player, List<int> dice, AiLevel level, int seed) async =>
      chooseTurn(board, player, dice, level, Random(seed));

  @override
  Future<ResignAdvice?> adviseResign(BoardState board, int human, int seed) async =>
      resign.adviseResign(board, human, Random(seed));

  @override
  Future<bool> wantsReroll(BoardState board, int player, int d1, int d2) async =>
      shouldReroll(board, player, d1, d2);

  @override
  Future<double> winChance(BoardState board, int toMove, int forPlayer, int seed) async =>
      resign.estimateWinChance(board, toMove, forPlayer, Random(seed), rollouts: 20);
}
