import 'dart:math' as math;

import 'package:flutter/material.dart';

class HangmanKeyboard extends StatelessWidget {
  const HangmanKeyboard({
    super.key,
    required this.letters,
    required this.borderColor,
    required this.buildKey,
    this.title,
  });

  final List<String> letters;
  final Color borderColor;
  final Widget Function(String letter, double fontSize) buildKey;
  final Widget? title;

  @override
  Widget build(BuildContext context) {
    final keyHeight =
        (MediaQuery.sizeOf(context).height * 0.064).clamp(24.0, 44.0);
    final columns = (letters.length / 3).ceil();
    const gap = 4.0;

    return Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
          ),
          child: LayoutBuilder(builder: (context, constraints) {
            final keyWidth =
                ((constraints.maxWidth - (columns - 1) * gap) / columns)
                    .clamp(0.0, 50.0);
            final heading = title;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (heading != null) ...[heading, const SizedBox(height: gap)],
                for (var rowStart = 0;
                    rowStart < letters.length;
                    rowStart += columns)
                  Padding(
                    padding: EdgeInsets.only(top: rowStart == 0 ? 0 : gap),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: gap,
                      children: [
                        for (var i = rowStart;
                            i < math.min(rowStart + columns, letters.length);
                            i++)
                          SizedBox(
                            width: keyWidth,
                            height: keyHeight,
                            child:
                                buildKey(letters[i], keyWidth < 34 ? 15 : 17),
                          ),
                      ],
                    ),
                  ),
              ],
            );
          }),
        ),
      ),
    );
  }
}
