import 'package:material_ui/material_ui.dart';

import '../theme/lcd_theme.dart';
import '../widgets/lcd_selectable_row.dart';

enum MainMenuItem { apps, phoneSettings, about }

extension MainMenuItemDetails on MainMenuItem {
  int get number => index + 1;

  String get label => switch (this) {
    MainMenuItem.apps => 'Apps',
    MainMenuItem.phoneSettings => 'Phone settings',
    MainMenuItem.about => 'About',
  };
}

class MainMenu extends StatelessWidget {
  const MainMenu({
    super.key,
    required this.selectedItem,
    required this.onTapItem,
  });

  final MainMenuItem? selectedItem;
  final ValueChanged<MainMenuItem> onTapItem;

  static const Key listKey = Key('main-menu');
  static Key itemKey(MainMenuItem item) =>
      ValueKey<String>('menu-item-${item.name}');

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: listKey,
      padding: EdgeInsets.zero,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 20, 16, 12),
          child: Text('MENU', style: LcdTypography.menuTitle),
        ),
        for (final item in MainMenuItem.values)
          LcdSelectableRow(
            key: itemKey(item),
            leading: '${item.number}',
            label: item.label,
            selected: selectedItem == item,
            onTap: () => onTapItem(item),
          ),
      ],
    );
  }
}
