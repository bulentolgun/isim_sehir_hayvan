import 'dart:math';

enum CrystalDifficulty {
  easy(9, 12, 850, 1),
  medium(8, 13, 560, 2),
  hard(7, 14, 350, 3);

  const CrystalDifficulty(
      this.columns, this.rows, this.dropMilliseconds, this.multiplier);

  final int columns;
  final int rows;
  final int dropMilliseconds;
  final int multiplier;
}

typedef CrystalCell = ({int x, int y});

enum CrystalShape {
  pair([(x: 0, y: 0), (x: 1, y: 0)]),
  beam([(x: 0, y: 0), (x: 1, y: 0), (x: 2, y: 0)]),
  bend([(x: 0, y: 0), (x: 0, y: 1), (x: 1, y: 1)]),
  hook([(x: 0, y: 0), (x: 0, y: 1), (x: 1, y: 1), (x: 2, y: 1)]),
  peak([(x: 1, y: 0), (x: 0, y: 1), (x: 1, y: 1), (x: 2, y: 1)]);

  const CrystalShape(this.cells);

  final List<CrystalCell> cells;
}

class CrystalFlowGame {
  CrystalFlowGame(this.difficulty, {Random? random})
      : _random = random ?? Random(),
        _board = List.generate(
          difficulty.rows,
          (_) => List<CrystalShape?>.filled(difficulty.columns, null),
        ) {
    _next = _drawShape();
    _spawn();
  }

  final CrystalDifficulty difficulty;
  final Random _random;
  final List<List<CrystalShape?>> _board;
  final List<CrystalShape> _bag = [];

  late CrystalShape _next;
  late CrystalShape _shape;
  late List<CrystalCell> _piece;
  int _x = 0;
  int _y = 0;
  int _fallTime = 0;
  int _groundTime = 0;
  int _score = 0;
  int _lines = 0;
  int _streak = 0;
  int _placements = 0;
  bool _gameOver = false;
  List<int> _clearedRows = const [];

  int get columns => difficulty.columns;
  int get rows => difficulty.rows;
  int get score => _score;
  int get lines => _lines;
  int get streak => _streak;
  int get placements => _placements;
  bool get gameOver => _gameOver;
  CrystalShape get activeShape => _shape;
  CrystalShape get nextShape => _next;
  List<int> get clearedRows => _clearedRows;

  int get dropMilliseconds =>
      max(115, difficulty.dropMilliseconds - 45 * (_lines ~/ 6));

  CrystalShape? cellAt(int x, int y) => _board[y][x];

  Iterable<CrystalCell> get activeCells => _cellsAt(_y);
  Iterable<CrystalCell> get landingCells => _cellsAt(_y + _dropDistance);

  Iterable<CrystalCell> _cellsAt(int y) =>
      _piece.map((cell) => (x: _x + cell.x, y: y + cell.y));

  int get _dropDistance {
    var distance = 0;
    while (_fits(_piece, _x, _y + distance + 1)) {
      distance++;
    }
    return distance;
  }

  bool _fits(List<CrystalCell> piece, int x, int y) => piece.every((cell) {
        final column = x + cell.x;
        final row = y + cell.y;
        return column >= 0 &&
            column < columns &&
            row >= 0 &&
            row < rows &&
            _board[row][column] == null;
      });

  bool move(int direction) {
    if (_gameOver || !_fits(_piece, _x + direction, _y)) return false;
    _x += direction;
    return true;
  }

  bool rotate() {
    if (_gameOver) return false;
    final lastRow = _piece.map((cell) => cell.y).reduce(max);
    final rotated = [
      for (final cell in _piece) (x: lastRow - cell.y, y: cell.x)
    ];
    for (final (dx, dy) in const [
      (0, 0),
      (-1, 0),
      (1, 0),
      (-2, 0),
      (2, 0),
      (0, -1),
      (-1, -1),
      (1, -1)
    ]) {
      if (_fits(rotated, _x + dx, _y + dy)) {
        _piece = rotated;
        _x += dx;
        _y += dy;
        return true;
      }
    }
    return false;
  }

  bool softDrop() {
    if (_gameOver || !_fits(_piece, _x, _y + 1)) return false;
    _y++;
    _score++;
    _fallTime = 0;
    return true;
  }

  bool hardDrop() {
    if (_gameOver) return false;
    final distance = _dropDistance;
    _y += distance;
    _score += distance * 2;
    _lockPiece();
    return true;
  }

  bool tick(int milliseconds) {
    if (_gameOver) return false;
    if (!_fits(_piece, _x, _y + 1)) {
      _groundTime += milliseconds;
      if (_groundTime < 360) return false;
      _lockPiece();
      return true;
    }

    _groundTime = 0;
    _fallTime += milliseconds;
    var moved = false;
    final interval = dropMilliseconds;
    while (_fallTime >= interval && _fits(_piece, _x, _y + 1)) {
      _fallTime -= interval;
      _y++;
      moved = true;
    }
    return moved;
  }

  CrystalShape _drawShape() {
    if (_bag.isEmpty) {
      _bag.addAll(CrystalShape.values);
      _bag.shuffle(_random);
    }
    return _bag.removeLast();
  }

  void _spawn() {
    _shape = _next;
    _next = _drawShape();
    _piece = _shape.cells;
    final pieceWidth = _piece.map((cell) => cell.x).reduce(max) + 1;
    _x = (columns - pieceWidth) ~/ 2;
    _y = 0;
    _fallTime = 0;
    _groundTime = 0;
    _gameOver = !_fits(_piece, _x, _y);
  }

  void _lockPiece() {
    for (final cell in activeCells) {
      _board[cell.y][cell.x] = _shape;
    }

    final cleared = <int>[];
    for (var row = 0; row < rows; row++) {
      if (_board[row].every((cell) => cell != null)) cleared.add(row);
    }
    _clearedRows = List.unmodifiable(cleared);
    _placements++;

    final count = cleared.length;
    if (count == 0) {
      _streak = 0;
    } else {
      for (final row in cleared.reversed) {
        _board.removeAt(row);
      }
      _board.insertAll(
          0,
          List.generate(
              count, (_) => List<CrystalShape?>.filled(columns, null)));
      _lines += count;
      _streak++;
      _score += (60 * count * (count + 1) + 40 * (_streak - 1)) *
          difficulty.multiplier;
    }

    _spawn();
  }
}
