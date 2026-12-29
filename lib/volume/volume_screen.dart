import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/lcd_theme.dart';
import '../widgets/lcd_selectable_row.dart';
import 'volume_source.dart';

enum VolumeRow { up, down, toggleMute, openSettings }

/// RetroPhone volume panel settings and controls. Explains what the
/// AccessibilityService accesses (volume keys only, no screen content,
/// no overlay permission) before offering to open system settings.
class VolumeScreen extends StatefulWidget {
  const VolumeScreen({super.key, this.source = const PlatformVolumeSource()});

  final VolumeSource source;

  static const Key statusKey = Key('volume-status');
  static const Key explainerKey = Key('volume-explainer');
  static const Key valueKey = Key('volume-value');
  static const Key dndKey = Key('volume-dnd');
  static Key rowKey(VolumeRow row) =>
      ValueKey<String>('volume-row-${row.name}');

  @override
  State<VolumeScreen> createState() => _VolumeScreenState();
}

class _VolumeScreenState extends State<VolumeScreen>
    with WidgetsBindingObserver {
  StreamSubscription<void>? _changesSub;
  VolumeState _state = VolumeState.empty;
  VolumeRow? _selected;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _changesSub = widget.source.changes.listen(
      (_) => unawaited(_refresh()),
      onError: (Object error, StackTrace stackTrace) {},
    );
    unawaited(_refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _changesSub?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refresh());
    }
  }

  Future<void> _refresh() async {
    try {
      final state = await widget.source.getVolume();
      if (!mounted) return;
      setState(() {
        _state = state;
        _loaded = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loaded = true);
    }
  }

  void _onTap(VolumeRow row) {
    if (_selected == row) {
      unawaited(_activate(row));
      return;
    }
    setState(() => _selected = row);
  }

  Future<void> _activate(VolumeRow row) async {
    switch (row) {
      case VolumeRow.up:
        await _adjust('up');
      case VolumeRow.down:
        await _adjust('down');
      case VolumeRow.toggleMute:
        await _adjust('toggleMute');
      case VolumeRow.openSettings:
        try {
          await widget.source.openSettings();
        } catch (_) {}
    }
  }

  Future<void> _adjust(String direction) async {
    try {
      final next = await widget.source.adjustVolume(direction);
      if (!mounted) return;
      setState(() {
        _state = next;
        _selected = null;
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final colors = LcdTheme.of(context);
    if (!_loaded) {
      return Center(
        child: Text(
          'LOADING',
          style: LcdTheme.style(context, LcdTypography.message),
        ),
      );
    }

    if (!_state.enabled) {
      return ListView(
        padding: EdgeInsets.zero,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'VOLUME OVERLAY: OFF',
                  key: VolumeScreen.statusKey,
                  style: LcdTheme.style(context, LcdTypography.aboutHeading),
                ),
                const SizedBox(height: 16),
                Text(
                  'THIS USES ANDROID ACCESSIBILITY FOR VOLUME KEYS ONLY.\n\n'
                  '- READS NO SCREEN CONTENT.\n'
                  '- NEEDS NO OVERLAY PERMISSION.\n'
                  '- PASSES KEYS THROUGH DURING CALLS, RINGING, OR ERRORS.\n'
                  '- NORMAL VOLUME APPLIES WHEN OFF.',
                  key: VolumeScreen.explainerKey,
                  style: LcdTheme.style(context, LcdTypography.message),
                ),
              ],
            ),
          ),
          Container(height: 1, width: double.infinity, color: colors.ink),
          LcdSelectableRow(
            key: VolumeScreen.rowKey(VolumeRow.openSettings),
            leading: '1',
            label: 'Enable volume access',
            selected: _selected == VolumeRow.openSettings,
            onTap: () => _onTap(VolumeRow.openSettings),
          ),
        ],
      );
    }

    final valueLabel = _state.muted
        ? 'MUTE'
        : '${_state.current}/${_state.max}';
    final rows = [
      VolumeRow.up,
      VolumeRow.down,
      VolumeRow.toggleMute,
      VolumeRow.openSettings,
    ];
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'VOLUME OVERLAY: ON',
                    key: VolumeScreen.statusKey,
                    style: LcdTheme.style(context, LcdTypography.aboutLabel),
                  ),
                  Text(
                    valueLabel,
                    key: VolumeScreen.valueKey,
                    style: LcdTheme.style(context, LcdTypography.aboutValue),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 24,
                width: double.infinity,
                child: CustomPaint(
                  painter: _VolumeBarPainter(
                    current: _state.current,
                    max: _state.max,
                    ink: colors.ink,
                  ),
                ),
              ),
              if (_state.dndRestricted) ...[
                const SizedBox(height: 16),
                Text(
                  'DO NOT DISTURB ACTIVE',
                  key: VolumeScreen.dndKey,
                  style: LcdTheme.style(context, LcdTypography.message),
                ),
              ],
            ],
          ),
        ),
        Container(height: 1, width: double.infinity, color: colors.ink),
        for (var i = 0; i < rows.length; i++)
          LcdSelectableRow(
            key: VolumeScreen.rowKey(rows[i]),
            leading: '${i + 1}',
            label: switch (rows[i]) {
              VolumeRow.up => 'Volume up',
              VolumeRow.down => 'Volume down',
              VolumeRow.toggleMute => _state.muted ? 'Unmute' : 'Mute',
              VolumeRow.openSettings => 'Accessibility settings',
            },
            selected: _selected == rows[i],
            onTap: () => _onTap(rows[i]),
          ),
      ],
    );
  }
}

class _VolumeBarPainter extends CustomPainter {
  const _VolumeBarPainter({
    required this.current,
    required this.max,
    required this.ink,
  });

  final int current;
  final int max;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final segCount = max.clamp(1, 20);
    final filled = ((current / max) * segCount).round().clamp(0, segCount);
    const gap = 4.0;
    final segWidth = (size.width - gap * (segCount - 1)) / segCount;
    final fillPaint = Paint()
      ..color = ink
      ..isAntiAlias = false;
    final outlinePaint = Paint()
      ..color = ink
      ..isAntiAlias = false
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    for (var i = 0; i < segCount; i++) {
      final left = i * (segWidth + gap);
      if (i < filled) {
        canvas.drawRect(
          Rect.fromLTWH(left, 0, segWidth, size.height),
          fillPaint,
        );
      } else {
        canvas.drawRect(
          Rect.fromLTWH(left + 1, 1, segWidth - 2, size.height - 2),
          outlinePaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_VolumeBarPainter oldDelegate) {
    return oldDelegate.current != current ||
        oldDelegate.max != max ||
        oldDelegate.ink != ink;
  }
}
