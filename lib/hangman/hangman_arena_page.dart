// ============================================================================
// BÖLÜM 1: KÜTÜPHANELER VE SINIF TANIMLAMASI (10 KİŞİLİK ARENA MODU)
// ============================================================================
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../widgets/game_ui_text.dart';
import '../services/play_time_ad_gate.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../database/database_manifest.dart';
import 'hangman_dictionary.dart';
import 'hangman_keyboard.dart';
import 'hangman_painter.dart';
import 'hangman_text.dart';
import 'hangman_word_service.dart';
import '../database_helper.dart';
import '../services/multiplayer_rooms.dart';
import '../services/room_presence.dart';

class HangmanArenaPage extends StatefulWidget {
  final String odaKodu;
  final String oyuncuAdi;
  final bool isHost;
  final HangmanDictionary? dictionary;
  final DatabaseLanguage language;

  const HangmanArenaPage({
    super.key,
    required this.odaKodu,
    required this.oyuncuAdi,
    required this.isHost,
    this.dictionary,
    this.language = DatabaseLanguage.tr,
  });

  @override
  State<HangmanArenaPage> createState() => _HangmanArenaPageState();
}
// ============================================================================
// BÖLÜM 1 SONU
// ============================================================================

// ============================================================================
// BÖLÜM 2: OYUN DURUMU VE GERÇEK ZAMANLI FİRESTORE SENKRONİZASYONU
// ============================================================================
class _HangmanArenaPageState extends State<HangmanArenaPage> {
  DatabaseLanguage get _gameLanguage =>
      widget.dictionary?.options.language ?? widget.language;
  GameUiText get _ui => GameUiText(_gameLanguage);

  static const int maxMistakes = 6;
  static const int totalRounds = 5;
  static const int roundDurationSeconds = 90;
  static const Color purple = Color(0xFF6D28D9);
  static const Color ink = Color(0xFF332454);

  late DocumentReference<Map<String, dynamic>> _roomRef;
  late RoomPresence _presence;
  late bool _isHost;
  bool _removed = false;
  bool _initializing = false;
  bool _roomBlocked = false;
  bool _roundLoadFailed = false;
  String? _matchId;
  StreamSubscription? _roomSub;

  Map<String, dynamic>? _roomData;
  Map<String, dynamic> _arenaState = {};

  // Oyuncunun kendi ekranındaki bireysel tahmin durumu
  int _activeRoundIndex = -1;
  final Set<String> _myGuessed = {};
  int _myMistakes = 0;
  bool _myEliminatedThisRound = false;

  int _remainingSeconds = roundDurationSeconds;
  Timer? _roundTimer;
  int? _lastEndTime;
  bool _isAdvancing = false;
  bool _isGameOverShown = false;

  HangmanText get _text => HangmanText(_gameLanguage.name);

  bool _roomAllowsPlay(Map<String, dynamic> data) {
    final active = MultiplayerRooms.activePlayers(data);
    return data['oyunTuru'] == HangmanRoomConfig.gameType &&
        data['durum'] == 'BASLADI' &&
        (_matchId == null ||
            (data['macId'] ?? widget.odaKodu).toString() == _matchId) &&
        active.contains(widget.oyuncuAdi) &&
        HangmanRoomConfig.allowsPlay(data, widget.dictionary?.config, active);
  }

  Future<HangmanWord> _pickRoundWord() async {
    final dictionary = widget.dictionary;
    if (dictionary != null) return (await dictionary.pick()).single;
    final words = await HangmanWordService.getWordsForLanguage(widget.language.name, count: 1);
    return words.single;
  }

  @override
  void initState() {
    super.initState();
    _roomRef = FirebaseFirestore.instance.collection('odalar').doc(widget.odaKodu);
    _presence = RoomPresence(_roomRef, widget.oyuncuAdi);
    _isHost = widget.isHost;
    _initArenaIfHost();
    _listenRoom();
  }

  Future<void> _initArenaIfHost() async {
    if (!_isHost || _initializing || _roomBlocked) return;
    _initializing = true;
    if (_roundLoadFailed) setState(() => _roundLoadFailed = false);
    try {
      final snap = await _roomRef.get();
      final data = snap.data();
      if (data == null || !_roomAllowsPlay(data) || data['arenaState'] != null) return;
      _matchId ??= (data['macId'] ?? widget.odaKodu).toString();

      final List<String> players = MultiplayerRooms.activePlayers(data);
      final Map<String, int> initialScores = {for (final p in players) p: 0};
      final firstWord = await _pickRoundWord();
      if (!mounted) return;

      await MultiplayerRooms.initializeGame(_roomRef, widget.oyuncuAdi, 'arenaState', {
          'round': 0,
          'phase': 'playing', // 'playing' | 'round_end' | 'game_over'
          'word': firstWord.word,
          'category': firstWord.category,
          'clue': firstWord.clue,
          'scores': initialScores,
          'roundWinner': '',
          'winnerPoints': 0,
          'eliminatedPlayers': <String>[],
          'roundEndTime': _presence.now
              .add(const Duration(seconds: roundDurationSeconds))
              .millisecondsSinceEpoch,
        }, canUpdate: _roomAllowsPlay);
    } catch (e) {
      debugPrint('Oda oyunu başlatılamadı: $e');
      if (mounted) setState(() => _roundLoadFailed = true);
    } finally {
      _initializing = false;
    }
  }

  void _listenRoom() {
    _roomSub = _roomRef.snapshots(includeMetadataChanges: true).listen((snapshot) {
      if (!snapshot.exists || !mounted) return;
      final data = snapshot.data()!;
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
      if (!_roomAllowsPlay(data)) {
        if (!snapshot.metadata.isFromCache && !_roomBlocked) {
          _roundTimer?.cancel();
          _lastEndTime = null;
          setState(() => _roomBlocked = true);
        }
        return;
      }
      if (_roomBlocked) setState(() => _roomBlocked = false);
      _matchId = data['macId']?.toString() ?? widget.odaKodu;
      _isHost = data['kurucu'] == widget.oyuncuAdi;
      final state = Map<String, dynamic>.from(data['arenaState'] ?? {});
      if (state.isEmpty) {
        if (_isHost && !_roundLoadFailed) _initArenaIfHost();
        return;
      }

      final int round = (state['round'] as num?)?.toInt() ?? 0;
      if (round != _activeRoundIndex) {
        _activeRoundIndex = round;
        _myGuessed.clear();
        _myMistakes = 0;
        _myEliminatedThisRound = false;
      }

      setState(() {
        _roomData = data;
        _arenaState = state;
      });

      final String phase = (state['phase'] ?? 'playing').toString();
      final int endTime = (state['roundEndTime'] as num?)?.toInt() ?? 0;
      if (_isHost && phase == 'playing' && endTime > 0 &&
          endTime <= _presence.now.millisecondsSinceEpoch) {
        _closeRoundWithoutWinner();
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

        // Kurucu kontrolü: Odadaki herkes 6 hakkını doldurup elendiyse turu kapat
        if (_isHost && !_isAdvancing) {
          final List<String> players = MultiplayerRooms.activePlayers(data);
          final List<String> eliminated = List<String>.from(state['eliminatedPlayers'] ?? []);
          if (players.isNotEmpty && players.every(eliminated.contains)) {
            _closeRoundWithoutWinner();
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
      _remainingSeconds = ((endTimeMs - _presence.now.millisecondsSinceEpoch) / 1000)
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
        if (_isHost && (_arenaState['phase'] == 'playing')) {
          _closeRoundWithoutWinner();
        }
      }
    });
  }

  @override
  void dispose() {
    _roundTimer?.cancel();
    _roomSub?.cancel();
    _presence.dispose();
    super.dispose();
  }
// ============================================================================
// BÖLÜM 2 SONU
// ============================================================================

// ============================================================================
// BÖLÜM 3: BİREYSEL TAHMİN, İLK BİLENİN TURU BİTİRMESİ VE ELENME DURUMU
// ============================================================================
  void _onGuessLetter(String letter) {
    if (_roomBlocked || _myEliminatedThisRound || _arenaState['phase'] != 'playing') return;
    if (_myGuessed.contains(letter)) return;

    final String targetWord = (_arenaState['word'] ?? '').toString();
    if (targetWord.isEmpty) return;

    setState(() {
      _myGuessed.add(letter);
      if (!targetWord.contains(letter)) {
        _myMistakes++;
      }
    });

    final bool allSolved = targetWord.split('').every(_myGuessed.contains);
    if (allSolved) {
      _claimRoundWin();
    } else if (_myMistakes >= maxMistakes) {
      _markPlayerEliminated();
    }
  }

  // Kelimeyi ilk doğru bilen oyuncu turu anında herkes için bitirir
  Future<void> _claimRoundWin() async {
    final expectedRound = _arenaState['round'];
    final String targetWord = (_arenaState['word'] ?? '').toString();
    final int speedBonus = (_remainingSeconds / 2).round(); // Kalan süreye göre hız bonusu
    final int lifeBonus = max(0, maxMistakes - _myMistakes) * 5;
    final int totalGained = (targetWord.length * 10) + 40 + speedBonus + lifeBonus;

    await FirebaseFirestore.instance.runTransaction((tx) async {
      final snap = await tx.get(_roomRef);
      final data = snap.data() ?? {};
      if (!_roomAllowsPlay(data)) return;
      final state = Map<String, dynamic>.from(data['arenaState'] ?? {});

      // Başkası saliseler önce bildiyse ikinci kez yazma
      if (state['phase'] != 'playing' || state['round'] != expectedRound ||
          state['word'] != targetWord ||
          (state['roundEndTime'] as num? ?? 0) < _presence.now.millisecondsSinceEpoch ||
          !MultiplayerRooms.activePlayers(data).contains(widget.oyuncuAdi)) return;

      final Map<String, dynamic> scores = Map<String, dynamic>.from(state['scores'] ?? {});
      final int oldScore = (scores[widget.oyuncuAdi] as num?)?.toInt() ?? 0;
      scores[widget.oyuncuAdi] = oldScore + totalGained;

      tx.update(_roomRef, {
        'arenaState.phase': 'round_end',
        'arenaState.roundWinner': widget.oyuncuAdi,
        'arenaState.winnerPoints': totalGained,
        'arenaState.scores': scores,
      });
    });
  }

  // 6 hata hakkı dolan oyuncu o tur için elenir ve bekleme ekranına geçer
  Future<void> _markPlayerEliminated() async {
    if (_myEliminatedThisRound) return;
    final round = _arenaState['round'];
    setState(() => _myEliminatedThisRound = true);

    await FirebaseFirestore.instance.runTransaction((tx) async {
      final data = (await tx.get(_roomRef)).data() ?? {};
      final state = data['arenaState'] as Map?;
      if (!_roomAllowsPlay(data) ||
          state?['round'] != round || state?['phase'] != 'playing') return;
      tx.update(_roomRef, {
        'arenaState.eliminatedPlayers': FieldValue.arrayUnion([widget.oyuncuAdi]),
      });
    });
  }

  Future<void> _closeRoundWithoutWinner() async {
    if (!_isHost || _isAdvancing) return;
    _isAdvancing = true;
    try {
      await MultiplayerRooms.updateGamePhase(
        _roomRef,
        host: widget.oyuncuAdi,
        stateField: 'arenaState',
        round: _arenaState['round'],
        phase: 'playing',
        canUpdate: _roomAllowsPlay,
        changes: {
          'arenaState.phase': 'round_end',
          'arenaState.roundWinner': '',
          'arenaState.winnerPoints': 0,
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
          canUpdate: _roomAllowsPlay,
          changes: changes,
        );
      }

      final int currentRound = (_arenaState['round'] as num?)?.toInt() ?? 0;
      final int nextRound = currentRound + 1;

      if (nextRound >= totalRounds) {
        await advance({'arenaState.phase': 'game_over'});
        return;
      }

      final nextWord = await _pickRoundWord();
      if (!mounted) return;

      await advance({
        'arenaState.round': nextRound,
        'arenaState.phase': 'playing',
        'arenaState.word': nextWord.word,
        'arenaState.category': nextWord.category,
        'arenaState.clue': nextWord.clue,
        'arenaState.roundWinner': '',
        'arenaState.winnerPoints': 0,
        'arenaState.eliminatedPlayers': <String>[],
        'arenaState.roundEndTime': _presence.now
            .add(const Duration(seconds: roundDurationSeconds))
            .millisecondsSinceEpoch,
      });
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

    final Map<String, dynamic> scores = Map<String, dynamic>.from(_arenaState['scores'] ?? {});
    final sorted = scores.entries.toList()
      ..sort((a, b) => ((b.value as num?)?.toInt() ?? 0).compareTo((a.value as num?)?.toInt() ?? 0));

    final int myScore = (scores[widget.oyuncuAdi] as num?)?.toInt() ?? 0;
    final bool iAmFirst = sorted.isNotEmpty && sorted.first.key == widget.oyuncuAdi && myScore > 0;

    try {
      await DatabaseHelper.instance.saveHangmanScore(
        oyuncuAdi: widget.oyuncuAdi,
        macId: 'arena_${_matchId ?? widget.odaKodu}',
        puan: myScore,
        isPvp: true,
        kazandi: iAmFirst ? true : null,
        language: widget.dictionary?.options.language,
      );
    } catch (_) {}

    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: const Color(0xFFFAF9FF),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          _text('🏆 ARENA FİNAL SIRALAMASI', '🏆 FINAL ARENA STANDINGS',
              '🏆 ARENA-ENDSTAND', '🏆 CLASIFICACIÓN FINAL'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w900, color: ink, fontSize: 20),
        ),
        content: SizedBox(
          width: 340,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(sorted.length, (i) {
              final entry = sorted[i];
              final medal = i == 0 ? '🥇' : (i == 1 ? '🥈' : (i == 2 ? '🥉' : '${i + 1}.'));
              final isMe = entry.key == widget.oyuncuAdi;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: isMe ? const Color(0xFFF3E8FF) : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: isMe ? purple : const Color(0xFFE5D7FF)),
                ),
                child: Row(
                  children: [
                    Text(medal, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        entry.key,
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: isMe ? purple : ink,
                        ),
                      ),
                    ),
                    Text(
                      '${entry.value} ${_ui.points}',
                      style: const TextStyle(fontWeight: FontWeight.w900, color: purple, fontSize: 16),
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
              style: FilledButton.styleFrom(backgroundColor: purple, padding: const EdgeInsets.symmetric(vertical: 14)),
              onPressed: () {
                Navigator.pop(dialogCtx);
                Navigator.pop(context);
              },
              child: Text(_text('Menüye Dön', 'Back to menu', 'Zum Menü', 'Volver al menú'),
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
// BÖLÜM 4: ARAYÜZ BİLEŞENLERİ (TEK SATIR HARF KUTULARI + CANLI SIRALAMA)
// ============================================================================
  Widget _wordTiles(String word, bool revealAll, double width) {
    final chars = word.split('');
    final int count = max(1, chars.length);
    const double spacing = 4.0;
    final double available = max(180.0, width - 32.0);
    final double tileWidth = ((available - (count - 1) * spacing) / count).clamp(20.0, 42.0);

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(chars.length, (i) {
          final String c = chars[i];
          final bool shown = _myGuessed.contains(c) || revealAll;
          return Container(
            margin: EdgeInsets.only(right: i == chars.length - 1 ? 0 : spacing),
            width: tileWidth,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: shown ? const Color(0xFFF1EAFE) : const Color(0xFFF7F3FF),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(
                color: shown ? const Color(0xFFBBA3F6) : const Color(0xFFE6D9FB),
                width: 1.5,
              ),
            ),
            child: Text(
              shown ? c : '',
              style: TextStyle(
                fontSize: tileWidth < 28 ? 14 : 19,
                fontWeight: FontWeight.w900,
                color: ink,
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _keyboard(String targetWord) => HangmanKeyboard(
    letters: HangmanOptions.keyboard(
        _gameLanguage,
        classic: widget.dictionary == null),
    borderColor: const Color(0xFFF0E8FC),
    buildKey: (letter, fontSize) {
      final used = _myGuessed.contains(letter);
      final correct = targetWord.contains(letter);
      return Material(
        color: used ? (correct ? const Color(0xFFDCFCE7) : const Color(0xFFF0ECF5)) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: used ? null : () => _onGuessLetter(letter),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: used
                    ? (correct ? const Color(0xFF86D9A1) : const Color(0xFFE5DFEC))
                    : const Color(0xFFD7C3FA),
                width: 1.5,
              ),
            ),
            child: Text(
              letter,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w900,
                color: used
                    ? (correct ? const Color(0xFF15803D) : const Color(0xFFA8A0B1))
                    : purple,
              ),
            ),
          ),
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    if (_roomBlocked || (_isHost && _roundLoadFailed)) {
      return Scaffold(
        appBar: AppBar(title: const Text('Arena')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_roomBlocked
                  ? _text('Oda ile kelime paketi veya oyun ayarları uyuşmuyor.',
                      'The room requires matching package and game settings.',
                      'Für diesen Raum sind passende Paket- und Spieleinstellungen erforderlich.',
                      'La sala requiere el mismo paquete y los mismos ajustes.')
                  : _text.packageError,
                  textAlign: TextAlign.center),
              if (!_roomBlocked)
                TextButton(onPressed: _initArenaIfHost, child: Text(_text.retry)),
            ],
          ),
        ),
      );
    }
    if (_roomData == null || _arenaState.isEmpty) {
      return const Scaffold(
        backgroundColor: Color(0xFFF9F6FF),
        body: Center(child: CircularProgressIndicator(color: purple)),
      );
    }

    final int round = (_arenaState['round'] as num?)?.toInt() ?? 0;
    final String phase = (_arenaState['phase'] ?? 'playing').toString();
    final String targetWord = (_arenaState['word'] ?? '').toString();
    final String? category = _arenaState['category'] as String?;
    final String? clue = _arenaState['clue'] as String?;
    final String roundWinner = (_arenaState['roundWinner'] ?? '').toString();
    final int winnerPoints = (_arenaState['winnerPoints'] as num?)?.toInt() ?? 0;
    final List<String> eliminated = List<String>.from(_arenaState['eliminatedPlayers'] ?? []);

    final Map<String, dynamic> scores = Map<String, dynamic>.from(_arenaState['scores'] ?? {});
    final sortedScores = scores.entries.toList()
      ..sort((a, b) => ((b.value as num?)?.toInt() ?? 0).compareTo((a.value as num?)?.toInt() ?? 0));

    final int activePlayersCount = max(0, sortedScores.length - eliminated.length);

    return Scaffold(
      backgroundColor: const Color(0xFFF9F6FF),
      appBar: AppBar(
        toolbarHeight: 50,
        title: Text(
          '${_text('ÇOKLU ARENA', 'MULTIPLAYER ARENA', 'MEHRSPIELER-ARENA', 'ARENA MULTIJUGADOR')} (${round + 1}/$totalRounds)',
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF7B2FCB),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Üst Canlı Liderlik Şeridi
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 8),
              decoration: const BoxDecoration(
                color: Color(0xFF6A1B9A),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${_text('Yarışan', 'Playing', 'Im Spiel', 'En juego')}: $activePlayersCount/${sortedScores.length}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          phase == 'playing' ? '⏱ ${_remainingSeconds}s'
                              : _text('Tur Bitti', 'Round over', 'Runde beendet', 'Ronda terminada'),
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          '${_text('Puanın', 'Your score', 'Deine Punkte', 'Tu puntuación')}: ${scores[widget.oyuncuAdi] ?? 0}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.w900, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: 24,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: sortedScores.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 6),
                      itemBuilder: (_, i) {
                        final e = sortedScores[i];
                        final isEliminated = eliminated.contains(e.key);
                        final isWinner = roundWinner == e.key;
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: isWinner
                                ? const Color(0xFF16A34A)
                                : (isEliminated
                                ? Colors.redAccent.withValues(alpha: 0.45)
                                : Colors.white.withValues(alpha: 0.15)),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${i + 1}. ${e.key}: ${e.value}${isWinner ? ' 🏆' : (isEliminated ? ' ✕' : '')}',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),

            Flexible(
              child: LayoutBuilder(builder: (context, viewport) => SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 3),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 580),
                    child: LayoutBuilder(
                      builder: (context, constraints) => Column(
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(color: const Color(0xFFF0E8FC)),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  _text.hint(category, clue),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: purple),
                                ),
                                const SizedBox(height: 5),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: Container(
                                    width: double.infinity,
                                    height: (viewport.maxHeight - 116).clamp(24.0, 155.0),
                                    color: const Color(0xFFF7F1FF),
                                    child: CustomPaint(
                                      painter: HangmanPainter(mistakes: _myMistakes),
                                      child: const SizedBox.expand(),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                _wordTiles(targetWord, phase == 'round_end', constraints.maxWidth),
                              ],
                            ),
                          ),
                          if (phase == 'round_end' || _myEliminatedThisRound)
                            const SizedBox(height: 10),
                          if (phase == 'round_end')
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: roundWinner.isNotEmpty
                                    ? const Color(0xFFE7F9EE)
                                    : const Color(0xFFFFE8ED),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: roundWinner.isNotEmpty
                                      ? const Color(0xFF86EFAC)
                                      : const Color(0xFFFDA4AF),
                                ),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    roundWinner.isNotEmpty
                                        ? _text('🏆 $roundWinner Kelimeyi Bildi! (+$winnerPoints Puan)',
                                            '🏆 $roundWinner guessed the word! (+$winnerPoints points)',
                                            '🏆 $roundWinner hat das Wort erraten! (+$winnerPoints Punkte)',
                                            '🏆 ¡$roundWinner adivinó la palabra! (+$winnerPoints puntos)')
                                        : _text('⏱ Süre Doldu veya Herkes Elendi!',
                                            '⏱ Time is up or everyone was eliminated!',
                                            '⏱ Zeit abgelaufen oder alle ausgeschieden!',
                                            '⏱ Se agotó el tiempo o todos fueron eliminados.'),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w900,
                                      color: roundWinner.isNotEmpty
                                          ? const Color(0xFF166534)
                                          : const Color(0xFFBE123C),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${_text('Gizli Kelime', 'Secret word', 'Lösungswort', 'Palabra secreta')}: $targetWord',
                                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: ink),
                                  ),
                                  const SizedBox(height: 12),
                                  if (_isHost)
                                    SizedBox(
                                      width: double.infinity,
                                      child: FilledButton(
                                        style: FilledButton.styleFrom(
                                          backgroundColor: purple,
                                          padding: const EdgeInsets.symmetric(vertical: 14),
                                        ),
                                        onPressed: _isAdvancing ? null : _nextRound,
                                        child: Text(
                                          round + 1 >= totalRounds
                                              ? _text('Final Sonuçlarını Göster', 'Show final results', 'Endstand anzeigen', 'Ver resultados finales')
                                              : _text('Sonraki Tura Geç', 'Next round', 'Nächste Runde', 'Siguiente ronda'),
                                          style: const TextStyle(fontWeight: FontWeight.w900),
                                        ),
                                      ),
                                    )
                                  else
                                    Text(
                                      _text('Oda kurucusunun sonraki turu başlatması bekleniyor...',
                                          'Waiting for the host to start the next round.',
                                          'Warten auf die nächste Runde.',
                                          'Esperando a que el anfitrión inicie la siguiente ronda.'),
                                      style: const TextStyle(color: Color(0xFF77688E), fontWeight: FontWeight.bold),
                                    ),
                                ],
                              ),
                            )
                          else if (_myEliminatedThisRound)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFE8ED),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: const Color(0xFFFDA4AF)),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    _text('❌ 6 Hata Hakkın Doldu — Bu Tur Elendin!',
                                        '❌ Six wrong guesses. You are out this round.',
                                        '❌ Sechs Fehlversuche. Du bist ausgeschieden.',
                                        '❌ Seis fallos. Has quedado fuera de esta ronda.'),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                      color: Color(0xFFBE123C),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    _text('Kalan $activePlayersCount yarışmacının kelimeyi bulması bekleniyor...',
                                        'Waiting for the remaining $activePlayersCount players.',
                                        'Warten auf die übrigen $activePlayersCount Mitspieler.',
                                        'Esperando a los $activePlayersCount jugadores restantes.'),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF77688E),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  const LinearProgressIndicator(color: Color(0xFFBE123C)),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              )),
            ),
            if (phase == 'playing' && !_myEliminatedThisRound)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 7),
                child: _keyboard(targetWord),
              ),
          ],
        ),
      ),
    );
  }
}
// ============================================================================
// DOSYA SONU
// ============================================================================
