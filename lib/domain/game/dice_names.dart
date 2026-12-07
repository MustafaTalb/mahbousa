// أسماء رميات الزهر متل ما بتنقال عالطاولة (أصلها فارسي/تركي):
// يك 1، دو 2، سي 3، جهار 4، بيش 5، شيش 6. الكبير أول: "شيش بيش" = 6 و 5.
// الجوز إلو اسم خاص: هبيك، دوبارة، دوسة، دورجي، دبش، دوشيش.

import 'package:mahbousa/domain/i18n/lang.dart';

const Map<int, String> dieNames = <int, String>{
  1: 'يك',
  2: 'دو',
  3: 'سي',
  4: 'جهار',
  5: 'بيش',
  6: 'شيش'
};

const Map<int, String> doubleNames = <int, String>{
  1: 'هبيك',
  2: 'دوبارة',
  3: 'دوسة',
  4: 'دورجي',
  5: 'دبش',
  6: 'دوشيش',
};

/// نفس الأسماء بحروف لاتينية (للإنجليزي).
const Map<int, String> dieNamesEn = <int, String>{
  1: 'Yek',
  2: 'Du',
  3: 'Se',
  4: 'Jahar',
  5: 'Besh',
  6: 'Shesh'
};

const Map<int, String> doubleNamesEn = <int, String>{
  1: 'Habik',
  2: 'Dubara',
  3: 'Dusa',
  4: 'Dorji',
  5: 'Dabsh',
  6: 'Dushesh',
};

/// اسم الرمية، مثلًا (6, 5) -> "شيش بيش"، (2, 2) -> "دوبارة".
String rollName(int a, int b, [Lang lang = Lang.ar]) {
  final singles = lang.isAr ? dieNames : dieNamesEn;
  if (a == b) return (lang.isAr ? doubleNames : doubleNamesEn)[a]!;
  final hi = a > b ? a : b;
  final lo = a > b ? b : a;
  return '${singles[hi]} ${singles[lo]}';
}
