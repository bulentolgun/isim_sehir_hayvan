import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../ad_service.dart';
import '../services/play_time_ad_gate.dart';
import 'kelime_avi_board_widget.dart';
import 'kelime_avi_dictionary.dart';
import 'kelime_avi_engine.dart';
import 'kelime_avi_strings.dart';

class KelimeAviSoloPage extends StatefulWidget {
  const KelimeAviSoloPage({
    super.key,
    required this.oyuncuAdi,
    required this.dictionary,
  });

  final String oyuncuAdi;
  final KelimeAviDictionary dictionary;

  @override
  State<KelimeAviSoloPage> createState() => _KelimeAviSoloPageState();
}

class _KelimeAviSoloPageState extends State<KelimeAviSoloPage> {
  static const Color _anaTeal = Color(0xFF009688);
  static const Color _koyuTeal = Color(0xFF005B52);

  late KelimeAviStrings _s;
  late KelimeAviBoard _board;
  late int _remainingSeconds;

  Timer? _timer;
  int _quarterTurns = 0;
  int _score = 0;
  bool _finished = false;
  bool _scoreSaved = false;

  final List<String> _foundWords = [];
  final Set<String> _foundSet = {};
  final Map<String, int> _foundPoints = {};

  String _activeWord = '';
  int _activePoints = 0;
  KelimeAviSwipeState _activeState = KelimeAviSwipeState.idle;
  String _feedbackText = '';
  Color _feedbackColor = Colors.black54;

  @override
  void initState() {
    super.initState();
    _s = KelimeAviStrings(widget.dictionary.options.language);
    _startNewBoard();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startNewBoard() {
    _timer?.cancel();
    setState(() {
      _board = widget.dictionary.generateBoard();
      _remainingSeconds = widget.dictionary.options.durationSeconds;
      _quarterTurns = 0;
      _score = 0;
      _finished = false;
      _scoreSaved = false;
      _foundWords.clear();
      _foundSet.clear();
      _foundPoints.clear();
      _activeWord = '';
      _activePoints = 0;
      _activeState = KelimeAviSwipeState.idle;
      _feedbackText = '';
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        _finishRound();
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  void _finishRound() {
    if (_finished) return;
    setState(() {
      _remainingSeconds = 0;
      _finished = true;
      _activeWord = '';
      _activeState = KelimeAviSwipeState.idle;
    });
    if (!_scoreSaved && _score > 0) {
      _scoreSaved = true;
      KelimeAviEngine.skorKaydet(
        oyuncuAdi: widget.oyuncuAdi,
        kazanilanPuan: _score,
        isArena: false,
        language: widget.dictionary.options.language,
      );
    }
  }

  void _handleWordSubmitted(KelimeAviWordSubmission submission) {
    if (_finished) return;
    if (submission.wordKey.length < KelimeAviEngine.minWordLength) {
      setState(() {
        _feedbackText = _s.tooShort;
        _feedbackColor = Colors.black54;
      });
      return;
    }

    if (_foundSet.contains(submission.wordKey)) {
      HapticFeedback.lightImpact();
      setState(() {
        _feedbackText = '${submission.displayWord} · ${_s.alreadyFound}';
        _feedbackColor = const Color(0xFFD97706);
      });
      return;
    }

    if (!_board.validWords.contains(submission.wordKey)) {
      setState(() {
        _feedbackText = '${submission.displayWord} · ${_s.invalidWord}';
        _feedbackColor = const Color(0xFFDC2626);
      });
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() {
      _foundSet.add(submission.wordKey);
      _foundWords.insert(0, submission.wordKey);
      _foundPoints[submission.wordKey] = submission.points;
      _score += submission.points;
      _feedbackText = '${submission.displayWord} +${submission.points}';
      _feedbackColor = const Color(0xFF16A34A);
    });
  }

  Future<void> _confirmExit() async {
    if (_finished) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(_s.exitConfirmTitle,
            style: const TextStyle(fontWeight: FontWeight.w900)),
        content: Text(_s.exitConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(_s.stay),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _anaTeal),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(_s.exit),
          ),
        ],
      ),
    );
    if (shouldLeave == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  Widget _buildLiveStatusStrip() {
    if (_activeWord.isNotEmpty) {
      final bg = switch (_activeState) {
        KelimeAviSwipeState.validNew => const Color(0xFF22C55E),
        KelimeAviSwipeState.alreadyFound => const Color(0xFFF59E0B),
        _ => const Color(0xFF0EA5E9),
      };
      final suffix = _activeState == KelimeAviSwipeState.validNew
          ? ' +$_activePoints'
          : (_activeState == KelimeAviSwipeState.alreadyFound
              ? ' ✓'
              : '');
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          '$_activeWord$suffix',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.8,
          ),
        ),
      );
    }

    if (_feedbackText.isNotEmpty) {
      return Text(
        _feedbackText,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: _feedbackColor,
          fontSize: 14,
          fontWeight: FontWeight.w800,
        ),
      );
    }

    return Text(
      _s.swipeHint,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        color: Colors.black45,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildSummaryView() {
    final longest = _foundWords.isEmpty
        ? '-'
        : _board.displayWord(
            _foundWords.reduce((a, b) => a.length >= b.length ? a : b));

    return SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF009688), Color(0xFF2EC4B6)],
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  children: [
                    Text(
                      _s.roundFinished,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _StatTile(label: _s.scoreLabel, value: '$_score'),
                        _StatTile(
                          label: _s.wordsCount,
                          value: '${_foundWords.length}/${_board.totalWords}',
                        ),
                        _StatTile(label: _s.longestWord, value: longest),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: _anaTeal,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () async {
                          if (!await waitForAdBreak(context) || !mounted) {
                            return;
                          }
                          _startNewBoard();
                        },
                        icon: const Icon(Icons.replay_rounded),
                        label: Text(
                          _s.playAgain,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _koyuTeal,
                          side: const BorderSide(color: _anaTeal, width: 1.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.home_rounded),
                        label: Text(
                          _s.backToMenu,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              KelimeAviWordBreakdown(
                board: _board,
                foundWordsOrdered: _foundWords,
                foundPointsByWord: _foundPoints,
                strings: _s,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _finished,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF3F6F9),
        bottomNavigationBar: _finished
            ? const SafeArea(top: false, child: BottomBannerAdWidget())
            : null,
        body: Column(
          children: [
            KelimeAviTopBar(
              remainingSeconds: _remainingSeconds,
              score: _score,
              rotateTooltip: _s.rotateTooltip,
              onRotate: () {
                if (!_finished) {
                  setState(() => _quarterTurns = (_quarterTurns + 1) % 4);
                }
              },
              onClose: _confirmExit,
            ),
            if (_finished)
              Expanded(child: _buildSummaryView())
            else
              Expanded(
                child: SafeArea(
                  top: false,
                  child: Column(
                    children: [
                      KelimeAviLengthCountsBar(
                        board: _board,
                        foundWordKeys: _foundSet,
                      ),
                      Container(
                        width: double.infinity,
                        color: Colors.white,
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        alignment: Alignment.centerLeft,
                        child: _foundWords.isEmpty
                            ? Text(
                                _s.noWordsFoundYet,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.black38,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              )
                            : ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: _foundWords.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(width: 6),
                                itemBuilder: (_, index) {
                                  final key = _foundWords[index];
                                  return Center(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF22C55E),
                                        borderRadius: BorderRadius.circular(7),
                                      ),
                                      child: Text(
                                        _board.displayWord(key),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 36,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: _buildLiveStatusStrip(),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                          child: KelimeAviBoardWidget(
                            board: _board,
                            foundWordKeys: _foundSet,
                            quarterTurns: _quarterTurns,
                            enabled: !_finished,
                            onWordSubmitted: _handleWordSubmitted,
                            onPathChanged: (word, points, state) {
                              setState(() {
                                _activeWord = word;
                                _activePoints = points;
                                _activeState = state;
                              });
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
