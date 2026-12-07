// لغة الكتابة بالواجهة: من الإعدادات، وكل ما تتغيّر الشاشات بتنبني من جديد.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:mahbousa/data/repositories/settings_repository.dart';
import 'package:mahbousa/domain/i18n/lang.dart';

export 'package:mahbousa/domain/i18n/lang.dart';

extension LangContext on BuildContext {
  /// بالـ build: بيسمع للتغيير.
  Lang get lang => watch<SettingsRepository>().textLang;

  /// برّا الـ build (ضغطات، callbacks).
  Lang get langNow => read<SettingsRepository>().textLang;
}
