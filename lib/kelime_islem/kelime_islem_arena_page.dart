// ============================================================================
// BÖLÜM 1: KÜTÜPHANELER VE SINIF TANIMLAMASI (2-10 KİŞİLİK YARIŞMA MODU)
// ============================================================================
import 'dart:async';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../widgets/game_ui_text.dart';
import '../services/play_time_ad_gate.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'kelime_islem_engine.dart';
import 'kelime_islem_dictionary.dart';
import '../database_helper.dart';
import '../services/multiplayer_rooms.dart';
import '../services/room_presence.dart';

class KelimeIslemArenaPage extends StatefulWidget {
  final String odaKodu;
  final String oyuncuAdi;
  final bool isHost;
  final String matchId;
  final KelimeIslemDictionary dictionary;

  const KelimeIslemArenaPage({
    super.key,
    required this.odaKodu,
    required this.oyuncuAdi,
    required this.isHost,
    required this.matchId,
    required this.dictionary,
  });

  @override
  State<KelimeIslemArenaPage> createState() => _KelimeIslemArenaPageState();
}

class _MathTile {
  final int id;
  final int value;
  final String expr;
  final bool isDerived;

  const _MathTile({
    required this.id,
    required this.value,
    required this.expr,
    this.isDerived = false,
  });
}

class _MathSnapshot {
  final List<_MathTile> tiles;
  final List<String> steps;

  const _MathSnapshot(this.tiles, this.steps);
}
// ============================================================================
// BÖLÜM 1 SONU
// ============================================================================

// ============================================================================
// BÖLÜM 2: OYUN DURUMU VE GERÇEK ZAMANLI FİRESTORE SENKRONİZASYONU
// ============================================================================
class _KelimeIslemArenaPageState extends State<KelimeIslemArenaPage> {
  GameUiText get _ui => GameUiText.of(context);

  AppLocalizations get _l10n => AppLocalizations.of(context)!;

  String _playerName(String name) =>
      name == 'Misafir' ? _l10n.kelimeIslemGuest : name;

  static const int totalRounds = 5;
  static const int roundDurationSeconds = 90;
  static const Color purple = Color(0xFF00897B);
  static const Color ink = Color(0xFF0F3D3E);

  late DocumentReference<Map<String, dynamic>> _roomRef;
  late RoomPresence _presence;
  late bool _isHost;
  bool _removed = false;
  bool _initializing = false;
  bool _incompatible = false;
  List<String>? _opening;
  List<String>? _activeWordRack;
  Future<List<String>>? _wordSolutions;
  StreamSubscription? _roomSub;

  Map<String, dynamic>? _roomData;
  Map<String, dynamic> _arenaState = {};

  int _activeRound = -1;
  bool _mySubmitted = false;
  bool _isChecking = false;
  String _statusMessage = '';
  int _myLastGained = 0;

  // Kelime turu yerel state
  List<int> _selectedLetterIndices = [];
  final TextEditingController _jokerCtrl = TextEditingController();

  // İşlem turu yerel state + Kenara Koy (En İyi Sonuç Hafızası)
  List<_MathTile> _mathTiles = [];
  List<String> _mathSteps = [];
  final List<_MathSnapshot> _mathHistory = [];
  int? _selectedFirstTileId;
  String? _selectedOperator;
  int _nextTileId = 100;
  int _bestReachedValue = 0;
  String _bestReachedExpr = '';
  int? _savedBestValue;
  String _savedBestExpr = '';

  int _remainingSeconds = roundDurationSeconds;
  Timer? _roundTimer;
  int? _lastEndTime;
  bool _isAdvancing = false;
  bool _isGameOverShown = false;

  @override
  void initState() {
    super.initState();
    _roomRef = FirebaseFirestore.instance.collection('odalar').doc(widget.odaKodu);
    _presence = RoomPresence(_roomRef, widget.oyuncuAdi);
    _isHost = widget.isHost;
    _listenRoom();
  }

  bool _validRoom(Map<String, dynamic> data) {
    final rack = data[KelimeIslemRoomConfig.openingField];
    return !_incompatible && data['macId'] == widget.matchId &&
        data['durum'] == 'BASLADI' && _opening != null && rack is List &&
        listEquals<Object?>(rack, _opening) &&
        widget.dictionary.config.allowsPlay(data, MultiplayerRooms.activePlayers(data));
  }

  void _rejectRoom() {
    _roundTimer?.cancel();
    setState(() => _incompatible = true);
  }

  List<String>? _readRack(Object? raw) {
    if (raw is! List || !raw.every((tile) => tile is String)) return null;
    final rack = List<String>.from(raw);
    return widget.dictionary.isRack(rack) ? rack : null;
  }

  Future<void> _initArenaIfHost(List<String> players) async {
    if (!_isHost || _initializing) return;
    _initializing = true;
    try {
      final Map<String, int> initialScores = {for (final p in players) p: 0};

      await MultiplayerRooms.initializeGame(_roomRef, widget.oyuncuAdi, 'arenaState', {
          'round': 0,
          'type': 'word',
          'phase': 'playing',
          'letters': _opening!,
          'numbers': <int>[],
          'targetNumber': 0,
          'solutionHint': '',
          'scores': initialScores,
          'submissions': <String, dynamic>{},
          'exactWinner': '',
          'roundEndTime': _presence.now
              .add(const Duration(seconds: roundDurationSeconds))
              .millisecondsSinceEpoch,
        }, canUpdate: _validRoom);
    } catch (e) {
      debugPrint('Oda oyunu başlatılamadı: $e');
    } finally {
      _initializing = false;
    }
  }

  void _resetMathBoard(List<int> numbers, int target, {bool keepSaved = false}) {
    _mathHistory.clear();
    _mathSteps = [];
    _selectedFirstTileId = null;
    _selectedOperator = null;
    _nextTileId = 100;
    if (!keepSaved) {
      _savedBestValue = null;
      _savedBestExpr = '';
    }
    _mathTiles = List.generate(
      numbers.length,
          (i) => _MathTile(id: i + 1, value: numbers[i], expr: '${numbers[i]}'),
    );
    if (_mathTiles.isNotEmpty) {
      _MathTile closest = _mathTiles.first;
      for (final t in _mathTiles) {
        if ((target - t.value).abs() < (target - closest.value).abs()) {
          closest = t;
        }
      }
      _bestReachedValue = closest.value;
      _bestReachedExpr = closest.expr;
    } else {
      _bestReachedValue = 0;
      _bestReachedExpr = '';
    }
  }

  void _listenRoom() {
    _roomSub = _roomRef.snapshots(includeMetadataChanges: true).listen((snapshot) {
      if (!mounted || _incompatible || snapshot.metadata.isFromCache ||
          snapshot.metadata.hasPendingWrites) return;
      if (!snapshot.exists) {
        _rejectRoom();
        return;
      }
      final data = snapshot.data()!;
      _opening ??= _readRack(data[KelimeIslemRoomConfig.openingField]);
      if (!_validRoom(data)) {
        _rejectRoom();
        return;
      }
      final active = MultiplayerRooms.activePlayers(data);
      _presence.updateParticipants(active);
      if (!active.contains(widget.oyuncuAdi)) {
        if (!_removed && !snapshot.metadata.isFromCache &&
            !snapshot.metadata.hasPendingWrites) {
          _removed = true;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(_ui.connectionTimedOut)),
          );
          Navigator.of(context).maybePop();
        }
        return;
      }
      _isHost = data['kurucu'] == widget.oyuncuAdi;
      final state = Map<String, dynamic>.from(data['arenaState'] ?? {});
      if (state.isEmpty) {
        if (_isHost) _initArenaIfHost(active);
        return;
      }

      final int round = (state['round'] as num?)?.toInt() ?? 0;
      final wordRound = state['type'] == 'word';
      final rack = wordRound ? _readRack(state['letters']) : null;
      if (wordRound && (rack == null ||
          (round == 0 && !listEquals(rack, _opening)) ||
          (round == _activeRound && !listEquals(rack, _activeWordRack)))) {
        _rejectRoom();
        return;
      }
      if (round != _activeRound) {
        _activeRound = round;
        _activeWordRack = rack;
        _wordSolutions = null;
        _mySubmitted = false;
        _isChecking = false;
        _statusMessage = '';
        _myLastGained = 0;
        _selectedLetterIndices = [];
        _jokerCtrl.clear();

        if ((state['type'] ?? 'word') == 'math') {
          final nums = List<int>.from(state['numbers'] ?? []);
          final target = (state['targetNumber'] as num?)?.toInt() ?? 0;
          _resetMathBoard(nums, target, keepSaved: false);
        }
      }

      setState(() {
        _roomData = data;
        _arenaState = state;
      });

      final String phase = (state['phase'] ?? 'playing').toString();
      final int endTime = (state['roundEndTime'] as num?)?.toInt() ?? 0;
      if (_isHost && phase == 'playing' && endTime > 0 &&
          endTime <= _presence.now.millisecondsSinceEpoch) {
        _closeRound();
      }

      if (phase == 'game_over') {
        _roundTimer?.cancel();
        _showFinalLeaderboard();
        return;
      }

      if (phase == 'playing') {
        if (endTime != 0 && endTime != _lastEndTime) {
          _lastEndTime = endTime;
          _startRoundTimer(endTime);
        }

        if (_isHost && !_isAdvancing) {
          final List<String> players =
          MultiplayerRooms.activePlayers(data);
          final Map<String, dynamic> subs =
          Map<String, dynamic>.from(state['submissions'] ?? {});
          if (players.isNotEmpty && players.every(subs.containsKey)) {
            _closeRound();
          }
        }
      } else {
        _roundTimer?.cancel();
        _lastEndTime = null;
      }
    });
  }

  void _startRoundTimer(int endTimeMs) {
    _roundTimer?.cancel();
    setState(() {
      _remainingSeconds =
          ((endTimeMs - _presence.now.millisecondsSinceEpoch) / 1000)
              .ceil()
              .clamp(0, roundDurationSeconds);
    });

    _roundTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final left = ((endTimeMs - _presence.now.millisecondsSinceEpoch) / 1000)
          .ceil()
          .clamp(0, roundDurationSeconds);
      setState(() => _remainingSeconds = left);

      if (left <= 0) {
        timer.cancel();
        if (!_mySubmitted && (_arenaState['type'] == 'math')) {
          _submitBestMathResult();
        }
        if (_isHost && (_arenaState['phase'] == 'playing')) {
          _closeRound();
        }
      }
    });
  }

  @override
  void dispose() {
    _roundTimer?.cancel();
    _roomSub?.cancel();
    _presence.dispose();
    _jokerCtrl.dispose();
    super.dispose();
  }
// ============================================================================
// BÖLÜM 2 SONU
// ============================================================================

// ============================================================================
// BÖLÜM 3: KELİME VE TIKLAMALI İŞLEM MOTORU, PUANLAMA VE TUR GEÇİŞİ
// ============================================================================
  String _buildCurrentWord(List<String> letters) {
    final buffer = StringBuffer();
    for (final idx in _selectedLetterIndices) {
      final ch = letters[idx];
      if (ch == '★') {
        buffer.write(widget.dictionary.options.jokerLetter(_jokerCtrl.text) ?? '?');
      } else {
        buffer.write(ch);
      }
    }
    return buffer.toString();
  }

  Future<void> _submitWord() async {
    final expectedRound = _arenaState['round'];
    if (_mySubmitted || _isChecking || _arenaState['phase'] != 'playing') return;
    final List<String> letters =
    List<String>.from(_arenaState['letters'] ?? []);
    final String kelime = _buildCurrentWord(letters);

    if (kelime.length < 3 || kelime.contains('?')) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                _l10n.kelimeIslemWordTooShort)),
      );
      return;
    }

    setState(() {
      _isChecking = true;
      _statusMessage = _l10n.kelimeIslemCheckingPack;
    });

    final bool valid;
    try {
      valid = await widget.dictionary.accepts(kelime, letters);
    } catch (_) {
      if (mounted && _arenaState['round'] == expectedRound) {
        setState(() {
          _isChecking = false;
          _statusMessage = _ui.readPackFailed;
        });
      }
      return;
    }
    if (!mounted || _incompatible || _arenaState['round'] != expectedRound) return;

    if (!valid) {
      setState(() {
        _isChecking = false;
        _statusMessage =
        _l10n.kelimeIslemUnknownWord(kelime);
      });
      return;
    }

    try {
      final gained = await FirebaseFirestore.instance.runTransaction<int?>((tx) async {
        final snap = await tx.get(_roomRef);
        final data = snap.data() ?? {};
        if (!_validRoom(data)) return null;
        final state = Map<String, dynamic>.from(data['arenaState'] ?? {});
        if (state['phase'] != 'playing' || state['round'] != expectedRound ||
            state['type'] != 'word' || !listEquals(_readRack(state['letters']), letters) ||
            (state['roundEndTime'] as num? ?? 0) < _presence.now.millisecondsSinceEpoch ||
            !MultiplayerRooms.activePlayers(data).contains(widget.oyuncuAdi)) {
          return null;
        }
        final subs = Map<String, dynamic>.from(state['submissions'] ?? {});
        if (subs.containsKey(widget.oyuncuAdi)) return null;
        final int rank = subs.length + 1;
        final int speedBonus = rank == 1 ? 30 : (rank == 2 ? 20 : 10);
        final int lengthBonus = kelime.length >= 8 ? 30 : 0;
        final int gained = (kelime.length * 12) + speedBonus + lengthBonus;
        subs[widget.oyuncuAdi] = {
          'answer': kelime, 'gained': gained, 'rank': rank,
        };
        final scores = Map<String, dynamic>.from(state['scores'] ?? {});
        scores[widget.oyuncuAdi] =
            ((scores[widget.oyuncuAdi] as num?)?.toInt() ?? 0) + gained;
        tx.update(_roomRef, {
          'arenaState.submissions': subs,
          'arenaState.scores': scores,
        });
        return gained;
      });
      if (mounted && _arenaState['round'] == expectedRound) {
        setState(() {
          _isChecking = false;
          if (gained != null) {
            _mySubmitted = true;
            _myLastGained = gained;
          }
        });
      }
    } catch (_) {
      if (mounted && _arenaState['round'] == expectedRound) {
        setState(() {
          _isChecking = false;
          _statusMessage = _l10n.kelimeIslemSubmissionFailed;
        });
      }
    }
  }

  void _updateSavedBest(int target) {
    if (_mathSteps.isEmpty) return;
    final int currentDiff = (target - _bestReachedValue).abs();
    if (_savedBestValue == null ||
        currentDiff < (target - _savedBestValue!).abs()) {
      _savedBestValue = _bestReachedValue;
      _savedBestExpr = _bestReachedExpr;
    }
  }

  void _onTapMathTile(_MathTile tile) {
    if (_mySubmitted || _arenaState['phase'] != 'playing') return;

    setState(() {
      _statusMessage = '';
      if (_selectedFirstTileId == null) {
        _selectedFirstTileId = tile.id;
        return;
      }

      if (_selectedFirstTileId == tile.id) {
        _selectedFirstTileId = null;
        _selectedOperator = null;
        return;
      }

      if (_selectedOperator == null) {
        _selectedFirstTileId = tile.id;
        return;
      }

      final firstTile = _mathTiles.firstWhere((t) => t.id == _selectedFirstTileId);
      final int a = firstTile.value;
      final int b = tile.value;
      final String op = _selectedOperator!;

      int? result;
      if (op == '+') {
        result = a + b;
      } else if (op == '-') {
        if (a - b <= 0) {
          _statusMessage = _l10n.kelimeIslemInvalidSubtraction;
          _selectedFirstTileId = null;
          _selectedOperator = null;
          return;
        }
        result = a - b;
      } else if (op == '×') {
        result = a * b;
      } else if (op == '÷') {
        if (b == 0 || a % b != 0) {
          _statusMessage = _l10n.kelimeIslemInvalidDivision(a, b);
          _selectedFirstTileId = null;
          _selectedOperator = null;
          return;
        }
        result = a ~/ b;
      }

      if (result == null) return;

      _mathHistory.add(_MathSnapshot(
          List<_MathTile>.from(_mathTiles), List<String>.from(_mathSteps)));

      final String stepText = '$a $op $b = $result';
      final String combinedExpr = '(${firstTile.expr} $op ${tile.expr})';
      final newTile = _MathTile(
        id: _nextTileId++,
        value: result,
        expr: combinedExpr,
        isDerived: true,
      );

      _mathTiles.removeWhere((t) => t.id == firstTile.id || t.id == tile.id);
      _mathTiles.add(newTile);
      _mathSteps.add(stepText);
      _selectedFirstTileId = null;
      _selectedOperator = null;

      final int target = (_arenaState['targetNumber'] as num?)?.toInt() ?? 0;
      if ((target - result).abs() <= (target - _bestReachedValue).abs()) {
        _bestReachedValue = result;
        _bestReachedExpr = combinedExpr;
      }
      _updateSavedBest(target);

      if (result == target) {
        _submitMathResult(result, combinedExpr);
      }
    });
  }

  void _undoMathStep() {
    if (_mathHistory.isEmpty || _mySubmitted) return;
    setState(() {
      final last = _mathHistory.removeLast();
      _mathTiles = last.tiles;
      _mathSteps = last.steps;
      _selectedFirstTileId = null;
      _selectedOperator = null;
      _statusMessage = '';
    });
  }

  void _saveAndResetMathBoard(List<int> rawNumbers, int target) {
    if (_mySubmitted) return;
    setState(() {
      _updateSavedBest(target);
      _resetMathBoard(rawNumbers, target, keepSaved: true);
    });
    if (_savedBestValue != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              _l10n.kelimeIslemBoardReset(_savedBestValue!)),
          duration: const Duration(seconds: 2),
          backgroundColor: const Color(0xFF00695C),
        ),
      );
    }
  }

  Future<void> _submitBestMathResult() async {
    final int target = (_arenaState['targetNumber'] as num?)?.toInt() ?? 0;
    int finalVal = _bestReachedValue;
    String finalExpr = _bestReachedExpr;

    if (_savedBestValue != null) {
      if ((target - _savedBestValue!).abs() < (target - finalVal).abs()) {
        finalVal = _savedBestValue!;
        finalExpr = _savedBestExpr;
      }
    }
    await _submitMathResult(finalVal, finalExpr);
  }

  Future<void> _submitMathResult(int reachedValue, String expr) async {
    final expectedRound = _arenaState['round'];
    if (_mySubmitted || _arenaState['phase'] != 'playing') return;

    final int target = (_arenaState['targetNumber'] as num?)?.toInt() ?? 0;
    final int fark = (target - reachedValue).abs();
    final bool tamIsabet = fark == 0;

    await FirebaseFirestore.instance.runTransaction((tx) async {
      final snap = await tx.get(_roomRef);
      final data = snap.data() ?? {};
      if (!_validRoom(data)) return;
      final state = Map<String, dynamic>.from(data['arenaState'] ?? {});
      if (state['phase'] != 'playing' || state['round'] != expectedRound ||
          (state['roundEndTime'] as num? ?? 0) < _presence.now.millisecondsSinceEpoch ||
          !MultiplayerRooms.activePlayers(data).contains(widget.oyuncuAdi)) return;

      final Map<String, dynamic> subs =
      Map<String, dynamic>.from(state['submissions'] ?? {});
      if (subs.containsKey(widget.oyuncuAdi)) return;

      final gained = KelimeIslemEngine.arenaIslemPuani(fark, _remainingSeconds);

      subs[widget.oyuncuAdi] = {
        'answer': '$reachedValue  [$expr]',
        'gained': gained,
        'diff': fark,
      };

      final Map<String, dynamic> scores =
      Map<String, dynamic>.from(state['scores'] ?? {});
      scores[widget.oyuncuAdi] =
          ((scores[widget.oyuncuAdi] as num?)?.toInt() ?? 0) + gained;

      if (mounted) {
        setState(() {
          _mySubmitted = true;
          _myLastGained = gained;
        });
      }

      final Map<String, dynamic> updates = {
        'arenaState.submissions': subs,
        'arenaState.scores': scores,
      };

      if (tamIsabet) {
        updates['arenaState.phase'] = 'round_end';
        updates['arenaState.exactWinner'] = widget.oyuncuAdi;
      }

      tx.update(_roomRef, updates);
    });
  }

  Future<void> _closeRound() async {
    if (!_isHost || _isAdvancing) return;
    _isAdvancing = true;
    try {
      await MultiplayerRooms.updateGamePhase(
        _roomRef,
        host: widget.oyuncuAdi,
        stateField: 'arenaState',
        round: _arenaState['round'],
        phase: 'playing',
        canUpdate: _validRoom,
        changes: {
          'arenaState.phase': 'round_end',
        },
      );
    } catch (e) {
      debugPrint('Tur kapatılamadı: $e');
    } finally {
      _isAdvancing = false;
    }
  }

  Future<void> _nextRound() async {
    if (!_isHost || _isAdvancing) return;
    setState(() => _isAdvancing = true);
    try {
      final expectedRound = _arenaState['round'];
      if (!await waitForAdBreak(context) || !mounted) return;
      Future<void> advance(Map<String, dynamic> changes) {
        return MultiplayerRooms.updateGamePhase(
          _roomRef,
          host: widget.oyuncuAdi,
          stateField: 'arenaState',
          round: expectedRound,
          phase: 'round_end',
          canUpdate: _validRoom,
          changes: changes,
        );
      }

      final int currentRound = (_arenaState['round'] as num?)?.toInt() ?? 0;
      final int nextRound = currentRound + 1;

      if (nextRound >= totalRounds) {
        await advance({'arenaState.phase': 'game_over'});
        return;
      }

      final bool isWordRound = nextRound.isEven;
      if (isWordRound) {
        final kelimeVerisi = await widget.dictionary.round();
        await advance({
          'arenaState.round': nextRound,
          'arenaState.type': 'word',
          'arenaState.phase': 'playing',
          'arenaState.letters': List<String>.from(kelimeVerisi.harfler),
          'arenaState.numbers': <int>[],
          'arenaState.targetNumber': 0,
          'arenaState.solutionHint': '',
          'arenaState.submissions': <String, dynamic>{},
          'arenaState.exactWinner': '',
          'arenaState.roundEndTime': _presence.now
              .add(const Duration(seconds: roundDurationSeconds))
              .millisecondsSinceEpoch,
        });
      } else {
        final islemVerisi = KelimeIslemEngine.yeniIslemTuruUret();
        await advance({
          'arenaState.round': nextRound,
          'arenaState.type': 'math',
          'arenaState.phase': 'playing',
          'arenaState.letters': <String>[],
          'arenaState.numbers': List<int>.from(islemVerisi.sayilar),
          'arenaState.targetNumber': islemVerisi.hedefSayi,
          'arenaState.solutionHint': islemVerisi.cozumYolu,
          'arenaState.submissions': <String, dynamic>{},
          'arenaState.exactWinner': '',
          'arenaState.roundEndTime': _presence.now
              .add(const Duration(seconds: roundDurationSeconds))
              .millisecondsSinceEpoch,
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_ui.nextRoundFailed)),
        );
      }
    } finally {
      if (mounted) setState(() => _isAdvancing = false);
    }
  }

  Future<void> _showFinalLeaderboard() async {
    if (_isGameOverShown) return;
    _isGameOverShown = true;

    final Map<String, dynamic> scores =
    Map<String, dynamic>.from(_arenaState['scores'] ?? {});
    final sorted = scores.entries.toList()
      ..sort((a, b) => ((b.value as num?)?.toInt() ?? 0)
          .compareTo((a.value as num?)?.toInt() ?? 0));

    final int myScore = (scores[widget.oyuncuAdi] as num?)?.toInt() ?? 0;
    final bool iAmFirst = sorted.isNotEmpty &&
        sorted.first.key == widget.oyuncuAdi &&
        myScore > 0;

    try {
      await DatabaseHelper.instance.saveKelimeIslemScore(
        oyuncuAdi: widget.oyuncuAdi,
        macId: 'ki_arena_${widget.matchId}',
        puan: myScore,
        isPvp: true,
        kazandi: iAmFirst ? true : null,
        language: widget.dictionary.options.language,
      );
    } catch (_) {}

    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => AlertDialog(
        scrollable: true,
        backgroundColor: const Color(0xFFF7FCFB),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          _l10n.kelimeIslemMatchResults,
          textAlign: TextAlign.center,
          style:
          TextStyle(fontWeight: FontWeight.w900, color: ink, fontSize: 20),
        ),
        content: SizedBox(
          width: 340,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(sorted.length, (i) {
              final entry = sorted[i];
              final medal = i == 0
                  ? '🥇'
                  : (i == 1 ? '🥈' : (i == 2 ? '🥉' : '${i + 1}.'));
              final isMe = entry.key == widget.oyuncuAdi;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: isMe ? const Color(0xFFE0F7F1) : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: isMe ? purple : const Color(0xFFB2DFDB)),
                ),
                child: Row(
                  children: [
                    Text(medal,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w900)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _playerName(entry.key),
                        style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: isMe ? purple : ink),
                      ),
                    ),
                    Text(
                      _l10n.kelimeIslemPoints(entry.value),
                      style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          color: purple,
                          fontSize: 16),
                    ),
                  ],
                ),
              );
            }),
          ),
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: purple,
                  padding: const EdgeInsets.symmetric(vertical: 14)),
              onPressed: () {
                Navigator.pop(dialogCtx);
                Navigator.pop(context);
              },
              child: Text(_l10n.kelimeIslemBackToMenu,
                  style: const TextStyle(fontWeight: FontWeight.w900)),
            ),
          ),
        ],
      ),
    );
  }
// ============================================================================
// BÖLÜM 3 SONU
// ============================================================================

// ============================================================================
// BÖLÜM 4: ARAYÜZ İSKELETİ (KELİME + TIKLAMALI İŞLEM + TUR SONU PUANLARI)
// ============================================================================
  @override
  Widget build(BuildContext context) {
    if (_incompatible) {
      return Scaffold(
        appBar: AppBar(title: Text(_l10n.kelimeIslemHeader)),
        body: Center(child: Text(_l10n.kelimeIslemRoomPackError)),
      );
    }
    if (_roomData == null || _arenaState.isEmpty) {
      return const Scaffold(
        backgroundColor: Color(0xFFF2FBF9),
        body: Center(child: CircularProgressIndicator(color: purple)),
      );
    }

    final int round = (_arenaState['round'] as num?)?.toInt() ?? 0;
    final String type = (_arenaState['type'] ?? 'word').toString();
    final String phase = (_arenaState['phase'] ?? 'playing').toString();
    final String exactWinner = (_arenaState['exactWinner'] ?? '').toString();
    final List<String> allPlayers =
    List<String>.from(_roomData?['oyuncular'] ?? []);
    final Map<String, dynamic> subs =
    Map<String, dynamic>.from(_arenaState['submissions'] ?? {});
    final Map<String, dynamic> scores =
    Map<String, dynamic>.from(_arenaState['scores'] ?? {});
    final sortedScores = scores.entries.toList()
      ..sort((a, b) => ((b.value as num?)?.toInt() ?? 0)
          .compareTo((a.value as num?)?.toInt() ?? 0));

    return Scaffold(
      backgroundColor: const Color(0xFFF2FBF9),
      appBar: AppBar(
        title: Text(
          '${type == 'word'
              ? _l10n.kelimeIslemWordRound
              : _l10n.kelimeIslemNumberRound} (${round + 1}/$totalRounds)',
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF00A884),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
              decoration: const BoxDecoration(
                color: Color(0xFF00695C),
                borderRadius:
                BorderRadius.vertical(bottom: Radius.circular(22)),
              ),
              child: Column(
                children: [
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      Text(
                        _l10n.kelimeIslemSubmittedCount(subs.length, sortedScores.length),
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          phase == 'playing'
                              ? '⏱ ${_ui.seconds(_remainingSeconds)}'
                              : _ui.roundOver,
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 13),
                        ),
                      ),
                      Text(
                        _l10n.kelimeIslemYourScore(scores[widget.oyuncuAdi] ?? 0),
                        style: const TextStyle(
                            color: Colors.amber,
                            fontWeight: FontWeight.w900,
                            fontSize: 14),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 30,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: sortedScores.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 6),
                      itemBuilder: (_, i) {
                        final e = sortedScores[i];
                        final done = subs.containsKey(e.key);
                        return Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: done
                                ? const Color(0xFF16A34A)
                                : Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${i + 1}. ${_playerName(e.key)}: ${e.value}${done ? ' ✓' : ''}',
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 12),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: phase == 'round_end'
                        ? _buildRoundEndCard(
                        round, type, exactWinner, allPlayers, subs, scores)
                        : _mySubmitted
                        ? _buildWaitingCard(
                        subs.length, sortedScores.length)
                        : (type == 'word'
                        ? _buildWordPlayCard()
                        : _buildMathPlayCard()),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWordPlayCard() {
    final List<String> letters =
    List<String>.from(_arenaState['letters'] ?? []);
    final bool hasJokerSelected =
    _selectedLetterIndices.any((i) => letters[i] == '★');

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFB2DFDB)),
      ),
      child: Column(
        children: [
          Text(
            _l10n.kelimeIslemWordGoal,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 15, fontWeight: FontWeight.w900, color: purple),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F8F5),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF80CBC4), width: 1.5),
            ),
            child: Text(
              _selectedLetterIndices.isEmpty
                  ? _l10n.kelimeIslemWordHint
                  : _buildCurrentWord(letters),
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: _selectedLetterIndices.isEmpty ? 14 : 24,
                  fontWeight: FontWeight.w900,
                  letterSpacing: _selectedLetterIndices.isEmpty ? 0 : 3,
                  color: ink),
            ),
          ),
          if (hasJokerSelected) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: 140,
              child: TextField(
                controller: _jokerCtrl,
                maxLength: 1,
                textAlign: TextAlign.center,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: _l10n.kelimeIslemJoker,
                  counterText: '',
                  isDense: true,
                  filled: true,
                  fillColor: const Color(0xFFFEF3C7),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          if (_statusMessage.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              _statusMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.redAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 13),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _isChecking
                      ? null
                      : () => setState(() {
                    _selectedLetterIndices.clear();
                    _statusMessage = '';
                  }),
                  child: Text(_l10n.kelimeIslemClear),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    minimumSize: const Size(0, 48),
                  ),
                  onPressed: _isChecking ? null : _submitWord,
                  child: Text(
                    _isChecking ? _l10n.kelimeIslemCheckingAnswer : _l10n.kelimeIslemConfirmWord,
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: List.generate(letters.length, (i) {
              final used = _selectedLetterIndices.contains(i);
              final isJoker = letters[i] == '★';
              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  setState(() {
                    if (used) {
                      _selectedLetterIndices.remove(i);
                    } else {
                      _selectedLetterIndices.add(i);
                    }
                  });
                },
                child: Container(
                  width: 56,
                  height: 60,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: used
                        ? Colors.grey.shade200
                        : (isJoker
                        ? const Color(0xFFFEF3C7)
                        : const Color(0xFFE0F7F1)),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: used
                          ? Colors.grey.shade400
                          : (isJoker ? Colors.amber : purple),
                      width: 1.8,
                    ),
                  ),
                  child: Text(
                    letters[i],
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      color: used
                          ? Colors.grey
                          : (isJoker ? Colors.orange.shade800 : purple),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildMathPlayCard() {
    final List<int> rawNumbers = List<int>.from(_arenaState['numbers'] ?? []);
    final int target = (_arenaState['targetNumber'] as num?)?.toInt() ?? 0;
    final int fark = (target - _bestReachedValue).abs();
    final int? savedDiff =
    _savedBestValue != null ? (target - _savedBestValue!).abs() : null;

    int bestOfAll = _bestReachedValue;
    if (_savedBestValue != null &&
        (target - _savedBestValue!).abs() < (target - bestOfAll).abs()) {
      bestOfAll = _savedBestValue!;
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFB2DFDB)),
      ),
      child: Column(
        children: [
          Text(_l10n.kelimeIslemNumberGoal, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_l10n.kelimeIslemTarget,
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Colors.grey)),
                  Text(
                    '$target',
                    style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        color: purple),
                  ),
                ],
              ),
              Flexible(child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0F7F1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _l10n.kelimeIslemBoardResult(_bestReachedValue, fark),
                      style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: ink,
                          fontSize: 12.5),
                    ),
                  ),
                  if (_savedBestValue != null) ...[
                    const SizedBox(height: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0F7F1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF00897B)),
                      ),
                      child: Text(
                        _l10n.kelimeIslemSavedResult(_savedBestValue!, savedDiff!),
                        style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF00695C),
                            fontSize: 12.5),
                      ),
                    ),
                  ],
                ],
              )),
            ],
          ),
          const SizedBox(height: 12),

          if (_mathSteps.isNotEmpty) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF2FBF9),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFB2DFDB)),
              ),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: _mathSteps
                    .map((s) => Chip(
                  visualDensity: VisualDensity.compact,
                  backgroundColor: Colors.white,
                  label: Text(s,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: ink,
                          fontSize: 12.5)),
                ))
                    .toList(),
              ),
            ),
            const SizedBox(height: 12),
          ],

          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF16A34A),
                minimumSize: const Size(0, 48),
              ),
              onPressed: _submitBestMathResult,
              child: Text(
                _l10n.kelimeIslemConfirmBestResult(bestOfAll),
                style:
                const TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5),
              ),
            ),
          ),
          const SizedBox(height: 12),

          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: _mathTiles.map((tile) {
              final bool isSelected = _selectedFirstTileId == tile.id;
              return InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _onTapMathTile(tile),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  width: 72,
                  height: 62,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? purple
                        : (tile.isDerived
                        ? const Color(0xFFFEF3C7)
                        : const Color(0xFFE0F7F1)),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected
                          ? purple
                          : (tile.isDerived
                          ? Colors.amber.shade700
                          : const Color(0xFF00897B)),
                      width: 2,
                    ),
                  ),
                  child: Text(
                    '${tile.value}',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      color: isSelected
                          ? Colors.white
                          : (tile.isDerived
                          ? Colors.orange.shade900
                          : const Color(0xFF00695C)),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 14),

          Wrap(
            alignment: WrapAlignment.center,
            runSpacing: 6,
            children: ['+', '-', '×', '÷'].map((op) {
              final bool active = _selectedOperator == op;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: SizedBox(
                  width: 56,
                  height: 50,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor:
                      active ? purple : const Color(0xFFE0F7F1),
                      foregroundColor: active ? Colors.white : purple,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: _selectedFirstTileId == null
                        ? null
                        : () => setState(() => _selectedOperator = op),
                    child: Text(op,
                        style: const TextStyle(
                            fontSize: 24, fontWeight: FontWeight.w900)),
                  ),
                ),
              );
            }).toList(),
          ),

          if (_statusMessage.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              _statusMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.redAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 12.5),
            ),
          ],

          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _mathHistory.isEmpty ? null : _undoMathStep,
                  icon: const Icon(Icons.undo_rounded, size: 18),
                  label: Text(_l10n.kelimeIslemUndo, style: const TextStyle(fontSize: 12.5)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF00695C),
                    side: const BorderSide(color: Color(0xFF00897B)),
                  ),
                  onPressed: _mathSteps.isEmpty
                      ? null
                      : () => _saveAndResetMathBoard(rawNumbers, target),
                  icon: const Icon(Icons.push_pin_rounded, size: 17),
                  label: Text(_l10n.kelimeIslemSaveAndReset,
                      style:
                      TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWaitingCard(int submittedCount, int totalCount) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFFE7F9EE),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFF86EFAC)),
      ),
      child: Column(
        children: [
          Text(
            _l10n.kelimeIslemAnswerSaved(_myLastGained),
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: Color(0xFF166534)),
          ),
          const SizedBox(height: 8),
          Text(
            _l10n.kelimeIslemWaitingForPlayers(submittedCount, totalCount),
            style: const TextStyle(
                fontWeight: FontWeight.w700, color: Color(0xFF4B5563)),
          ),
          const SizedBox(height: 12),
          const LinearProgressIndicator(color: Color(0xFF16A34A)),
        ],
      ),
    );
  }

  Widget _buildRoundEndCard(
      int round,
      String type,
      String exactWinner,
      List<String> allPlayers,
      Map<String, dynamic> subs,
      Map<String, dynamic> scores,
      ) {
    final String solutionHint = (_arenaState['solutionHint'] ?? '').toString();
    final List<String> rawLetters =
    List<String>.from(_arenaState['letters'] ?? []);

    final List<String> siralanmisOyuncular = List<String>.from(allPlayers)
      ..sort((a, b) => ((scores[b] as num?)?.toInt() ?? 0)
          .compareTo((scores[a] as num?)?.toInt() ?? 0));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFB2DFDB)),
      ),
      child: Column(
        children: [
          Text(
            exactWinner.isNotEmpty
                ? _l10n.kelimeIslemExactWinner(_playerName(exactWinner))
                : _l10n.kelimeIslemRoundResultsNumbered(round + 1),
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 19, fontWeight: FontWeight.w900, color: purple),
          ),

          if (type == 'math' && solutionHint.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              _l10n.kelimeIslemExampleSolution(solutionHint),
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF00695C)),
            ),
          ],

          if (type == 'word' && rawLetters.isNotEmpty) ...[
            const SizedBox(height: 10),
            FutureBuilder<List<String>>(
              future: _wordSolutions ??= widget.dictionary.solutions(rawLetters),
              builder: (context, snapshot) {
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const SizedBox.shrink();
                }
                final ornekKelimeler = snapshot.data!;
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0F7F1),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF80CBC4)),
                  ),
                  child: Column(
                    children: [
                      Text(
                        _l10n.kelimeIslemLongestWords,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: purple,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        alignment: WrapAlignment.center,
                        children: ornekKelimeler.map((kelime) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border:
                              Border.all(color: const Color(0xFF80CBC4)),
                            ),
                            child: Text(
                              '$kelime (${kelime.length})',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: ink,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],

          const SizedBox(height: 14),
          ...List.generate(siralanmisOyuncular.length, (i) {
            final String oyuncu = siralanmisOyuncular[i];
            final Map? subInfo = subs[oyuncu] as Map?;
            final int turPuani = (subInfo?['gained'] as num?)?.toInt() ?? 0;
            final int toplamPuan = (scores[oyuncu] as num?)?.toInt() ?? 0;
            final String cevap = subInfo != null
                ? (subInfo['answer'] ?? '').toString()
                : _l10n.kelimeIslemNoAnswer;
            final bool benimSatirim = oyuncu == widget.oyuncuAdi;

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: benimSatirim
                    ? const Color(0xFFE0F7F1)
                    : const Color(0xFFF2FBF9),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: benimSatirim ? purple : const Color(0xFFD1F2EB)),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 15,
                    backgroundColor: purple,
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w900),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _playerName(oyuncu),
                          style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 14.5,
                              color: ink),
                        ),
                        Text(
                          cevap,
                          style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade700,
                              fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _l10n.kelimeIslemGainedPoints(turPuani),
                        style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF16A34A),
                            fontSize: 13),
                      ),
                      Text(
                        _l10n.kelimeIslemTotalScore(toplamPuan),
                        style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: purple,
                            fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 14),
          if (_isHost)
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: purple,
                    padding: const EdgeInsets.symmetric(vertical: 14)),
                onPressed: _isAdvancing ? null : _nextRound,
                child: Text(
                  round + 1 >= totalRounds
                      ? _ui.finalResults
                      : _l10n.kelimeIslemNextRound,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            )
          else
            Text(
              _l10n.kelimeIslemWaitingForNextRound,
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Color(0xFF4A7C7E), fontWeight: FontWeight.bold),
            ),
        ],
      ),
    );
  }
}
// ============================================================================
// DOSYA SONU
// ============================================================================
