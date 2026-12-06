// اللاعب الآلي كخدمة قابلة للحقن: بالتطبيق بيفكّر بـ isolate لحاله، وبالاختبارات مباشرة.

import 'dart:isolate';
import 'dart:math';

import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/domain/game/resign.dart' as resign;
import 'package:mahbousa/domain/game/resign.dart' show ResignAdvice;
import 'package:mahbousa/domain/story/jar.dart' as jar;

/// بيختار دور كامل للاعب [player] بالزهر [dice].
abstract interface class AiPlayer {
  Future<TurnOption> choose(BoardState board, int player, List<int> dice, AiLevel level, int seed);

  /// نصيحة تسليم لـ [human] (دوره يرمي)، أو null.
  Future<ResignAdvice?> adviseResign(BoardState board, int human, int seed);

  /// [resigner] بيسلّم الدق بنفسه: قديش نقطة بياخد الخصم (1 أو 2).
  Future<int> resignPoints(BoardState board, int resigner);

  /// القمقم (وضع القصة): الكومة اللي بيسجنها الساكن من حجار [hero]، أو null.
  Future<int?> jarTarget(BoardState board, int hero);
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
      Isolate.run(() => resign.adviseResign(board, human));

  @override
  Future<int> resignPoints(BoardState board, int resigner) =>
      Isolate.run(() => resign.resignPoints(board, resigner));

  @override
  Future<int?> jarTarget(BoardState board, int hero) =>
      Isolate.run(() => jar.jarTarget(board, hero));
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
      resign.adviseResign(board, human);

  @override
  Future<int> resignPoints(BoardState board, int resigner) async =>
      resign.resignPoints(board, resigner);

  @override
  Future<int?> jarTarget(BoardState board, int hero) async => jar.jarTarget(board, hero);
}
