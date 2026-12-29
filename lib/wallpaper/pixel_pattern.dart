import 'dart:math';

/// One generated two-colour pixel pattern: a grid of cells, each either
/// glass or ink. Patterns are our own art, generated from a seed.
final class PixelPattern {
  const PixelPattern({
    required this.columns,
    required this.rows,
    required this.cells,
    required this.seed,
  });

  final int columns;
  final int rows;

  /// Row-major cells, `true` = ink.
  final List<bool> cells;
  final int seed;

  bool inkAt(int column, int row) => cells[row * columns + column];

  /// Rows as `1`/`0` strings for the platform channel.
  List<String> toRows() => [
    for (var row = 0; row < rows; row++)
      [
        for (var column = 0; column < columns; column++)
          inkAt(column, row) ? '1' : '0',
      ].join(),
  ];

  int get inkCount => cells.where((cell) => cell).length;

  @override
  bool operator ==(Object other) {
    if (other is! PixelPattern ||
        other.columns != columns ||
        other.rows != rows ||
        other.seed != seed ||
        other.cells.length != cells.length) {
      return false;
    }
    for (var i = 0; i < cells.length; i++) {
      if (other.cells[i] != cells[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(columns, rows, seed, Object.hashAll(cells));
}

/// Generates a left-right mirrored block pattern from [random].
/// Density is kept away from empty/full so it always reads as a pattern.
PixelPattern generatePixelPattern(Random random, {int? seed}) {
  const columns = 18;
  const rows = 32;
  final patternSeed = seed ?? random.nextInt(1 << 31);
  // A dedicated stream keeps generation reproducible for a given seed
  // regardless of how the caller obtained the seed.
  final stream = Random(patternSeed);
  final cells = List<bool>.filled(columns * rows, false);

  final half = columns ~/ 2;
  for (var row = 0; row < rows; row++) {
    for (var column = 0; column < half; column++) {
      final ink = stream.nextDouble() < 0.42;
      cells[row * columns + column] = ink;
      cells[row * columns + (columns - 1 - column)] = ink;
    }
  }

  var ink = cells.where((cell) => cell).length;
  final total = columns * rows;
  if (ink < total * 0.08 || ink > total * 0.92) {
    // Fall back to a checker-ish frame so the pattern is never blank.
    for (var column = 0; column < columns; column++) {
      cells[column] = column.isEven;
      cells[(rows - 1) * columns + column] = column.isOdd;
    }
    ink = cells.where((cell) => cell).length;
  }
  return PixelPattern(
    columns: columns,
    rows: rows,
    cells: List.unmodifiable(cells),
    seed: patternSeed,
  );
}
