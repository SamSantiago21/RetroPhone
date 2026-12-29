import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme/lcd_theme.dart';
import '../widgets/lcd_selectable_row.dart';
import 'pixel_pattern.dart';
import 'wallpaper_setter.dart';

enum WallpaperRow { newPattern, setLock, confirm, cancel }

/// Generates our own two-colour pixel patterns, previews one, and only
/// sets it as the lock-screen wallpaper after explicit confirmation.
class WallpaperScreen extends StatefulWidget {
  const WallpaperScreen({
    super.key,
    this.random,
    this.setter = const PlatformWallpaperSetter(),
  });

  final Random? random;
  final WallpaperSetter setter;

  static const Key previewKey = Key('wallpaper-preview');
  static const Key seedKey = Key('wallpaper-seed');
  static const Key messageKey = Key('wallpaper-message');
  static Key rowKey(WallpaperRow row) =>
      ValueKey<String>('wallpaper-row-${row.name}');

  @override
  State<WallpaperScreen> createState() => _WallpaperScreenState();
}

class _WallpaperScreenState extends State<WallpaperScreen> {
  late Random _random;
  late PixelPattern _pattern;
  WallpaperRow? _selected;
  bool _confirming = false;
  String? _message;
  bool _setting = false;

  @override
  void initState() {
    super.initState();
    _random = widget.random ?? Random();
    _pattern = generatePixelPattern(_random);
  }

  void _onTap(WallpaperRow row) {
    if (_setting) return;
    if (_selected == row) {
      _activate(row);
      return;
    }
    setState(() => _selected = row);
  }

  void _activate(WallpaperRow row) {
    switch (row) {
      case WallpaperRow.newPattern:
        setState(() {
          _pattern = generatePixelPattern(_random);
          _confirming = false;
          _message = null;
          _selected = null;
        });
      case WallpaperRow.setLock:
        setState(() {
          _confirming = true;
          _message = null;
          _selected = null;
        });
      case WallpaperRow.confirm:
        unawaited(_confirm());
      case WallpaperRow.cancel:
        setState(() {
          _confirming = false;
          _selected = null;
        });
    }
  }

  Future<void> _confirm() async {
    if (_setting) return;
    _setting = true;
    final colors = LcdTheme.of(context);
    var ok = false;
    try {
      ok = await widget.setter.setLockWallpaper(
        _pattern,
        glass: colors.glass,
        ink: colors.ink,
      );
    } catch (_) {
      ok = false;
    }
    _setting = false;
    if (!mounted) return;
    setState(() {
      _confirming = false;
      _selected = null;
      _message = ok ? 'LOCK SCREEN SET' : 'COULD NOT SET';
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = LcdTheme.of(context);
    final rows = _confirming
        ? [WallpaperRow.confirm, WallpaperRow.cancel]
        : [WallpaperRow.newPattern, WallpaperRow.setLock];
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: CustomPaint(
              key: WallpaperScreen.previewKey,
              painter: _PatternPainter(pattern: _pattern, colors: colors),
              child: const SizedBox.expand(),
            ),
          ),
        ),
        Text(
          'SEED ${_pattern.seed}',
          key: WallpaperScreen.seedKey,
          style: LcdTheme.style(context, LcdTypography.aboutLabel),
        ),
        if (_message != null) ...[
          const SizedBox(height: 8),
          Text(
            _message!,
            key: WallpaperScreen.messageKey,
            style: LcdTheme.style(context, LcdTypography.message),
          ),
        ],
        const SizedBox(height: 8),
        for (final row in rows)
          LcdSelectableRow(
            key: WallpaperScreen.rowKey(row),
            leading: '${rows.indexOf(row) + 1}',
            label: switch (row) {
              WallpaperRow.newPattern => 'New pattern',
              WallpaperRow.setLock => 'Set lock screen',
              WallpaperRow.confirm => 'Confirm set',
              WallpaperRow.cancel => 'Cancel',
            },
            selected: _selected == row,
            onTap: () => _onTap(row),
          ),
      ],
    );
  }
}

class _PatternPainter extends CustomPainter {
  const _PatternPainter({required this.pattern, required this.colors});

  final PixelPattern pattern;
  final LcdColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final glass = Paint()
      ..color = colors.glass
      ..isAntiAlias = false;
    canvas.drawRect(Offset.zero & size, glass);
    final ink = Paint()
      ..color = colors.ink
      ..isAntiAlias = false;
    final cellWidth = size.width / pattern.columns;
    final cellHeight = size.height / pattern.rows;
    // 2px inner rule so preview edges stay hard on any background.
    final border = Paint()
      ..color = colors.ink
      ..isAntiAlias = false
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (var row = 0; row < pattern.rows; row++) {
      for (var column = 0; column < pattern.columns; column++) {
        if (pattern.inkAt(column, row)) {
          canvas.drawRect(
            Rect.fromLTWH(
              column * cellWidth,
              row * cellHeight,
              cellWidth,
              cellHeight,
            ),
            ink,
          );
        }
      }
    }
    canvas.drawRect(
      Rect.fromLTWH(1, 1, size.width - 2, size.height - 2),
      border,
    );
  }

  @override
  bool shouldRepaint(_PatternPainter oldDelegate) {
    return oldDelegate.pattern != pattern || oldDelegate.colors != colors;
  }
}
