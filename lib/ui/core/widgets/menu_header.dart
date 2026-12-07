// راس الصفحات الفرعية.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:mahbousa/ui/core/lang.dart';
import 'package:mahbousa/data/repositories/audio_repository.dart';
import 'package:mahbousa/ui/core/theme/menu_theme.dart';
import 'package:mahbousa/ui/core/theme/spacing.dart';

/// راس صفحة: سهم رجوع + عنوان. ارتفاعه 48.
class MenuHeader extends StatelessWidget {
  final String title;

  const MenuHeader({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: Sp.touch,
      child: Row(
        children: [
          IconButton(
            onPressed: () {
              context.read<AudioRepository>().play(Sound.click);
              Navigator.of(context).maybePop();
            },
            icon: const Icon(Icons.arrow_back),
            color: MenuColors.dim,
            tooltip: context.lang.t('رجوع', 'Back'),
          ),
          const SizedBox(width: Sp.s),
          Expanded(
            child: Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MenuText.titleStyle(30).copyWith(color: MenuColors.bone, shadows: const [])),
          ),
        ],
      ),
    );
  }
}
