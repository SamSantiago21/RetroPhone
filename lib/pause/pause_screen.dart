import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/lcd_theme.dart';
import 't9_keypad.dart';

/// Shows the random 4-digit code and collects it on our T9 keypad.
/// An optional growing wait must elapse before keys become active.
/// Calls [onPassed] as soon as the correct code is entered.
class PauseScreen extends StatefulWidget {
  const PauseScreen({
    super.key,
    required this.code,
    required this.wait,
    required this.onPassed,
    required this.onCancel,
  });

  final String code;
  final Duration wait;
  final VoidCallback onPassed;
  final VoidCallback onCancel;

  static const Key codeKey = Key('pause-code');
  static const Key enteredKey = Key('pause-entered');
  static const Key waitKey = Key('pause-wait');
  static const Key messageKey = Key('pause-message');

  @override
  State<PauseScreen> createState() => _PauseScreenState();
}

class _PauseScreenState extends State<PauseScreen> {
  String _entered = '';
  String? _message;
  late Duration _remaining;
  Timer? _timer;

  bool get _waiting => _remaining > Duration.zero;

  @override
  void initState() {
    super.initState();
    _remaining = widget.wait;
    if (_waiting) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() {
          _remaining -= const Duration(seconds: 1);
          if (!_waiting) _timer?.cancel();
        });
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _onKey(String key) {
    if (_waiting) return;
    setState(() {
      _message = null;
      if (key == 'C') {
        _entered = '';
      } else if (key == 'D') {
        if (_entered.isNotEmpty) {
          _entered = _entered.substring(0, _entered.length - 1);
        }
      } else if (_entered.length < 4) {
        _entered += key;
      }
    });
    if (_entered == widget.code) {
      widget.onPassed();
    } else if (_entered.length == 4) {
      setState(() {
        _entered = '';
        _message = 'WRONG CODE';
      });
    }
  }

  String get _boxes {
    final buffer = StringBuffer();
    for (var i = 0; i < 4; i++) {
      buffer.write(i < _entered.length ? _entered[i] : '-');
    }
    return buffer.toString();
  }

  String get _waitLabel {
    final total = _remaining.inSeconds;
    final minutes = total ~/ 60;
    final seconds = (total % 60).toString().padLeft(2, '0');
    return 'WAIT $minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 16),
        Text(
          'TYPE THIS CODE',
          style: LcdTheme.style(context, LcdTypography.aboutHeading),
        ),
        const SizedBox(height: 8),
        Text(
          widget.code,
          key: PauseScreen.codeKey,
          style: LcdTypography.clockTime.copyWith(
            fontSize: 32,
            color: LcdTheme.of(context).ink,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          _boxes,
          key: PauseScreen.enteredKey,
          style: LcdTheme.style(context, LcdTypography.clockDate),
        ),
        const SizedBox(height: 8),
        if (_waiting)
          Text(
            _waitLabel,
            key: PauseScreen.waitKey,
            style: LcdTheme.style(context, LcdTypography.message),
          )
        else if (_message != null)
          Text(
            _message!,
            key: PauseScreen.messageKey,
            style: LcdTheme.style(context, LcdTypography.message),
          ),
        const SizedBox(height: 16),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: T9Keypad(onKey: _onKey, enabled: !_waiting),
          ),
        ),
      ],
    );
  }
}
