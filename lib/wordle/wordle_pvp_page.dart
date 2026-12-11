// ============================================================================
// BÖLÜM 1: KÜTÜPHANELER VE 2–10 KİŞİLİK WORDLE ARENA SAYFASI
// ============================================================================
import 'dart:async';
import 'package:flutter/material.dart';
import '../widgets/game_letter_keyboard.dart';
import '../services/play_time_ad_gate.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'wordle_board.dart';
import 'wordle_dictionary.dart';
import 'wordle_engine.dart';
import 'wordle_options.dart';
import 'wordle_podium_view.dart';
import 'wordle_text.dart';
import '../services/game_leaderboard.dart';
import '../services/multiplayer_rooms.dart';
import '../services/room_presence.dart';
import '../services/multiplayer_scores.dart';

class WordlePvpPage extends StatefulWidget {
  final String odaKodu;
  final String oyuncuAdi;
  final String rakipAdi;
  final bool isHost;
  final WordleDictionary dictionary;

  const WordlePvpPage({
    super.key,
    required this.odaKodu,
    required this.oyuncuAdi,
    this.rakipAdi = '',
    required this.isHost,
    this.dictionary = const WordleDictionary.legacy(),
  });

  @override
  State<WordlePvpPage> createState() => _WordlePvpPageState();
}

// ============================================================================
// BÖLÜM 2: FİRESTORE SENKRONİZASYONU VE İLK BİLEN KAZANIR MANTIĞI
// ============================================================================
class _WordlePvpPageState extends State<WordlePvpPage> {
  static const int toplamTur = 5;
  static const Color green = Color(0xFF2E7D32);
  static const Color darkGreen = Color(0xFF1B5E20);
  static const Color yellow = Color(0xFFD97706);
  static const Color grey = Color(0xFF6B7280);
  static const Color ink = Color(0xFF1F2937);

  late DocumentReference<Map<String, dynamic>> _roomRef;
  late RoomPresence _presence;
  late bool _isHost;
  bool _removed = false;
  bool _initializing = false;
  bool _roomBlocked = false;
  bool _roundLoadFailed = false;
  String? _matchId;
  final _kaydedilenMaclar = <int>{};
  StreamSubscription? _roomSub;

  List<String> _tumOyuncular = [];
  Map<String, dynamic> _ws = {};
  int _aktifMacNo = -1;

  String _aktifTahmin = '';
  String _bilgiMesaji = '';
  bool _kontrolEdiliyor = false;

  final List<String> _benimTahminlerim = [];
  final List<List<HarfDurumu>> _benimDurumlarim = [];
  final Map<String, HarfDurumu> _klavyeDurumlari = {};

  int get _wordLength => widget.dictionary.options.length;
  int get _totalRounds => (_ws['totalRounds'] as num?)?.toInt() ?? toplamTur;
  int get _currentRound =>
      ((_ws['matchNo'] as num?)?.toInt() ?? 1).clamp(1, _totalRounds);
  WordleText get _text => WordleText(widget.dictionary.options.language.name);

  Map<String, int> _intMap(Object? raw) {
    if (raw is! Map) return {};
    return {
      for (final entry in raw.entries)
        entry.key.toString(): (entry.value as num?)?.toInt() ?? 0,
    };
  }

  bool _roomAllowsPlay(Map<String, dynamic> data) =>
      data['oyunTuru'] == WordleRoomConfig.gameType && data['durum'] == 'BASLADI' &&
      (_matchId == null || (data['macId'] ?? widget.odaKodu).toString() == _matchId) &&
      WordleRoomConfig.allowsPlay(data, widget.dictionary.config, MultiplayerRooms.activePlayers(data));

  bool get _benHaklarimiBitirdim =>
      _benimDurumlarim.any((s) => s.every((d) => d == HarfDurumu.dogruYer)) ||
          _benimTahminlerim.length >= WordleEngine.maksimumHak;

  @override
  void initState() {
    super.initState();
    _roomRef = FirebaseFirestore.instance.collection('odalar').doc(widget.odaKodu);
    _presence = RoomPresence(_roomRef, widget.oyuncuAdi);
    _isHost = widget.isHost;
    _odayiDinle();
  }

  @override
  void dispose() {
    _roomSub?.cancel();
    _presence.dispose();
    super.dispose();
  }

  Future<void> _yeniMacHazirla(int macNo) async {
    if (!_isHost || _initializing || _roomBlocked || macNo > toplamTur) return;
    _initializing = true;
    if (_roundLoadFailed) setState(() => _roundLoadFailed = false);
    try {
      final gizliKelime = await widget.dictionary.pick();
      if (!mounted) return;
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final latest = (await tx.get(_roomRef)).data();
        if (latest == null || !_roomAllowsPlay(latest) || latest['kurucu'] != widget.oyuncuAdi) return;
        final state = latest['wordleState'] as Map?;
        if (macNo == 1
            ? state != null
            : state?['phase'] != 'round_over' || state?['matchNo'] != macNo - 1) {
          return;
        }
        final active = MultiplayerRooms.activePlayers(latest);
        final prevScores = _intMap(state?['totalScores']);
        final prevWins = _intMap(state?['winsCount']);
        final prevHistory = List<Map<String, dynamic>>.from(
          (state?['roundHistory'] as List? ?? const [])
              .whereType<Map>()
              .map((m) => Map<String, dynamic>.from(m)),
        );
        tx.update(_roomRef, {'wordleState': {
          'matchNo': macNo,
          'totalRounds': toplamTur,
          'secretWord': gizliKelime,
          'phase': 'playing',
          'winner': '',
          'winnerScore': 0,
          'totalScores': {
            for (final player in active) player: prevScores[player] ?? 0,
            ...prevScores,
          },
          'winsCount': {
            for (final player in active) player: prevWins[player] ?? 0,
            ...prevWins,
          },
          'roundHistory': prevHistory,
          'progress': {
            for (final player in active)
              player: {'patterns': <String>[], 'done': false, 'solved': false, 'score': 0},
          },
        }});
      });
    } catch (e) {
      debugPrint('Kelime Bul maçı başlatılamadı: $e');
      if (mounted) {
        setState(() {
          _roundLoadFailed = true;
          _bilgiMesaji = _text.packageError;
        });
      }
    } finally {
      _initializing = false;
    }
  }

  void _odayiDinle() {
    _roomSub = _roomRef.snapshots().listen((snap) {
      if (!snap.exists || !mounted) return;
      final data = snap.data()!;
      final active = MultiplayerRooms.activePlayers(data);
      _presence.updateParticipants(active);
      if (!active.contains(widget.oyuncuAdi)) {
        if (!_removed) {
          _removed = true;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(_text('Bağlantı zaman aşımı nedeniyle odadan ayrıldın.',
                'You left the room after a connection timeout.', 'Du hast den Raum wegen einer Zeitüberschreitung verlassen.',
                'Saliste de la sala porque se agotó el tiempo de conexión.'))),
          );
          Navigator.of(context).maybePop();
        }
        return;
      }
      if (!_roomAllowsPlay(data)) {
        if (!_roomBlocked) setState(() => _roomBlocked = true);
        return;
      }
      if (_roomBlocked) setState(() => _roomBlocked = false);
      _matchId = data['macId']?.toString() ?? widget.odaKodu;
      _isHost = data['kurucu'] == widget.oyuncuAdi;
      final ws = Map<String, dynamic>.from(data['wordleState'] ?? {});
      if (ws.isEmpty) {
        if (_isHost && !_roundLoadFailed) _yeniMacHazirla(1);
        return;
      }

      final oyuncular = MultiplayerRooms.activePlayers(data);
      final int macNo = (ws['matchNo'] as num?)?.toInt() ?? 1;

      if (macNo != _aktifMacNo) {
        _aktifMacNo = macNo;
        _aktifTahmin = '';
        _kontrolEdiliyor = false;
        _bilgiMesaji = '';
        _benimTahminlerim.clear();
        _benimDurumlarim.clear();
        _klavyeDurumlari.clear();
      }

      final progress = Map<String, dynamic>.from(ws['progress'] ?? {});
      final mine = progress[widget.oyuncuAdi] as Map?;
      final patterns = List<String>.from(mine?['patterns'] ?? []);
      setState(() {
        for (var i = _benimDurumlarim.length; i < patterns.length; i++) {
          _benimTahminlerim.add(' ' * _wordLength);
          _benimDurumlarim.add(WordleEngine.deseniDurumlaraCevir(patterns[i]));
        }
        _tumOyuncular = oyuncular;
        _ws = ws;
      });

      if ((ws['phase'] == 'round_over' || ws['phase'] == 'finished') &&
          ws['winner'] == widget.oyuncuAdi) {
        _kazananinPuaniniKaydet(macNo, (ws['winnerScore'] as num?)?.toInt() ?? 0);
      }

      // Herkes 6 hakkını bitirdi ama kimse bilemediyse oyunu sonlandır
      if (_isHost && ws['phase'] == 'playing') {
        final bool herkesBitti = oyuncular.isNotEmpty &&
            oyuncular.every((p) => (progress[p] as Map?)?['done'] == true);
        if (herkesBitti) {
          _kazananOlmadanKapat(macNo);
        }
      }
    });
  }

  Future<void> _kazananOlmadanKapat(int matchNumber) async {
    try {
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final data = (await tx.get(_roomRef)).data();
        if (data == null || !_roomAllowsPlay(data) || data['kurucu'] != widget.oyuncuAdi) return;
        final state = data['wordleState'] as Map?;
        if (state?['phase'] != 'playing' || state?['matchNo'] != matchNumber) return;
        final progress = state?['progress'] as Map? ?? const {};
        if (!MultiplayerRooms.activePlayers(data).every((p) => (progress[p] as Map?)?['done'] == true)) return;
        final totalRounds = (state?['totalRounds'] as num?)?.toInt() ?? toplamTur;
        final nextPhase = matchNumber >= totalRounds ? 'finished' : 'round_over';
        final secret = (state?['secretWord'] ?? '').toString();
        final history = List<Map<String, dynamic>>.from(
          (state?['roundHistory'] as List? ?? const [])
              .whereType<Map>()
              .map((m) => Map<String, dynamic>.from(m)),
        );
        if (!history.any((item) => (item['round'] as num?)?.toInt() == matchNumber)) {
          history.add({
            'round': matchNumber,
            'word': secret,
            'winner': '',
            'score': 0,
          });
        }
        tx.update(_roomRef, {
          'wordleState.phase': nextPhase,
          'wordleState.roundHistory': history,
        });
      });
    } catch (e) {
      debugPrint('Kelime Bul maç kapanışı: $e');
    }
  }

  void _klavyeTusunaBas(String tus) {
    if (_ws['phase'] != 'playing' || _benHaklarimiBitirdim || _kontrolEdiliyor) {
      return;
    }

    if (tus == 'SİL') {
      if (_aktifTahmin.isNotEmpty) {
        setState(() {
          _aktifTahmin = _aktifTahmin.substring(0, _aktifTahmin.length - 1);
          _bilgiMesaji = '';
        });
      }
      return;
    }

    if (tus == 'ENTER') {
      _tahminiGonder();
      return;
    }

    if (_aktifTahmin.length < _wordLength) {
      setState(() {
        _aktifTahmin += tus;
        _bilgiMesaji = '';
      });
    }
  }

  void _klavyeRenginiGuncelle(String harf, HarfDurumu yeniDurum) {
    final mevcut = _klavyeDurumlari[harf];
    if (mevcut == HarfDurumu.dogruYer) return;
    if (mevcut == HarfDurumu.yanlisYer && yeniDurum != HarfDurumu.dogruYer) {
      return;
    }
    _klavyeDurumlari[harf] = yeniDurum;
  }

  Future<void> _tahminiGonder() async {
    if (_removed || _roomBlocked || _kontrolEdiliyor || _benHaklarimiBitirdim ||
        _ws['phase'] != 'playing') {
      return;
    }
    final guess = _aktifTahmin;
    final matchNumber = _aktifMacNo;
    if (guess.length != _wordLength) {
      setState(() => _bilgiMesaji = _text.lengthError(_wordLength));
      return;
    }

    setState(() {
      _kontrolEdiliyor = true;
      _bilgiMesaji = '';
    });
    try {
      final valid = await widget.dictionary.accepts(guess);
      if (!mounted || matchNumber != _aktifMacNo) return;
      if (!valid) {
        setState(() => _bilgiMesaji = _text.unknownWord(guess));
        return;
      }

      final result = await FirebaseFirestore.instance.runTransaction((tx) async {
        final data = (await tx.get(_roomRef)).data();
        if (data == null || !_roomAllowsPlay(data) || !MultiplayerRooms.activePlayers(data).contains(widget.oyuncuAdi)) return null;
        final state = Map<String, dynamic>.from(data['wordleState'] ?? {});
        if (state['phase'] != 'playing' || state['matchNo'] != matchNumber) return null;
        final secret = state['secretWord'] as String?;
        if (secret == null || secret.isEmpty) return null;

        final progress = Map<String, dynamic>.from(state['progress'] ?? {});
        final mine = Map<String, dynamic>.from(progress[widget.oyuncuAdi] ?? {});
        final patterns = List<String>.from(mine['patterns'] ?? []);
        if (mine['done'] == true || patterns.length >= WordleEngine.maksimumHak) return null;
        final colors = WordleEngine.tahminiDegerlendir(guess, secret,
            language: widget.dictionary.options.language);
        patterns.add(WordleEngine.durumlariDeseneCevir(colors));
        final solved = guess == secret;
        final score = WordleEngine.puanHesapla(bildi: solved, denemeSayisi: patterns.length);
        progress[widget.oyuncuAdi] = {
          'patterns': patterns,
          'done': solved || patterns.length >= WordleEngine.maksimumHak,
          'solved': solved,
          'score': score,
        };
        final updates = <String, dynamic>{
          'wordleState.progress': progress,
        };
        if (solved) {
          final totalRounds = (state['totalRounds'] as num?)?.toInt() ?? toplamTur;
          final nextPhase = matchNumber >= totalRounds ? 'finished' : 'round_over';
          final totalScores = _intMap(state['totalScores']);
          totalScores[widget.oyuncuAdi] =
              (totalScores[widget.oyuncuAdi] ?? 0) + score;
          final winsCount = _intMap(state['winsCount']);
          winsCount[widget.oyuncuAdi] =
              (winsCount[widget.oyuncuAdi] ?? 0) + 1;
          final history = List<Map<String, dynamic>>.from(
            (state['roundHistory'] as List? ?? const [])
                .whereType<Map>()
                .map((m) => Map<String, dynamic>.from(m)),
          );
          if (!history.any((item) => (item['round'] as num?)?.toInt() == matchNumber)) {
            history.add({
              'round': matchNumber,
              'word': secret,
              'winner': widget.oyuncuAdi,
              'score': score,
            });
          }
          updates['wordleState.phase'] = nextPhase;
          updates['wordleState.winner'] = widget.oyuncuAdi;
          updates['wordleState.winnerScore'] = score;
          updates['wordleState.totalScores'] = totalScores;
          updates['wordleState.winsCount'] = winsCount;
          updates['wordleState.roundHistory'] = history;
        }
        tx.update(_roomRef, updates);
        return (attempt: patterns.length, colors: colors);
      });
      if (!mounted || matchNumber != _aktifMacNo || result == null) return;
      setState(() {
        final index = result.attempt - 1;
        if (_benimTahminlerim.length == index) {
          _benimTahminlerim.add(guess);
          _benimDurumlarim.add(result.colors);
        } else if (_benimTahminlerim.length > index) {
          _benimTahminlerim[index] = guess;
          _benimDurumlarim[index] = result.colors;
        }
        for (var i = 0; i < guess.length; i++) {
          _klavyeRenginiGuncelle(guess[i], result.colors[i]);
        }
        _aktifTahmin = '';
      });
    } catch (e) {
      if (mounted && matchNumber == _aktifMacNo) {
        setState(() => _bilgiMesaji = _text('Tahmin kaydedilemedi. Tekrar dene.',
            'Could not save the guess. Try again.', 'Der Versuch konnte nicht gespeichert werden.',
            'No se pudo guardar el intento. Inténtalo de nuevo.'));
      }
    } finally {
      if (mounted && matchNumber == _aktifMacNo) {
        setState(() => _kontrolEdiliyor = false);
      }
    }
  }

  Future<void> _kazananinPuaniniKaydet(int matchNumber, int score) async {
    if (score <= 0 || !_kaydedilenMaclar.add(matchNumber)) return;
    try {
      await saveMultiplayerScore(
        collection: GameLeaderboard.wordle
            .collectionName(widget.dictionary.options.language),
        player: widget.oyuncuAdi,
        matchId: '${_matchId ?? widget.odaKodu}_$matchNumber',
        points: score,
      );
    } catch (e) {
      _kaydedilenMaclar.remove(matchNumber);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_text('Liderlik puanı kaydedilemedi.',
              'Could not save the leaderboard score.', 'Der Bestenlistenpunktestand konnte nicht gespeichert werden.',
              'No se pudo guardar la puntuación.'))),
        );
      }
    }
  }

  // ==========================================================================
  // BÖLÜM 3: EKRAN TASARIMI
  // ==========================================================================
  @override
  Widget build(BuildContext context) {
    if (_roomBlocked || (_roundLoadFailed && _ws.isEmpty)) {
      return Scaffold(
        appBar: AppBar(title: Text(_text.title)),
        body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(_roomBlocked ? _text.roomMismatch : _text.packageError, textAlign: TextAlign.center),
          if (!_roomBlocked && _isHost)
            TextButton(onPressed: () => _yeniMacHazirla(1), child: Text(_text.retry)),
        ])),
      );
    }
    if (_ws.isEmpty) {
      return const Scaffold(
        backgroundColor: Color(0xFFF4FBF6),
        body: Center(child: CircularProgressIndicator(color: green)),
      );
    }

    final String phase = (_ws['phase'] ?? 'playing').toString();
    final keyboardVisible = phase == 'playing' && !_benHaklarimiBitirdim;
    final Map<String, dynamic> progress =
        Map<String, dynamic>.from(_ws['progress'] ?? {});
    final totalScores = _intMap(_ws['totalScores']);
    final winsCount = _intMap(_ws['winsCount']);

    if (phase == 'finished') {
      final standings = WordlePlayerStanding.buildRankings(
        players: _tumOyuncular,
        totalScores: totalScores,
        winsCount: winsCount,
      );
      final history = WordleRoundSummary.parseList(_ws['roundHistory']);
      return Scaffold(
        backgroundColor: const Color(0xFFF4FBF6),
        appBar: AppBar(
          title: Text(
            _text(
              'KELİME BUL · FİNAL',
              'WORDLE · FINAL',
              'WORDLE · FINALE',
              'WORDLE · FINAL',
            ),
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
          ),
          centerTitle: true,
          backgroundColor: green,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        body: WordleFinalPodiumView(
          standings: standings,
          roundHistory: history,
          currentPlayer: widget.oyuncuAdi,
          totalRounds: _totalRounds,
          lastSecretWord: (_ws['secretWord'] ?? '').toString(),
          text: _text,
          onExit: () => Navigator.of(context).pop(),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF4FBF6),
      appBar: AppBar(
        title: Text(
          _text(
            'KELİME BUL · TUR $_currentRound/$_totalRounds',
            'WORDLE · ROUND $_currentRound/$_totalRounds',
            'WORDLE · RUNDE $_currentRound/$_totalRounds',
            'WORDLE · RONDA $_currentRound/$_totalRounds',
          ),
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
        ),
        centerTitle: true,
        backgroundColor: green,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Üst Canlı Oyuncu Şeridi (2–10 Oyuncunun Renk Desenleri)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: const BoxDecoration(
                color: darkGreen,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
              ),
              child: SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _tumOyuncular.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, idx) {
                    final isim = _tumOyuncular[idx];
                    final kayit = Map<String, dynamic>.from(progress[isim] ?? {});
                    final desenler = List<String>.from(kayit['patterns'] ?? []);
                    final solved = kayit['solved'] == true;
                    final isMe = isim == widget.oyuncuAdi;

                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: solved
                            ? const Color(0xFF16A34A)
                            : (isMe
                            ? Colors.white.withValues(alpha: 0.24)
                            : Colors.white.withValues(alpha: 0.12)),
                        borderRadius: BorderRadius.circular(14),
                        border: isMe
                            ? Border.all(color: Colors.amber, width: 1.3)
                            : null,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$isim · ${totalScores[isim] ?? 0}${_text.points} (${desenler.length}/6)',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                          if (desenler.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            ...WordleEngine.deseniDurumlaraCevir(desenler.last).map((d) {
                              Color c = grey;
                              if (d == HarfDurumu.dogruYer) c = const Color(0xFF4ADE80);
                              if (d == HarfDurumu.yanlisYer) c = Colors.amber;
                              return Container(
                                width: 9,
                                height: 9,
                                margin: const EdgeInsets.symmetric(horizontal: 1),
                                decoration: BoxDecoration(
                                  color: c,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              );
                            }),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),

            Expanded(
              child: WordleBoard(
                wordLength: _wordLength,
                guesses: _benimTahminlerim,
                evaluations: _benimDurumlarim,
                draft: keyboardVisible ? _aktifTahmin : '',
                feedback: _bilgiMesaji.isEmpty
                    ? null
                    : Text(
                        _bilgiMesaji,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.redAccent,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                footer: switch (phase) {
                  'round_over' => _turSonuKarti(totalScores, winsCount),
                  'playing' when !keyboardVisible => _beklemeKarti(),
                  _ => null,
                },
              ),
            ),

            if (keyboardVisible) _turkceKlavye(),
          ],
        ),
      ),
    );
  }

  Widget _beklemeKarti() => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFDCFCE7),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Text(
      _text('6 hakkını tamamladın! Diğer oyuncuların hamlesi bekleniyor...',
          'Your guesses are finished. Waiting for the other players…',
          'Deine Versuche sind beendet. Warte auf die anderen Spieler…',
          'Terminaste tus intentos. Esperando a los demás jugadores…'),
      textAlign: TextAlign.center,
      style: const TextStyle(
        color: green,
        fontWeight: FontWeight.w800,
      ),
    ),
  );

  Widget _turSonuKarti(
    Map<String, int> totalScores,
    Map<String, int> winsCount,
  ) {
    final gizliKelime = (_ws['secretWord'] ?? '').toString();
    final winner = (_ws['winner'] ?? '').toString();
    final int winnerScore = (_ws['winnerScore'] as num?)?.toInt() ?? 0;
    final int sonrakiTur = _currentRound + 1;
    final standings = WordlePlayerStanding.buildRankings(
      players: _tumOyuncular,
      totalScores: totalScores,
      winsCount: winsCount,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: green, width: 2),
        boxShadow: [
          BoxShadow(
            color: green.withValues(alpha: 0.14),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            _text(
              'Tur $_currentRound / $_totalRounds Bitti',
              'Round $_currentRound / $_totalRounds Complete',
              'Runde $_currentRound / $_totalRounds beendet',
              'Ronda $_currentRound / $_totalRounds completada',
            ),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: Colors.black54,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            winner.isNotEmpty
                ? '${_text('🏆 $winner Kazandı!', '🏆 $winner won!', '🏆 $winner hat gewonnen!', '🏆 ¡$winner ganó!')} (+$winnerScore ${_text.points})'
                : _text('💡 Kimse Bilemedi!', '💡 Nobody guessed the word!',
                    '💡 Niemand hat das Wort erraten!', '💡 ¡Nadie acertó la palabra!'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: winner.isNotEmpty ? green : Colors.redAccent,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5E9),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: green),
            ),
            child: Text(
              _text('Gizli Kelime: $gizliKelime', 'Secret word: $gizliKelime',
                  'Gesuchtes Wort: $gizliKelime', 'Palabra secreta: $gizliKelime'),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
                color: darkGreen,
              ),
            ),
          ),
          if (standings.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: [
                for (var i = 0; i < standings.length; i++)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: standings[i].name == widget.oyuncuAdi
                          ? const Color(0xFFDCFCE7)
                          : const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(12),
                      border: standings[i].name == widget.oyuncuAdi
                          ? Border.all(color: green)
                          : null,
                    ),
                    child: Text(
                      '${i + 1}. ${standings[i].name}: ${standings[i].score}${_text.points}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: darkGreen,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: Text(_text('Çıkış', 'Exit', 'Verlassen', 'Salir')),
                ),
              ),
              if (_isHost) ...[
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: green,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () async {
                      if (await waitForAdBreak(context) && mounted) {
                        await _yeniMacHazirla(sonrakiTur);
                      }
                    },
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: Text(
                      _text(
                        'Sonraki Tur ($sonrakiTur/$_totalRounds)',
                        'Next Round ($sonrakiTur/$_totalRounds)',
                        'Nächste Runde ($sonrakiTur/$_totalRounds)',
                        'Siguiente ($sonrakiTur/$_totalRounds)',
                      ),
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
              ] else ...[
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: Text(
                    _text(
                      'Kurucu $sonrakiTur. turu başlatıyor...',
                      'Host is starting round $sonrakiTur…',
                      'Gastgeber startet Runde $sonrakiTur…',
                      'El anfitrión iniciará la ronda $sonrakiTur…',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _turkceKlavye() => GameLetterKeyboard(
    language: widget.dictionary.options.language,
    compact: true,
    rows: WordleEngine.keyboard(widget.dictionary.options.language, legacy: widget.dictionary.config == null),
    submitLabel: _text.submit,
    onKey: _klavyeTusunaBas,
    accent: green,
    dividerColor: const Color(0xFFE5E7EB),
    keyColors: (key) => switch (_klavyeDurumlari[key]) {
      HarfDurumu.dogruYer => (background: green, foreground: Colors.white),
      HarfDurumu.yanlisYer => (background: yellow, foreground: Colors.white),
      HarfDurumu.yok => (background: grey, foreground: Colors.white),
      _ when key == 'SİL' => (background: const Color(0xFFDCFCE7), foreground: green),
      _ => (background: const Color(0xFFF3F4F6), foreground: ink),
    },
  );
}
