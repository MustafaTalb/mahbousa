// ذكاء الكمبيوتر: شبكة عصبية مدرّبة باللعب ضد حالها (net.dart, tool/td_train.dart).

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:mahbousa/domain/game/engine.dart';
import 'package:mahbousa/domain/game/net.dart';
import 'package:mahbousa/domain/game/net_weights.dart';

/// متوسط: الشبكة بنظرة وحدة. صعب: الشبكة + كل ردود الخصم على أحسن [netBreadth] أدوار.
enum AiLevel { medium, hard }

const int netBreadth = 5;

/// الشبكة المدرّبة، بتنفك مرة وحدة بكل isolate.
final NetEval aiNet = NetEval(Net.fromBytes(ByteData.sublistView(base64Decode(netWeightsB64))));

/// بيختار دور الكمبيوتر.
TurnOption chooseTurn(BoardState s, int p, List<int> dice, AiLevel level, Random rng) =>
    netChoose(s, p, dice, aiNet, plies: level == AiLevel.hard ? 2 : 1, breadth: netBreadth);

/// قيمة دور لـ [p] بالنقاط (نظرة وحدة): ربح فعلي = نقاطه، غير هيك تقدير الشبكة.
double turnValue(TurnOption t, int p) => aiNet.turnValue(t, p);
