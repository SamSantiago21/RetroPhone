import 'package:material_ui/material_ui.dart';

/// Deterministic, hard-edged 5x5 mirrored two-colour pixel glyph for an
/// essential tile. Generated solely from [seed] with no app-icon permission
/// or external assets.
class EssentialIcon extends StatelessWidget {
  const EssentialIcon({
    super.key,
    required this.seed,
    required this.color,
    this.size = 24,
  });

  final String seed;
  final Color color;
  final double size;

  static const int gridSize = 5;

  /// Returns a 25-entry row-major bitmap (true = filled pixel).
  static List<bool> bitmapFor(String seed) {
    var hash = 0x811c9dc5;
    for (final unit in seed.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    final cells = List<bool>.filled(gridSize * gridSize, false);
    var filled = 0;
    for (var row = 0; row < gridSize; row++) {
      for (var col = 0; col <= gridSize ~/ 2; col++) {
        hash = (hash * 1664525 + 1013904223) & 0xFFFFFFFF;
        final on = ((hash >> 24) & 1) == 1;
        cells[row * gridSize + col] = on;
        final mirror = gridSize - 1 - col;
        cells[row * gridSize + mirror] = on;
      }
    }
    for (final cell in cells) {
      if (cell) filled++;
    }
    if (filled < 5) {
      // Ensure the icon is never blank or nearly empty.
      const fallback = [0, 4, 6, 8, 12, 16, 18, 20, 24];
      for (final index in fallback) {
        cells[index] = true;
      }
    }
    return List.unmodifiable(cells);
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _EssentialIconPainter(bitmap: bitmapFor(seed), color: color),
    );
  }
}

class _EssentialIconPainter extends CustomPainter {
  const _EssentialIconPainter({required this.bitmap, required this.color});

  final List<bool> bitmap;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..isAntiAlias = false;
    final cellW = size.width / EssentialIcon.gridSize;
    final cellH = size.height / EssentialIcon.gridSize;
    for (var row = 0; row < EssentialIcon.gridSize; row++) {
      for (var col = 0; col < EssentialIcon.gridSize; col++) {
        if (bitmap[row * EssentialIcon.gridSize + col]) {
          canvas.drawRect(
            Rect.fromLTWH(col * cellW, row * cellH, cellW, cellH),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_EssentialIconPainter oldDelegate) {
    if (oldDelegate.color != color) return true;
    for (var i = 0; i < bitmap.length; i++) {
      if (oldDelegate.bitmap[i] != bitmap[i]) return true;
    }
    return false;
  }
}
