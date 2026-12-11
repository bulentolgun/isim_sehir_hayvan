import 'package:flutter/material.dart';
import '../database/database_manifest.dart';
import 'game_ui_text.dart';

typedef LetterKeyColors = ({Color background, Color foreground});

class GameLetterKeyboard extends StatelessWidget {
  const GameLetterKeyboard({
    super.key,
    required this.rows,
    required this.onKey,
    required this.keyColors,
    required this.accent,
    required this.dividerColor,
    this.submitLabel,
    this.language,
    this.compact = false,
  });

  final List<List<String>> rows;
  final ValueChanged<String> onKey;
  final LetterKeyColors Function(String) keyColors;
  final Color accent;
  final Color dividerColor;
  final String? submitLabel;
  final DatabaseLanguage? language;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final copy =
        language == null ? GameUiText.of(context) : GameUiText(language!);
    final screenHeight = MediaQuery.sizeOf(context).height;
    final keyHeight = compact
        ? (screenHeight * 0.057).clamp(22.0, 40.0)
        : (screenHeight * 0.085).clamp(27.0, 64.0);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: dividerColor)),
      ),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Padding(
            padding: compact
                ? const EdgeInsets.fromLTRB(4, 4, 4, 5)
                : const EdgeInsets.fromLTRB(4, 6, 4, 8),
            child: LayoutBuilder(builder: (context, constraints) {
              final submitWidth =
                  constraints.maxWidth * (compact ? 0.32 : 48 / 112);
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: submitWidth,
                    child: FilledButton(
                      onPressed: () => onKey('ENTER'),
                      style: FilledButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: Colors.white,
                        minimumSize: Size(0, keyHeight),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        textStyle: TextStyle(
                          fontSize: compact ? 13 : 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      child: Text(submitLabel ?? copy.submit,
                          textAlign: TextAlign.center),
                    ),
                  ),
                  for (final row in rows)
                    Padding(
                      padding: EdgeInsets.only(top: compact ? 3 : 4),
                      child: Row(
                        children: [
                          for (final key in row)
                            if (key != 'ENTER')
                              _buildKey(key, keyHeight, copy.delete),
                        ],
                      ),
                    ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildKey(String key, double height, String deleteLabel) {
    final isDelete = key == 'SİL';
    final colors = keyColors(key);
    final radius = BorderRadius.circular(8);
    return Expanded(
      flex: isDelete ? 14 : 10,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 1.5),
        child: Material(
          color: colors.background,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: () => onKey(key),
            child: SizedBox(
              height: height,
              child: Center(
                child: isDelete
                    ? Icon(Icons.backspace_outlined,
                        size: compact ? 16 : 20,
                        color: colors.foreground,
                        semanticLabel: deleteLabel)
                    : Text(
                        key,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: compact ? 15 : 17,
                          fontWeight: FontWeight.w900,
                          color: colors.foreground,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
