import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mahbousa/domain/game/ai.dart';
import 'package:mahbousa/domain/game/ai_player.dart';
import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/ui/features/game/view_models/game_view_model.dart';

GameViewModel _ctrl(GameMode mode, [Map<String, dynamic>? resume]) =>
    GameViewModel(
        mode: mode, level: AiLevel.medium, target: 5, resume: resume, ai: const InlineAiPlayer());

/// JSON round trip, like shared_preferences does.
Map<String, dynamic> _rt(Map<String, dynamic>? j) =>
    jsonDecode(jsonEncode(j)) as Map<String, dynamic>;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Map<String, dynamic> base(GameMode mode) => <String, dynamic>{
        'v': 1,
        'mode': mode.name,
        'level': AiLevel.medium.name,
        'target': 5,
        'score': <int>[2, 3],
        'current': white,
        'lastMoves': <List<int>>[],
      };

  test('mid-turn save keeps dice and played moves (no re-roll)', () {
    final saved = <String, dynamic>{
      ...base(GameMode.twoPlayers),
      'phase': 'turn',
      'board': BoardState.initial().toJson(),
      'dice': <int>[6, 5],
      'moves': <List<int>>[
        <int>[23, 17, 6],
      ],
    };
    final c = _ctrl(GameMode.twoPlayers, _rt(saved));
    expect(c.phase, Phase.moving);
    expect(c.score, <int>[2, 3]);
    expect(<int>[c.d1, c.d2], <int>[6, 5]);
    expect(c.remaining, <int>[5]);
    expect(c.board.cnt[23], 14);
    expect(c.board.tc[17], white);
    expect(c.allowed, isNotEmpty);
    expect(c.allowed.every((m) => m.die == 5), isTrue);
    // Saving again gives back the same turn.
    final again = _rt(c.toJson());
    expect(again['phase'], 'turn');
    expect(again['dice'], <int>[6, 5]);
    expect(again['moves'], <List<int>>[
      <int>[23, 17, 6],
    ]);
    expect(again['board'], BoardState.initial().toJson());
    c.dispose();
  });

  test('waiting for roll restores board, score and player', () {
    final board = BoardState.initial()
        .applyMove(white, const Move(23, 18, 5))
        .state;
    final saved = <String, dynamic>{
      ...base(GameMode.twoPlayers),
      'current': black,
      'phase': 'roll',
      'board': board.toJson(),
      'lastMoves': <List<int>>[
        <int>[23, 18, 5],
      ],
    };
    final c = _ctrl(GameMode.twoPlayers, _rt(saved));
    expect(c.phase, Phase.waitingRoll);
    expect(c.current, black);
    expect(c.board.key, board.key);
    expect(c.lastMoves.single.to, 18);
    c.dispose();
  });

  test('game over screen comes back with the result', () {
    final saved = <String, dynamic>{
      ...base(GameMode.vsComputer),
      'phase': 'over',
      'board': BoardState.initial().toJson(),
      'result': <int>[black, WinKind.mars.index],
    };
    final c = _ctrl(GameMode.vsComputer, _rt(saved));
    expect(c.phase, Phase.gameOver);
    expect(c.lastResult?.kind, WinKind.mars);
    expect(c.score, <int>[2, 3]);
    c.nextGame();
    expect(c.current, black); // winner starts
    c.dispose();
  });

  test('broken or mismatched saves start a fresh match', () {
    final bad = <String, dynamic>{
      ...base(GameMode.twoPlayers),
      'phase': 'turn',
      'board': BoardState.initial().toJson(),
      'dice': <int>[6, 5],
      'moves': <List<int>>[
        <int>[0, 6, 6], // not a white checker
      ],
    };
    final c = _ctrl(GameMode.twoPlayers, _rt(bad));
    expect(c.phase, Phase.opening);
    expect(c.score, <int>[0, 0]);
    c.dispose();

    final other = _ctrl(GameMode.vsComputer, _rt(base(GameMode.twoPlayers)));
    expect(other.phase, Phase.opening);
    other.dispose();
  });

  test('finished match is not saved', () {
    final saved = <String, dynamic>{
      ...base(GameMode.twoPlayers),
      'score': <int>[5, 3],
      'phase': 'over',
      'board': BoardState.initial().toJson(),
      'result': <int>[white, WinKind.normal.index],
    };
    final c = _ctrl(GameMode.twoPlayers, _rt(saved));
    expect(c.phase, Phase.opening); // rejected, fresh match
    c.dispose();
    expect(GameViewModel.peek(_rt(base(GameMode.vsComputer)))?.score,
        <int>[2, 3]);
  });
}
