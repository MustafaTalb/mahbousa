// شمعة البركة (شيخ الشموع): بيحط شمعة على عدّاد قدرتك، وبآخر كل دور إله بتاكل من شحنتك.
// القدرة الجاهزة (عدّاد مليان) ما بتقرب عليها. بتنطفي لما تحبسله حجر، وبيرجع يولّعها بعد
// [candleRelight] أدوار إله. للقدرة بس: الزهر ما بيتغيّر.

import 'dart:math';

/// كم بتاكل بكل دور إله، وبعد كم دور إله بيرجع يولّعها.
const int candleDrain = 8;
const int candleRelight = 3;

/// كم بتاكل الشمعة من [charge] هالدور ([full] = العدّاد المليان: ما بتاكل منه).
int candleBite(int charge, int full) => charge >= full ? 0 : min(candleDrain, charge);
