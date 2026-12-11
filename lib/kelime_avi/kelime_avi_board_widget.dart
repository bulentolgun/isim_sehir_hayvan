import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'kelime_avi_engine.dart';
import 'kelime_avi_strings.dart';

enum KelimeAviSwipeState { idle, building, validNew, alreadyFound }

class KelimeAviWordSubmission {
  const KelimeAviWordSubmission({
    required this.wordKey,
    required this.displayWord,
    required this.points,
    required this.path,
  });

  final String wordKey;
  final String displayWord;
  final int points;
  final List<int> path;
}

class KelimeAviBoardWidget extends StatefulWidget {
  const KelimeAviBoardWidget({
    super.key,
    required this.board,
    required this.foundWordKeys,
    required this.quarterTurns,
    required this.enabled,
    required this.onWordSubmitted,
    this.onPathChanged,
  });

  final KelimeAviBoard board;
  final Set<String> foundWordKeys;
  final int quarterTurns;
  final bool enabled;
  final ValueChanged<KelimeAviWordSubmission> onWordSubmitted;
  final void Function(String displayWord, int points, KelimeAviSwipeState state)?
      onPathChanged;

  @override
  State<KelimeAviBoardWidget> createState() => _KelimeAviBoardWidgetState();
}

class _KelimeAviBoardWidgetState extends State<KelimeAviBoardWidget> {
  static const double _gridPadding = 12.0;
  static const double _tileGap = 10.0;

  /// Base tile indices (0..15) in the active swipe path.
  final List<int> _path = [];

  @override
  void didUpdateWidget(covariant KelimeAviBoardWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled ||
        oldWidget.board != widget.board ||
        oldWidget.quarterTurns != widget.quarterTurns) {
      if (_path.isNotEmpty) {
        _path.clear();
        widget.onPathChanged?.call('', 0, KelimeAviSwipeState.idle);
      }
    }
  }

  KelimeAviSwipeState _currentState() {
    if (_path.isEmpty) return KelimeAviSwipeState.idle;
    if (_path.length < KelimeAviEngine.minWordLength) {
      return KelimeAviSwipeState.building;
    }
    final key = widget.board.wordKeyForPath(_path);
    if (key == null) return KelimeAviSwipeState.building;
    if (widget.foundWordKeys.contains(key)) {
      return KelimeAviSwipeState.alreadyFound;
    }
    if (widget.board.validWords.contains(key)) {
      return KelimeAviSwipeState.validNew;
    }
    return KelimeAviSwipeState.building;
  }

  void _notifyPath() {
    if (_path.isEmpty) {
      widget.onPathChanged?.call('', 0, KelimeAviSwipeState.idle);
      return;
    }
    final state = _currentState();
    final word = widget.board.displayWordForPath(_path);
    final points = widget.board.scorePath(_path);
    widget.onPathChanged?.call(word, points, state);
  }

  int? _hitTestBaseIndex(
    Offset localPosition,
    double boardSide, {
    required bool strictCenter,
  }) {
    final inner = boardSide - _gridPadding * 2;
    if (inner <= 0) return null;
    final cellSpan = (inner + _tileGap) / KelimeAviBoard.gridSize;
    final tileSide = cellSpan - _tileGap;

    final dx = localPosition.dx - _gridPadding;
    final dy = localPosition.dy - _gridPadding;
    if (dx < 0 || dy < 0 || dx > inner || dy > inner) return null;

    final col = (dx / cellSpan).floor();
    final row = (dy / cellSpan).floor();
    if (row < 0 ||
        row >= KelimeAviBoard.gridSize ||
        col < 0 ||
        col >= KelimeAviBoard.gridSize) {
      return null;
    }

    final tileLeft = col * cellSpan;
    final tileTop = row * cellSpan;
    final relX = dx - tileLeft;
    final relY = dy - tileTop;
    if (relX < 0 || relX > tileSide || relY < 0 || relY > tileSide) {
      return null;
    }

    if (strictCenter) {
      // Circular 74% hit-box inside the tile prevents snagging orthogonal
      // neighbors while swiping diagonally across corners.
      final centerX = tileSide / 2;
      final centerY = tileSide / 2;
      final radius = tileSide * 0.37;
      final distSq = (relX - centerX) * (relX - centerX) +
          (relY - centerY) * (relY - centerY);
      if (distSq > radius * radius) return null;
    }

    final visualIndex = row * KelimeAviBoard.gridSize + col;
    return KelimeAviBoard.visualToBase(visualIndex, widget.quarterTurns);
  }

  void _handlePanStart(DragStartDetails details, double boardSide) {
    if (!widget.enabled) return;
    final hit = _hitTestBaseIndex(
      details.localPosition,
      boardSide,
      strictCenter: false,
    );
    if (hit == null) return;
    HapticFeedback.selectionClick();
    setState(() {
      _path
        ..clear()
        ..add(hit);
    });
    _notifyPath();
  }

  void _handlePanUpdate(DragUpdateDetails details, double boardSide) {
    if (!widget.enabled) return;
    final hit = _hitTestBaseIndex(
      details.localPosition,
      boardSide,
      strictCenter: _path.isNotEmpty,
    );
    if (hit == null) return;

    if (_path.isEmpty) {
      HapticFeedback.selectionClick();
      setState(() => _path.add(hit));
      _notifyPath();
      return;
    }

    if (_path.last == hit) return;

    // Backtrack undo when dragging back to the previous tile.
    if (_path.length >= 2 && _path[_path.length - 2] == hit) {
      HapticFeedback.selectionClick();
      setState(() => _path.removeLast());
      _notifyPath();
      return;
    }

    if (_path.contains(hit)) return;
    if (!KelimeAviBoard.areAdjacent(_path.last, hit)) return;

    HapticFeedback.selectionClick();
    setState(() => _path.add(hit));
    _notifyPath();
  }

  void _handlePanEnd() {
    if (_path.isEmpty) return;
    final committed = List<int>.from(_path);
    final key = widget.board.wordKeyForPath(committed);
    final display = widget.board.displayWordForPath(committed);
    final points = widget.board.scorePath(committed);

    setState(() => _path.clear());
    widget.onPathChanged?.call('', 0, KelimeAviSwipeState.idle);

    if (key != null && key.isNotEmpty) {
      widget.onWordSubmitted(KelimeAviWordSubmission(
        wordKey: key,
        displayWord: display,
        points: points,
        path: committed,
      ));
    }
  }

  Offset _centerOfBase(int baseIndex, double boardSide) {
    final inner = boardSide - _gridPadding * 2;
    final cellSpan = (inner + _tileGap) / KelimeAviBoard.gridSize;
    final tileSide = cellSpan - _tileGap;
    // Find which visual position currently shows baseIndex.
    var visualIndex = 0;
    for (var v = 0; v < KelimeAviBoard.tileCount; v++) {
      if (KelimeAviBoard.visualToBase(v, widget.quarterTurns) == baseIndex) {
        visualIndex = v;
        break;
      }
    }
    final row = visualIndex ~/ KelimeAviBoard.gridSize;
    final col = visualIndex % KelimeAviBoard.gridSize;
    return Offset(
      _gridPadding + col * cellSpan + tileSide / 2,
      _gridPadding + row * cellSpan + tileSide / 2,
    );
  }

  @override
  Widget build(BuildContext context) {
    final swipeState = _currentState();
    final Color activeColor = switch (swipeState) {
      KelimeAviSwipeState.validNew => const Color(0xFF22C55E),
      KelimeAviSwipeState.alreadyFound => const Color(0xFFF59E0B),
      _ => const Color(0xFF0EA5E9),
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        final double maxSide = constraints.biggest.shortestSide;
        final double side = maxSide > 420.0 ? 420.0 : maxSide;
        final inner = side - _gridPadding * 2;
        final tileSide = inner > 0
            ? (inner - _tileGap * (KelimeAviBoard.gridSize - 1)) /
                KelimeAviBoard.gridSize
            : 0.0;

        final linePoints = [
          for (final idx in _path) _centerOfBase(idx, side),
        ];

        return Center(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanStart: (d) => _handlePanStart(d, side),
            onPanUpdate: (d) => _handlePanUpdate(d, side),
            onPanEnd: (_) => _handlePanEnd(),
            onPanCancel: _handlePanEnd,
            child: Container(
              width: side,
              height: side,
              decoration: BoxDecoration(
                color: const Color(0xFFE3E6EC),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(_gridPadding),
                    child: GridView.builder(
                      primary: false,
                      padding: EdgeInsets.zero,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: KelimeAviBoard.tileCount,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: KelimeAviBoard.gridSize,
                        mainAxisSpacing: _tileGap,
                        crossAxisSpacing: _tileGap,
                      ),
                      itemBuilder: (context, visualIndex) {
                        final baseIndex = KelimeAviBoard.visualToBase(
                          visualIndex,
                          widget.quarterTurns,
                        );
                        final tile = widget.board.tiles[baseIndex];
                        final selected = _path.contains(baseIndex);
                        final isHead =
                            _path.isNotEmpty && _path.last == baseIndex;

                        return _TileCard(
                          tile: tile,
                          tileSide: tileSide,
                          selected: selected,
                          isHead: isHead,
                          activeColor: activeColor,
                        );
                      },
                    ),
                  ),
                  if (linePoints.length >= 2)
                    IgnorePointer(
                      child: CustomPaint(
                        size: Size.square(side),
                        painter: _SwipePathPainter(
                          points: linePoints,
                          color: activeColor.withValues(alpha: 0.45),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TileCard extends StatelessWidget {
  const _TileCard({
    required this.tile,
    required this.tileSide,
    required this.selected,
    required this.isHead,
    required this.activeColor,
  });

  final KelimeAviTile tile;
  final double tileSide;
  final bool selected;
  final bool isHead;
  final Color activeColor;

  @override
  Widget build(BuildContext context) {
    final letterSize = (tileSide * 0.48).clamp(24.0, 44.0);
    final pointsSize = (tileSide * 0.19).clamp(11.0, 16.0);

    return AnimatedScale(
      duration: const Duration(milliseconds: 90),
      scale: isHead ? 1.04 : (selected ? 0.97 : 1.0),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        decoration: BoxDecoration(
          color: selected ? activeColor : Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: selected
                  ? activeColor.withValues(alpha: 0.35)
                  : Colors.black.withValues(alpha: 0.08),
              blurRadius: selected ? 8 : 3,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Center(
              child: Text(
                tile.letter,
                style: TextStyle(
                  fontSize: letterSize,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : const Color(0xFF565B63),
                  height: 1.0,
                ),
              ),
            ),
            Positioned(
              right: 7,
              bottom: 4,
              child: Text(
                '${tile.points}',
                style: TextStyle(
                  fontSize: pointsSize,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? Colors.white.withValues(alpha: 0.92)
                      : const Color(0xFF6B7280),
                ),
              ),
            ),
            if (tile.multiplier > 1)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: tile.multiplier >= 3
                        ? const Color(0xFFD81B60)
                        : const Color(0xFFF59E0B),
                    borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(14),
                      bottomLeft: Radius.circular(10),
                    ),
                  ),
                  child: Text(
                    'x${tile.multiplier}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      height: 1.1,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SwipePathPainter extends CustomPainter {
  const _SwipePathPainter({required this.points, required this.color});

  final List<Offset> points;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SwipePathPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.points != points;
}

/// Top gradient HUD bar matching the screenshot: timer, score, rotate, close.
class KelimeAviTopBar extends StatelessWidget {
  const KelimeAviTopBar({
    super.key,
    required this.remainingSeconds,
    required this.score,
    required this.onRotate,
    required this.onClose,
    required this.rotateTooltip,
  });

  final int remainingSeconds;
  final int score;
  final VoidCallback onRotate;
  final VoidCallback onClose;
  final String rotateTooltip;

  @override
  Widget build(BuildContext context) {
    final urgent = remainingSeconds <= 10;
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Color(0xFF2CB5E8),
            Color(0xFF28C39E),
            Color(0xFF4CD154),
          ],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: urgent
                      ? const Color(0xFFDC2626).withValues(alpha: 0.9)
                      : Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.schedule_rounded,
                        color: Colors.white, size: 22),
                    const SizedBox(width: 6),
                    Text(
                      '$remainingSeconds',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Text(
                  '$score',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              IconButton(
                tooltip: rotateTooltip,
                onPressed: onRotate,
                icon: const Icon(Icons.refresh_rounded,
                    color: Colors.white, size: 28),
              ),
              IconButton(
                onPressed: onClose,
                icon: const Icon(Icons.close_rounded,
                    color: Colors.white, size: 28),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact row showing remaining word counts grouped by word length:
/// e.g. `3 37  4 42  5 35  6 13  7 10 ...`
class KelimeAviLengthCountsBar extends StatelessWidget {
  const KelimeAviLengthCountsBar({
    super.key,
    required this.board,
    required this.foundWordKeys,
  });

  final KelimeAviBoard board;
  final Set<String> foundWordKeys;

  @override
  Widget build(BuildContext context) {
    final foundByLen = KelimeAviEngine.countByLength(foundWordKeys);
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final entry in board.countsByLength.entries)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Builder(
                  builder: (context) {
                    final remaining =
                        (entry.value - (foundByLen[entry.key] ?? 0))
                            .clamp(0, entry.value);
                    final done = remaining == 0;
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${entry.key}',
                          style: TextStyle(
                            fontSize: 13,
                            color: done
                                ? const Color(0xFF16A34A)
                                : Colors.black54,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '$remaining',
                          style: TextStyle(
                            fontSize: 13,
                            color: done
                                ? const Color(0xFF16A34A)
                                : Colors.black87,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Post-round Found & Missed words explorer shared by Solo and Arena summaries.
class KelimeAviWordBreakdown extends StatefulWidget {
  const KelimeAviWordBreakdown({
    super.key,
    required this.board,
    required this.foundWordsOrdered,
    required this.foundPointsByWord,
    required this.strings,
  });

  final KelimeAviBoard board;
  final List<String> foundWordsOrdered;
  final Map<String, int> foundPointsByWord;
  final KelimeAviStrings strings;

  @override
  State<KelimeAviWordBreakdown> createState() => _KelimeAviWordBreakdownState();
}

class _KelimeAviWordBreakdownState extends State<KelimeAviWordBreakdown> {
  bool _showMissed = false;

  @override
  Widget build(BuildContext context) {
    final foundSet = widget.foundWordsOrdered.toSet();
    final missed = widget.board.validWords
        .where((w) => !foundSet.contains(w))
        .toList()
      ..sort((a, b) {
        final lenCmp = b.length.compareTo(a.length);
        return lenCmp != 0 ? lenCmp : a.compareTo(b);
      });

    final sortedFound = List<String>.from(widget.foundWordsOrdered)
      ..sort((a, b) {
        final lenCmp = b.length.compareTo(a.length);
        return lenCmp != 0 ? lenCmp : a.compareTo(b);
      });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: ChoiceChip(
                label: Center(
                  child: Text(
                    '${widget.strings.foundWordsTab} (${sortedFound.length})',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                selected: !_showMissed,
                selectedColor: const Color(0xFFD1FAE5),
                onSelected: (_) => setState(() => _showMissed = false),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ChoiceChip(
                label: Center(
                  child: Text(
                    '${widget.strings.missedWordsTab} (${missed.length})',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                selected: _showMissed,
                selectedColor: const Color(0xFFE0F2FE),
                onSelected: (_) => setState(() => _showMissed = true),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (!_showMissed && sortedFound.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              widget.strings.noWordsFoundYet,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.black54),
            ),
          )
        else if (_showMissed && missed.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              widget.strings.allWordsFound,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF15803D),
                fontWeight: FontWeight.w800,
              ),
            ),
          )
        else
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final key in (_showMissed ? missed : sortedFound))
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: _showMissed
                        ? Colors.white
                        : const Color(0xFF22C55E),
                    borderRadius: BorderRadius.circular(8),
                    border: _showMissed
                        ? Border.all(color: const Color(0xFFCBD5E1))
                        : null,
                  ),
                  child: Text(
                    _showMissed
                        ? widget.board.displayWord(key)
                        : '${widget.board.displayWord(key)} +${widget.foundPointsByWord[key] ?? 0}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color:
                          _showMissed ? const Color(0xFF334155) : Colors.white,
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
