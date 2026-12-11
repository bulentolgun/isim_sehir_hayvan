import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../ad_service.dart';
import '../services/multiplayer_rooms.dart';
import '../services/play_time_ad_gate.dart';
import '../services/room_presence.dart';
import 'kelime_avi_board_widget.dart';
import 'kelime_avi_dictionary.dart';
import 'kelime_avi_engine.dart';
import 'kelime_avi_strings.dart';

class KelimeAviArenaPage extends StatefulWidget {
  const KelimeAviArenaPage({
    super.key,
    required this.odaKodu,
    required this.oyuncuAdi,
    required this.isHost,
    required this.dictionary,
    required this.matchId,
  });

  final String odaKodu;
  final String oyuncuAdi;
  final bool isHost;
  final KelimeAviDictionary dictionary;
  final String matchId;

  @override
  State<KelimeAviArenaPage> createState() => _KelimeAviArenaPageState();
}

class _KelimeAviArenaPageState extends State<KelimeAviArenaPage> {
  static const Color _anaTeal = Color(0xFF009688);
  static const Color _koyuTeal = Color(0xFF005B52);

  late KelimeAviStrings _s;
  late DocumentReference<Map<String, dynamic>> _roomRef;
  late RoomPresence _presence;
  late bool _isHost;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _roomSub;
  Timer? _clockTimer;

  bool _removed = false;
  bool _paketUyumsuz = false;
  bool _initializing = false;
  bool _startingNextRound = false;

  int _roundNumber = 0;
  KelimeAviBoard? _board;
  int _roundEndTimeMs = 0;
  int _remainingSeconds = 0;
  bool _roundFinished = false;
  int _quarterTurns = 0;

  Map<String, int> _scores = {};
  Map<String, int> _wordCounts = {};
  Map<String, String> _longestWords = {};
  List<String> _players = [];

  int _myScore = 0;
  final List<String> _foundWords = [];
  final Set<String> _foundSet = {};
  final Map<String, int> _foundPoints = {};
  final Set<int> _savedRounds = {};

  String _activeWord = '';
  int _activePoints = 0;
  KelimeAviSwipeState _activeState = KelimeAviSwipeState.idle;
  String _feedbackText = '';
  Color _feedbackColor = Colors.black54;

  @override
  void initState() {
    super.initState();
    _s = KelimeAviStrings(widget.dictionary.options.language);
    _roomRef =
        FirebaseFirestore.instance.collection('odalar').doc(widget.odaKodu);
    _presence = RoomPresence(_roomRef, widget.oyuncuAdi);
    _isHost = widget.isHost;
    _remainingSeconds = widget.dictionary.options.durationSeconds;
    _listenRoom();
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _roomSub?.cancel();
    _presence.dispose();
    super.dispose();
  }

  bool _validRoom(Map<String, dynamic> data) =>
      !_paketUyumsuz &&
      data['macId'] == widget.matchId &&
      data['durum'] == 'BASLADI' &&
      widget.dictionary.config
          .allowsPlay(data, MultiplayerRooms.activePlayers(data));

  void _rejectRoom() {
    _clockTimer?.cancel();
    setState(() => _paketUyumsuz = true);
  }

  Future<void> _hostInitialize(
    List<String> active,
    Object? rawInitialBoard,
  ) async {
    if (!_isHost || _initializing) return;
    _initializing = true;
    try {
      final board = widget.dictionary.decodeBoard(rawInitialBoard) ??
          widget.dictionary.generateBoard();
      final duration = widget.dictionary.options.durationSeconds;
      final endTime = _presence.now
          .add(Duration(seconds: duration))
          .millisecondsSinceEpoch;
      await MultiplayerRooms.initializeGame(
        _roomRef,
        widget.oyuncuAdi,
        'kelimeAviState',
        {
          'round': 1,
          'phase': 'playing',
          'board': board.toJson(),
          'roundEndTime': endTime,
          'scores': {for (final p in active) p: 0},
          'wordCounts': {for (final p in active) p: 0},
          'longestWords': {for (final p in active) p: ''},
        },
        canUpdate: _validRoom,
      );
    } catch (error) {
      debugPrint('Kelime Avı oda oyunu başlatılamadı: $error');
    } finally {
      _initializing = false;
    }
  }

  Future<void> _hostStartNextRound() async {
    if (!_isHost || _startingNextRound) return;
    _startingNextRound = true;
    try {
      if (!await waitForAdBreak(context) || !mounted) return;
      final nextBoard = widget.dictionary.generateBoard();
      final duration = widget.dictionary.options.durationSeconds;
      final endTime = _presence.now
          .add(Duration(seconds: duration))
          .millisecondsSinceEpoch;
      final nextRound = _roundNumber + 1;

      await FirebaseFirestore.instance.runTransaction((tx) async {
        final snap = await tx.get(_roomRef);
        final data = snap.data();
        if (data == null ||
            !_validRoom(data) ||
            data['kurucu'] != widget.oyuncuAdi) {
          return;
        }
        final active = MultiplayerRooms.activePlayers(data);
        tx.update(_roomRef, {
          'kelimeAviState': {
            'round': nextRound,
            'phase': 'playing',
            'board': nextBoard.toJson(),
            'roundEndTime': endTime,
            'scores': {for (final p in active) p: 0},
            'wordCounts': {for (final p in active) p: 0},
            'longestWords': {for (final p in active) p: ''},
          },
        });
      });
    } catch (error) {
      debugPrint('Kelime Avı yeni tur başlatılamadı: $error');
    } finally {
      _startingNextRound = false;
    }
  }

  void _listenRoom() {
    _roomSub = _roomRef.snapshots(includeMetadataChanges: true).listen((snap) {
      if (!mounted || _paketUyumsuz || snap.metadata.isFromCache) return;
      if (!snap.exists) {
        _rejectRoom();
        return;
      }
      final data = snap.data()!;
      if (!_validRoom(data)) {
        _rejectRoom();
        return;
      }
      final active = MultiplayerRooms.activePlayers(data);
      _presence.updateParticipants(active);
      if (!active.contains(widget.oyuncuAdi)) {
        if (!_removed) {
          _removed = true;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(_s.disconnected)),
          );
          Navigator.of(context).maybePop();
        }
        return;
      }

      _isHost = data['kurucu'] == widget.oyuncuAdi;
      final rawState = data['kelimeAviState'];
      if (rawState is! Map) {
        if (_isHost) {
          _hostInitialize(active, data[KelimeAviRoomConfig.boardField]);
        }
        return;
      }

      final state = Map<String, dynamic>.from(rawState);
      final incomingRound = (state['round'] as num?)?.toInt() ?? 1;
      final endTimeMs = (state['roundEndTime'] as num?)?.toInt() ?? 0;

      final rawScores = state['scores'] as Map? ?? const {};
      final rawCounts = state['wordCounts'] as Map? ?? const {};
      final rawLongest = state['longestWords'] as Map? ?? const {};

      final scores = <String, int>{
        for (final p in active) p: (rawScores[p] as num?)?.toInt() ?? 0,
      };
      final wordCounts = <String, int>{
        for (final p in active) p: (rawCounts[p] as num?)?.toInt() ?? 0,
      };
      final longestWords = <String, String>{
        for (final p in active) p: (rawLongest[p] ?? '').toString(),
      };

      final roundChanged = incomingRound != _roundNumber || _board == null;
      KelimeAviBoard? decodedBoard = _board;
      if (roundChanged) {
        decodedBoard = widget.dictionary.decodeBoard(state['board']);
        if (decodedBoard == null) {
          _rejectRoom();
          return;
        }
      }

      final nowMs = _presence.now.millisecondsSinceEpoch;
      final secsLeft = endTimeMs > 0
          ? ((endTimeMs - nowMs) / 1000).ceil().clamp(
                0,
                widget.dictionary.options.durationSeconds,
              )
          : 0;
      final isFinished = state['phase'] == 'finished' || secsLeft <= 0;

      setState(() {
        _players = active;
        _scores = scores;
        _wordCounts = wordCounts;
        _longestWords = longestWords;
        if (roundChanged) {
          _roundNumber = incomingRound;
          _board = decodedBoard;
          _quarterTurns = 0;
          _myScore = scores[widget.oyuncuAdi] ?? 0;
          _foundWords.clear();
          _foundSet.clear();
          _foundPoints.clear();
          _activeWord = '';
          _activePoints = 0;
          _activeState = KelimeAviSwipeState.idle;
          _feedbackText = '';
        }
        _roundEndTimeMs = endTimeMs;
        _remainingSeconds = secsLeft;
        _roundFinished = isFinished;
      });

      if (roundChanged) {
        _startClock();
      }
      if (isFinished) {
        _onRoundEnded();
      }
    });
  }

  void _startClock() {
    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(const Duration(milliseconds: 400), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_roundEndTimeMs <= 0) return;
      final nowMs = _presence.now.millisecondsSinceEpoch;
      final left = ((_roundEndTimeMs - nowMs) / 1000)
          .ceil()
          .clamp(0, widget.dictionary.options.durationSeconds);
      if (left <= 0) {
        timer.cancel();
        if (!_roundFinished) {
          setState(() {
            _remainingSeconds = 0;
            _roundFinished = true;
            _activeWord = '';
            _activeState = KelimeAviSwipeState.idle;
          });
          _onRoundEnded();
        }
      } else if (left != _remainingSeconds) {
        setState(() => _remainingSeconds = left);
      }
    });
  }

  void _onRoundEnded() {
    final roundKey = _roundNumber;
    if (roundKey > 0 && !_savedRounds.contains(roundKey)) {
      _savedRounds.add(roundKey);
      if (_myScore > 0) {
        KelimeAviEngine.skorKaydet(
          oyuncuAdi: widget.oyuncuAdi,
          kazanilanPuan: _myScore,
          isArena: true,
          macId: '${widget.matchId}_r$roundKey',
          language: widget.dictionary.options.language,
        );
      }
    }
    if (_isHost) {
      _roomRef.update({'kelimeAviState.phase': 'finished'}).catchError((_) {});
    }
  }

  void _handleWordSubmitted(KelimeAviWordSubmission submission) {
    final board = _board;
    if (_roundFinished || board == null) return;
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

    if (!board.validWords.contains(submission.wordKey)) {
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
      _myScore += submission.points;
      _scores[widget.oyuncuAdi] = _myScore;
      _wordCounts[widget.oyuncuAdi] = _foundWords.length;
      final longest = _foundWords.reduce((a, b) => a.length >= b.length ? a : b);
      _longestWords[widget.oyuncuAdi] = board.displayWord(longest);
      _feedbackText = '${submission.displayWord} +${submission.points}';
      _feedbackColor = const Color(0xFF16A34A);
    });

    final longestDisplay = _longestWords[widget.oyuncuAdi] ?? '';
    _roomRef.update({
      'kelimeAviState.scores.${widget.oyuncuAdi}': _myScore,
      'kelimeAviState.wordCounts.${widget.oyuncuAdi}': _foundWords.length,
      'kelimeAviState.longestWords.${widget.oyuncuAdi}': longestDisplay,
    }).catchError((e) => debugPrint('Kelime Avı skor eşitleme hatası: $e'));
  }

  Future<void> _confirmExit() async {
    if (_roundFinished) {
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

  List<String> _sortedPlayers() {
    final list = List<String>.from(_players);
    list.sort((a, b) {
      final scoreCmp = (_scores[b] ?? 0).compareTo(_scores[a] ?? 0);
      if (scoreCmp != 0) return scoreCmp;
      return (_wordCounts[b] ?? 0).compareTo(_wordCounts[a] ?? 0);
    });
    return list;
  }

  Widget _buildLiveScoreStrip() {
    final ordered = _sortedPlayers();
    return Container(
      width: double.infinity,
      color: const Color(0xFFE0F7F4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (var i = 0; i < ordered.length; i++)
              Container(
                margin: const EdgeInsets.only(right: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: ordered[i] == widget.oyuncuAdi
                      ? _anaTeal
                      : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: ordered[i] == widget.oyuncuAdi
                        ? _koyuTeal
                        : const Color(0xFF99F6E4),
                  ),
                ),
                child: Text(
                  '${i + 1}. ${ordered[i]} · ${_scores[ordered[i]] ?? 0}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: ordered[i] == widget.oyuncuAdi
                        ? Colors.white
                        : _koyuTeal,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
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
          : (_activeState == KelimeAviSwipeState.alreadyFound ? ' ✓' : '');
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

  Widget _buildSummaryView(KelimeAviBoard board) {
    final ordered = _sortedPlayers();
    return SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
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
                        fontSize: 23,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (var i = 0; i < ordered.length; i++)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: ordered[i] == widget.oyuncuAdi
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Text(
                              i == 0
                                  ? '🥇'
                                  : (i == 1
                                      ? '🥈'
                                      : (i == 2 ? '🥉' : '${i + 1}.')),
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.w900),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    ordered[i],
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      color: _koyuTeal,
                                      fontSize: 15,
                                    ),
                                  ),
                                  Text(
                                    '${_wordCounts[ordered[i]] ?? 0} ${_s.wordsCount}'
                                    '${(_longestWords[ordered[i]] ?? '').isNotEmpty ? ' · ${_longestWords[ordered[i]]}' : ''}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.black54,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${_scores[ordered[i]] ?? 0}',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: _anaTeal,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  if (_isHost) ...[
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
                          onPressed: _hostStartNextRound,
                          icon: const Icon(Icons.replay_rounded),
                          label: Text(
                            _s.nextRound,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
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
                        onPressed: () async {
                          if (!await waitForAdBreak(context) || !mounted) {
                            return;
                          }
                          Navigator.of(context).pop();
                        },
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
                board: board,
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
    if (_paketUyumsuz) {
      return Scaffold(
        backgroundColor: const Color(0xFFF3F6F9),
        appBar: AppBar(
          title: Text(_s.title),
          backgroundColor: _anaTeal,
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _s.packageMismatch,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: _anaTeal),
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(_s.backToMenu),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final board = _board;
    return PopScope(
      canPop: _roundFinished,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF3F6F9),
        bottomNavigationBar: _roundFinished
            ? const SafeArea(top: false, child: BottomBannerAdWidget())
            : null,
        body: Column(
          children: [
            KelimeAviTopBar(
              remainingSeconds: _remainingSeconds,
              score: _myScore,
              rotateTooltip: _s.rotateTooltip,
              onRotate: () {
                if (!_roundFinished) {
                  setState(() => _quarterTurns = (_quarterTurns + 1) % 4);
                }
              },
              onClose: _confirmExit,
            ),
            if (board == null)
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(color: _anaTeal),
                      const SizedBox(height: 12),
                      Text(
                        _s.preparingBoard,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: _koyuTeal,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else if (_roundFinished)
              Expanded(child: _buildSummaryView(board))
            else
              Expanded(
                child: SafeArea(
                  top: false,
                  child: Column(
                    children: [
                      _buildLiveScoreStrip(),
                      KelimeAviLengthCountsBar(
                        board: board,
                        foundWordKeys: _foundSet,
                      ),
                      Container(
                        width: double.infinity,
                        color: Colors.white,
                        height: 42,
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
                                          horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF22C55E),
                                        borderRadius: BorderRadius.circular(7),
                                      ),
                                      child: Text(
                                        board.displayWord(key),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        height: 34,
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
                            board: board,
                            foundWordKeys: _foundSet,
                            quarterTurns: _quarterTurns,
                            enabled: !_roundFinished,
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
