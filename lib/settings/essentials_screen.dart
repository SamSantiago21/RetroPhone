import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../apps/app_catalog.dart';
import '../apps/app_entry.dart';
import '../theme/lcd_theme.dart';
import 'retro_settings.dart';

/// Picker for essential apps shown on Home. Single tap toggles immediately
/// with a brief pressed highlight; checked apps display a pixel checkbox.
class EssentialsScreen extends StatefulWidget {
  const EssentialsScreen({
    super.key,
    required this.catalog,
    required this.settings,
  });

  final AppCatalog catalog;
  final RetroSettings settings;

  static const Key listKey = Key('essentials-list');
  static const Key loadingKey = Key('essentials-loading');
  static const Key emptyKey = Key('essentials-empty');
  static Key checkboxKey(String id) =>
      ValueKey<String>('essential-checkbox-$id');

  @override
  State<EssentialsScreen> createState() => _EssentialsScreenState();
}

class _EssentialsScreenState extends State<EssentialsScreen> {
  List<AppEntry> _apps = const [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final apps = sortAppEntries(await widget.catalog.loadApps());
      if (!mounted) return;
      setState(() {
        _apps = apps;
        _loaded = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loaded = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.settings,
      builder: (context, _) {
        if (!_loaded) {
          return Center(
            child: Text(
              'LOADING',
              key: EssentialsScreen.loadingKey,
              style: LcdTheme.style(context, LcdTypography.message),
            ),
          );
        }
        if (_apps.isEmpty) {
          return Center(
            child: Text(
              'NO APPS FOUND',
              key: EssentialsScreen.emptyKey,
              style: LcdTheme.style(context, LcdTypography.message),
            ),
          );
        }
        return ListView.builder(
          key: EssentialsScreen.listKey,
          padding: EdgeInsets.zero,
          itemCount: _apps.length,
          itemBuilder: (context, index) {
            final app = _apps[index];
            final label = widget.settings.displayLabel(app);
            final checked = widget.settings.isEssential(app.id);
            return _EssentialPickerRow(
              key: ValueKey<String>('essential-row-${app.id}'),
              appId: app.id,
              label: label,
              checked: checked,
              onTap: () => widget.settings.toggleEssential(app.id),
            );
          },
        );
      },
    );
  }
}

class _EssentialPickerRow extends StatefulWidget {
  const _EssentialPickerRow({
    super.key,
    required this.appId,
    required this.label,
    required this.checked,
    required this.onTap,
  });

  final String appId;
  final String label;
  final bool checked;
  final VoidCallback onTap;

  @override
  State<_EssentialPickerRow> createState() => _EssentialPickerRowState();
}

class _EssentialPickerRowState extends State<_EssentialPickerRow> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final colors = LcdTheme.of(context);
    final background = _pressed ? colors.ink : colors.glass;
    final foreground = _pressed ? colors.glass : colors.ink;
    return Semantics(
      container: true,
      button: true,
      checked: widget.checked,
      label: widget.label,
      onTap: widget.onTap,
      excludeSemantics: true,
      child: Listener(
        onPointerDown: (_) => _setPressed(true),
        onPointerUp: (_) => _setPressed(false),
        onPointerCancel: (_) => _setPressed(false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapCancel: () => _setPressed(false),
          onTap: widget.onTap,
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: background,
              border: Border(bottom: BorderSide(color: colors.ink, width: 1)),
            ),
            child: Row(
              children: [
                CustomPaint(
                  key: EssentialsScreen.checkboxKey(widget.appId),
                  size: const Size.square(18),
                  painter: _PixelCheckboxPainter(
                    checked: widget.checked,
                    color: foreground,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: LcdTheme.style(
                      context,
                      LcdTypography.appList,
                    ).copyWith(color: foreground),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PixelCheckboxPainter extends CustomPainter {
  const _PixelCheckboxPainter({required this.checked, required this.color});

  final bool checked;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..isAntiAlias = false
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRect(
      Rect.fromLTWH(1, 1, size.width - 2, size.height - 2),
      stroke,
    );
    if (checked) {
      final fill = Paint()
        ..color = color
        ..isAntiAlias = false;
      canvas.drawRect(
        Rect.fromLTWH(5, 5, size.width - 10, size.height - 10),
        fill,
      );
    }
  }

  @override
  bool shouldRepaint(_PixelCheckboxPainter oldDelegate) {
    return oldDelegate.checked != checked || oldDelegate.color != color;
  }
}
