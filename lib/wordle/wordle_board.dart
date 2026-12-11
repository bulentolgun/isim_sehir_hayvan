import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'wordle_engine.dart';

class WordleBoard extends StatelessWidget {
  const WordleBoard({
    super.key,
    required this.guesses,
    required this.evaluations,
    required this.draft,
    this.wordLength = WordleEngine.kelimeUzunlugu,
    this.animateTiles = false,
    this.feedback,
    this.footer,
  });

  final List<String> guesses;
  final List<List<HarfDurumu>> evaluations;
  final String draft;
  final int wordLength;
  final bool animateTiles;
  final Widget? feedback;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    const padding = EdgeInsets.symmetric(horizontal: 10, vertical: 8);
    return LayoutBuilder(builder: (context, viewport) {
      final grid = FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var row = 0; row < WordleEngine.maksimumHak; row++)
              Padding(
                padding: EdgeInsets.only(top: row == 0 ? 0 : 5),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var column = 0;
                        column < wordLength;
                        column++)
                      _tile(row, column),
                  ],
                ),
              ),
          ],
        ),
      );

      final result = footer;
      if (result != null) {
        return SingleChildScrollView(
          padding: padding,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight:
                          math.max(0.0, viewport.maxHeight - padding.vertical),
                    ),
                    child: grid,
                  ),
                  if (feedback != null) ...[
                    const SizedBox(height: 8),
                    feedback!
                  ],
                  const SizedBox(height: 12),
                  result,
                ],
              ),
            ),
          ),
        );
      }

      return Padding(
        padding: padding,
        child: Column(
          children: [
            Expanded(child: grid),
            if (feedback != null)
              ConstrainedBox(
                constraints:
                    BoxConstraints(maxHeight: viewport.maxHeight * 0.20),
                child: SingleChildScrollView(
                  primary: false,
                  padding: const EdgeInsets.only(top: 4),
                  child: feedback,
                ),
              ),
          ],
        ),
      );
    });
  }

  Widget _tile(int row, int column) {
    final guess = row < guesses.length
        ? guesses[row]
        : (row == guesses.length ? draft : '');
    final letter = column < guess.length ? guess[column] : '';
    final evaluation = row < evaluations.length && column < evaluations[row].length
        ? evaluations[row][column]
        : HarfDurumu.bos;
    final fill = switch (evaluation) {
      HarfDurumu.dogruYer => const Color(0xFF2E7D32),
      HarfDurumu.yanlisYer => const Color(0xFFD97706),
      HarfDurumu.yok => const Color(0xFF6B7280),
      HarfDurumu.bos => Colors.white,
    };
    final isEvaluated = evaluation != HarfDurumu.bos;
    final border = isEvaluated
        ? fill
        : (letter.isEmpty ? const Color(0xFFD1D5DB) : const Color(0xFF2E7D32));
    return AnimatedContainer(
      duration:
          animateTiles ? const Duration(milliseconds: 220) : Duration.zero,
      margin: const EdgeInsets.symmetric(horizontal: 3),
      width: 52,
      height: 54,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border, width: 2),
      ),
      child: Text(
        letter,
        style: TextStyle(
          fontSize: 23,
          fontWeight: FontWeight.w900,
          color: isEvaluated ? Colors.white : const Color(0xFF1F2937),
        ),
      ),
    );
  }
}
