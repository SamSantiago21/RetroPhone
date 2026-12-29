import 'package:material_ui/material_ui.dart';

import '../home/soft_key_bar.dart';
import '../settings/retro_settings.dart';
import '../theme/lcd_theme.dart';
import 'app_entry.dart';

/// Renames the display label of one app. Clearing the field and
/// saving restores the app's own label. The parent screen shows the
/// surrounding status/title bars; this widget supplies its softkeys.
class RenameScreen extends StatefulWidget {
  const RenameScreen({
    super.key,
    required this.app,
    required this.settings,
    required this.onSave,
    required this.onBack,
  });

  final AppEntry app;
  final RetroSettings settings;
  final ValueChanged<String> onSave;
  final VoidCallback onBack;

  static const Key fieldKey = Key('rename-field');
  static const Key originalKey = Key('rename-original');

  @override
  State<RenameScreen> createState() => _RenameScreenState();
}

class _RenameScreenState extends State<RenameScreen> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.settings.displayLabel(widget.app),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    FocusManager.instance.primaryFocus?.unfocus();
    widget.onSave(_controller.text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = LcdTheme.of(context);
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ORIGINAL: ${widget.app.label}',
                  key: RenameScreen.originalKey,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: LcdTheme.style(context, LcdTypography.aboutLabel),
                ),
                const SizedBox(height: 16),
                TextField(
                  key: RenameScreen.fieldKey,
                  controller: _controller,
                  style: LcdTheme.style(context, LcdTypography.search),
                  cursorColor: colors.ink,
                  cursorWidth: 2,
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _save(),
                  decoration: InputDecoration(
                    hintText: 'NEW NAME',
                    hintStyle: LcdTheme.style(context, LcdTypography.search),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    border: UnderlineInputBorder(
                      borderSide: BorderSide(color: colors.ink, width: 2),
                      borderRadius: BorderRadius.zero,
                    ),
                    enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: colors.ink, width: 2),
                      borderRadius: BorderRadius.zero,
                    ),
                    focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: colors.ink, width: 2),
                      borderRadius: BorderRadius.zero,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'EMPTY NAME RESTORES THE ORIGINAL',
                  style: LcdTheme.style(context, LcdTypography.message),
                ),
              ],
            ),
          ),
        ),
        SoftKeyBar(
          leftLabel: 'Save',
          onLeftPressed: _save,
          rightLabel: 'Back',
          onRightPressed: widget.onBack,
        ),
      ],
    );
  }
}
