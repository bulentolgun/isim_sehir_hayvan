// ============================================================================
// SON HARF 2-10 KİŞİLİK SAATLİ BOMBA ARENASI - TAM DOSYA
// ============================================================================
import 'dart:async';
import 'package:flutter/material.dart';
import '../widgets/game_ui_text.dart';
import '../database/database_manifest.dart';
import '../widgets/game_letter_keyboard.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'son_harf_engine.dart';
import 'son_harf_dictionary.dart';
import '../services/multiplayer_rooms.dart';
import '../services/play_time_ad_gate.dart';
import '../services/room_presence.dart';

class SonHarfArenaPage extends StatefulWidget {
  final String odaKodu;
  final String oyuncuAdi;
  final bool isHost;
  final SonHarfDictionary dictionary;
  final String matchId;

  const SonHarfArenaPage({
    super.key,
    required this.odaKodu,
    required this.oyuncuAdi,
    required this.isHost,
    required this.dictionary,
    required this.matchId,
  });

  @override
  State<SonHarfArenaPage> createState() => _SonHarfArenaPageState();
}

class _SonHarfArenaPageState extends State<SonHarfArenaPage> {
  GameUiText get _ui => GameUiText(widget.dictionary.options.language);

  String _text(String tr, String en, String de, String es) =>
      _ui.language.text(tr, en, de, es);
  static const int turSuresiSn = 12;
  static const Color anaMercan = Color(0xFFE53935);
  static const Color koyuMercan = Color(0xFFB71C1C);
  static const Color acikMercan = Color(0xFFFFEBEE);
  static const Color zeminMercan = Color(0xFFFFF8F8);
  static const Color kenarMercan = Color(0xFFFFCDD2);

  late DocumentReference<Map<String, dynamic>> _roomRef;
  late RoomPresence _presence;
  late bool _isHost;
  bool _removed = false;
  bool _initializing = false;
  String? _opening;
  bool _paketUyumsuz = false;
  StreamSubscription? _roomSub;

  Map<String, dynamic> _chainState = {};
  String _yazilanEk = '';
  String _hataMesaji = '';
  int _kalanSure = turSuresiSn;

  Timer? _bombaTimer;
  int? _sonTurnEndTime;
  bool _islemYapiliyor = false;
  bool _finalGosterildi = false;

  @override
  void initState() {
    super.initState();
    _roomRef =
        FirebaseFirestore.instance.collection('odalar').doc(widget.odaKodu);
    _presence = RoomPresence(_roomRef, widget.oyuncuAdi);
    _isHost = widget.isHost;
    _odayiDinle();
  }

  @override
  void dispose() {
    _bombaTimer?.cancel();
    _roomSub?.cancel();
    _presence.dispose();
    super.dispose();
  }

  bool _validRoom(Map<String, dynamic> data) =>
      !_paketUyumsuz &&
      data['macId'] == widget.matchId &&
      data['durum'] == 'BASLADI' &&
      _opening != null &&
      data[SonHarfRoomConfig.openingField] == _opening &&
      widget.dictionary.config.allowsPlay(data, MultiplayerRooms.activePlayers(data));

  void _rejectRoom() {
    _bombaTimer?.cancel();
    setState(() => _paketUyumsuz = true);
  }

  Future<void> _hostBaslat(List<String> oyuncular) async {
    if (!_isHost || _initializing) return;
    _initializing = true;
    try {
      final ilkKelime = _opening!;

      await MultiplayerRooms.initializeGame(_roomRef, widget.oyuncuAdi, 'sonHarfState', {
          'phase': 'playing',
          'alivePlayers': oyuncular,
          'eliminatedPlayers': <String>[],
          'turnPlayer': oyuncular.first,
          'currentWord': ilkKelime,
          'usedWords': [ilkKelime],
          'scores': {for (final p in oyuncular) p: 0},
          'turnEndTime': _presence.now
              .add(const Duration(seconds: turSuresiSn))
              .millisecondsSinceEpoch,
        }, canUpdate: _validRoom);
    } catch (e) {
      debugPrint('Oda oyunu başlatılamadı: $e');
    } finally {
      _initializing = false;
    }
  }

  void _odayiDinle() {
    _roomSub = _roomRef.snapshots(includeMetadataChanges: true).listen((snap) {
      if (!mounted || _paketUyumsuz || snap.metadata.isFromCache) return;
      if (!snap.exists) {
        _rejectRoom();
        return;
      }
      final data = snap.data()!;
      final opening = data[SonHarfRoomConfig.openingField];
      if (data['macId'] == widget.matchId && opening is String && opening.length >= 4) {
        _opening ??= opening;
      }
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
            SnackBar(content: Text(_text('Bağlantı zaman aşımı nedeniyle odadan ayrıldın.', 'You left the room because the connection timed out.', 'Du hast den Raum wegen eines Verbindungsabbruchs verlassen.', 'Saliste de la sala porque se agotó el tiempo de conexión.'))),
          );
          Navigator.of(context).maybePop();
        }
        return;
      }
      _isHost = data['kurucu'] == widget.oyuncuAdi;
      final state = Map<String, dynamic>.from(data['sonHarfState'] ?? {});
      if (state.isEmpty) {
        if (_isHost) _hostBaslat(active);
        return;
      }

      final eskiKelime = (_chainState['currentWord'] ?? '').toString();
      final yeniKelime = (state['currentWord'] ?? '').toString();
      if (eskiKelime != yeniKelime) {
        _yazilanEk = '';
        _hataMesaji = '';
      }

      setState(() => _chainState = state);

      final phase = (state['phase'] ?? 'playing').toString();
      if (phase == 'game_over') {
        _bombaTimer?.cancel();
        _finalGoster();
        return;
      }

      final endTime = (state['turnEndTime'] as num?)?.toInt() ?? 0;
      if (endTime != 0 && endTime != _sonTurnEndTime) {
        _sonTurnEndTime = endTime;
        _sayaciBaslat(endTime);
      }
    });
  }

  void _sayaciBaslat(int endTimeMs) {
    _bombaTimer?.cancel();
    setState(() {
      _kalanSure = ((endTimeMs - _presence.now.millisecondsSinceEpoch) / 1000)
          .ceil()
          .clamp(0, turSuresiSn);
    });

    _bombaTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      final left = ((endTimeMs - _presence.now.millisecondsSinceEpoch) / 1000)
          .ceil()
          .clamp(0, turSuresiSn);
      setState(() => _kalanSure = left);

      if (left <= 0) {
        t.cancel();
        final siraKimde = (_chainState['turnPlayer'] ?? '').toString();
        _suresiBiteniEle(siraKimde, endTimeMs);
      }
    });
  }

  Future<void> _suresiBiteniEle(
      String elenenOyuncu, int beklenenEndTime) async {
    if (_islemYapiliyor || elenenOyuncu.isEmpty) return;
    _islemYapiliyor = true;

    try {
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final snap = await tx.get(_roomRef);
        final data = snap.data() ?? {};
        if (!_validRoom(data)) return;
        final state = Map<String, dynamic>.from(data['sonHarfState'] ?? {});
        if (state['phase'] != 'playing') return;
        if (state['turnEndTime'] != beklenenEndTime ||
            state['turnPlayer'] != elenenOyuncu ||
            beklenenEndTime > _presence.now.millisecondsSinceEpoch ||
            !MultiplayerRooms.activePlayers(data).contains(widget.oyuncuAdi)) return;

        final alive = List<String>.from(state['alivePlayers'] ?? []);
        final eliminated = List<String>.from(state['eliminatedPlayers'] ?? []);
        final scores = Map<String, dynamic>.from(state['scores'] ?? {});

        final int idx = alive.indexOf(elenenOyuncu);
        if (idx == -1) return;

        alive.removeAt(idx);
        eliminated.add(elenenOyuncu);

        if (alive.length <= 1) {
          if (alive.length == 1) {
            final sampiyon = alive.first;
            scores[sampiyon] =
                ((scores[sampiyon] as num?)?.toInt() ?? 0) + 150;
          }
          tx.update(_roomRef, {
            'sonHarfState.phase': 'game_over',
            'sonHarfState.alivePlayers': alive,
            'sonHarfState.eliminatedPlayers': eliminated,
            'sonHarfState.scores': scores,
          });
        } else {
          final nextIdx = idx % alive.length;
          tx.update(_roomRef, {
            'sonHarfState.alivePlayers': alive,
            'sonHarfState.eliminatedPlayers': eliminated,
            'sonHarfState.turnPlayer': alive[nextIdx],
            'sonHarfState.turnEndTime': _presence.now
                .add(const Duration(seconds: turSuresiSn))
                .millisecondsSinceEpoch,
          });
        }
      });
    } finally {
      _islemYapiliyor = false;
    }
  }

  void _klavyeBas(String tus, String beklenenHarf) {
    final siraKimde = (_chainState['turnPlayer'] ?? '').toString();
    if (siraKimde != widget.oyuncuAdi || _chainState['phase'] != 'playing') {
      return;
    }

    if (tus == 'SİL') {
      if (_yazilanEk.isNotEmpty) {
        setState(() {
          _yazilanEk = _yazilanEk.substring(0, _yazilanEk.length - 1);
          _hataMesaji = '';
        });
      }
      return;
    }

    if (tus == 'ENTER') {
      _kelimeyiGonder(beklenenHarf);
      return;
    }

    if (_yazilanEk.length < 14) {
      setState(() {
        _yazilanEk += tus;
        _hataMesaji = '';
      });
    }
  }

  Future<void> _kelimeyiGonder(String beklenenHarf) async {
    if (_islemYapiliyor) return;
    final expectedEndTime = (_chainState['turnEndTime'] as num?)?.toInt() ?? 0;
    final expectedWord = _chainState['currentWord'];
    final tamKelime = '$beklenenHarf$_yazilanEk';
    final kullanilanlar = List<String>.from(_chainState['usedWords'] ?? []);

    final String? hata;
    try {
      hata = await widget.dictionary.validate(tamKelime, beklenenHarf, kullanilanlar);
    } catch (_) {
      if (mounted && _chainState['turnEndTime'] == expectedEndTime) {
        setState(() => _hataMesaji = _ui.readPackFailed);
      }
      return;
    }

    if (!mounted || _paketUyumsuz || _islemYapiliyor ||
        _chainState['turnEndTime'] != expectedEndTime ||
        _chainState['currentWord'] != expectedWord) {
      return;
    }
    if (hata case final String message) {
      setState(() {
        _hataMesaji = message;
        _yazilanEk = '';
      });
      return;
    }

    _islemYapiliyor = true;
    try {
      final kazanilan = SonHarfEngine.puanHesapla(tamKelime, _kalanSure);
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final snap = await tx.get(_roomRef);
        final data = snap.data() ?? {};
        if (!_validRoom(data)) return;
        final state = Map<String, dynamic>.from(data['sonHarfState'] ?? {});
        if (state['phase'] != 'playing') return;
        if (state['turnPlayer'] != widget.oyuncuAdi ||
            state['currentWord'] != expectedWord ||
            state['turnEndTime'] != expectedEndTime ||
            expectedEndTime <= _presence.now.millisecondsSinceEpoch ||
            !MultiplayerRooms.activePlayers(data).contains(widget.oyuncuAdi)) return;

        final alive = List<String>.from(state['alivePlayers'] ?? []);
        final used = List<String>.from(state['usedWords'] ?? []);
        if (used.contains(tamKelime)) return;

        final scores = Map<String, dynamic>.from(state['scores'] ?? {});
        scores[widget.oyuncuAdi] =
            ((scores[widget.oyuncuAdi] as num?)?.toInt() ?? 0) + kazanilan;

        used.add(tamKelime);
        final myIdx = alive.indexOf(widget.oyuncuAdi);
        final nextPlayer = alive[(myIdx + 1) % alive.length];

        tx.update(_roomRef, {
          'sonHarfState.currentWord': tamKelime,
          'sonHarfState.usedWords': used,
          'sonHarfState.scores': scores,
          'sonHarfState.turnPlayer': nextPlayer,
          'sonHarfState.turnEndTime': _presence.now
              .add(const Duration(seconds: turSuresiSn))
              .millisecondsSinceEpoch,
        });
      });
    } finally {
      _islemYapiliyor = false;
    }
  }

  Future<void> _finalGoster() async {
    if (_finalGosterildi) return;
    _finalGosterildi = true;

    final scores = Map<String, dynamic>.from(_chainState['scores'] ?? {});
    final alive = List<String>.from(_chainState['alivePlayers'] ?? []);
    final sampiyon = alive.isNotEmpty ? alive.first : '';

    final sorted = scores.entries.toList()
      ..sort((a, b) => ((b.value as num?)?.toInt() ?? 0)
          .compareTo((a.value as num?)?.toInt() ?? 0));

    final myScore = (scores[widget.oyuncuAdi] as num?)?.toInt() ?? 0;
    try {
      await SonHarfEngine.skorKaydet(
        oyuncuAdi: widget.oyuncuAdi,
        kazanilanPuan: myScore,
        isArena: true,
        macId: widget.matchId,
        language: widget.dictionary.options.language,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_ui.scoreSaveFailed)),
        );
      }
    }

    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Column(
          children: [
            Text(_text('🏆 SON HARF ŞAMPİYONU', '🏆 LAST LETTER WINNER', '🏆 SIEG BEI LETZTER BUCHSTABE', '🏆 GANADOR DE ÚLTIMA LETRA'),
                style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: koyuMercan,
                    fontSize: 19)),
            if (sampiyon.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(_text('Hayatta Kalan: $sampiyon (+150 Bonus)', 'Last player standing: $sampiyon (+150 bonus)', 'Zuletzt im Spiel: $sampiyon (+150 Bonuspunkte)', 'Último jugador en pie: $sampiyon (+150 de bonificación)'),
                  style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF16A34A),
                      fontWeight: FontWeight.bold)),
            ],
          ],
        ),
        content: SizedBox(
          width: 340,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(sorted.length, (i) {
              final e = sorted[i];
              final madalya = i == 0
                  ? '🥇'
                  : (i == 1 ? '🥈' : (i == 2 ? '🥉' : '${i + 1}.'));
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: i == 0 ? acikMercan : zeminMercan,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: kenarMercan),
                ),
                child: Row(
                  children: [
                    Text(madalya,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w900)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(e.key,
                          style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              color: koyuMercan)),
                    ),
                    Text('${e.value} ${_ui.points}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w900, color: anaMercan)),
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
              style: FilledButton.styleFrom(backgroundColor: anaMercan),
              onPressed: () async {
                Navigator.pop(dialogCtx);
                await PlayTimeAdGate.instance.beforeContinue();
                if (mounted) Navigator.pop(context);
              },
              child: Text(_text('Menüye Dön', 'Back to menu', 'Zum Menü', 'Volver al menú'),
                  style: const TextStyle(fontWeight: FontWeight.w900)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_paketUyumsuz) {
      return Scaffold(
        appBar: AppBar(title: Text(_text('SON HARF ARENA', 'LAST LETTER ARENA', 'ARENA: LETZTER BUCHSTABE', 'ARENA DE ÚLTIMA LETRA'))),
        body: Center(child: Text(_text('Odanın kelime paketi doğrulanamadı.', 'Could not verify the room’s word pack.', 'Das Wortpaket des Raums konnte nicht geprüft werden.', 'No se pudo verificar el paquete de palabras de la sala.'))),
      );
    }
    final currentWord = _chainState['currentWord'];
    if (currentWord is! String || currentWord.isEmpty) {
      return const Scaffold(
        backgroundColor: zeminMercan,
        body: Center(child: CircularProgressIndicator(color: anaMercan)),
      );
    }

    final alive = List<String>.from(_chainState['alivePlayers'] ?? []);
    final eliminated =
    List<String>.from(_chainState['eliminatedPlayers'] ?? []);
    final scores = Map<String, dynamic>.from(_chainState['scores'] ?? {});
    final usedWords = List<String>.from(_chainState['usedWords'] ?? []);
    final turnPlayer = (_chainState['turnPlayer'] ?? '').toString();
    final bool benimSiram = turnPlayer == widget.oyuncuAdi;
    final beklenenHarf = widget.dictionary.options.nextLetter(currentWord);

    return Scaffold(
      backgroundColor: zeminMercan,
      appBar: AppBar(
        title: Text(
          _text('SAATLİ BOMBA (${usedWords.length} Kelime)', 'TIME BOMB (${usedWords.length} words)', 'ZEITBOMBE (${usedWords.length} Wörter)', 'BOMBA DE TIEMPO (${usedWords.length} palabras)'),
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
        ),
        centerTitle: true,
        backgroundColor: anaMercan,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Üst Oyuncu & Bomba Durum Şeridi
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
              decoration: const BoxDecoration(
                color: koyuMercan,
                borderRadius:
                BorderRadius.vertical(bottom: Radius.circular(22)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          benimSiram
                              ? _text('💣 SIRA SENDE!', '💣 YOUR TURN!', '💣 DU BIST DRAN!', '💣 ¡TE TOCA!')
                              : _text('💣 Sıra: $turnPlayer', '💣 Turn: $turnPlayer', '💣 Am Zug: $turnPlayer', '💣 Turno: $turnPlayer'),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 14),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: _kalanSure <= 4
                              ? Colors.amber
                              : Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '⏱ ${_ui.seconds(_kalanSure)}',
                          style: TextStyle(
                              color: _kalanSure <= 4
                                  ? Colors.black
                                  : Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 30,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        ...alive.map((p) {
                          final isTurn = p == turnPlayer;
                          return Container(
                            margin: const EdgeInsets.only(right: 6),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: isTurn
                                  ? Colors.amber
                                  : Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${isTurn ? '💣 ' : ''}$p (${scores[p] ?? 0})',
                              style: TextStyle(
                                  color: isTurn ? Colors.black : Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12),
                            ),
                          );
                        }),
                        ...eliminated.map((p) => Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black26,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '💀 $p (${scores[p] ?? 0})',
                            style: const TextStyle(
                                color: Colors.white60,
                                fontWeight: FontWeight.bold,
                                fontSize: 12),
                          ),
                        )),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(14),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 540),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: kenarMercan, width: 1.5),
                      ),
                      child: Column(
                        children: [
                          Text(_text('SON YAZILAN KELİME', 'LAST PLAYED WORD', 'ZULETZT GESPIELTES WORT', 'ÚLTIMA PALABRA JUGADA'),
                              style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.grey)),
                          const SizedBox(height: 6),
                          Text(
                            currentWord,
                            style: const TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 2,
                                color: koyuMercan),
                          ),
                          const SizedBox(height: 18),
                          if (benimSiram) ...[
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 12),
                              decoration: BoxDecoration(
                                color: zeminMercan,
                                borderRadius: BorderRadius.circular(16),
                                border:
                                Border.all(color: anaMercan, width: 2),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: anaMercan,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      beklenenHarf,
                                      style: const TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.w900,
                                          color: Colors.white),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      _yazilanEk.isEmpty ? '...' : _yazilanEk,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 2,
                                        color: _yazilanEk.isEmpty
                                            ? Colors.grey.shade400
                                            : koyuMercan,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (_hataMesaji.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Text(_hataMesaji,
                                  style: const TextStyle(
                                      color: anaMercan,
                                      fontWeight: FontWeight.bold)),
                            ],
                          ] else if (eliminated.contains(widget.oyuncuAdi)) ...[
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: acikMercan,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                _text('💥 Elendin! Maç sonuna kadar kalan yarışmacıları izleyebilirsin.', '💥 You’re out! You can watch the remaining players until the match ends.', '💥 Du bist ausgeschieden! Du kannst bis zum Ende zuschauen.', '💥 ¡Has quedado eliminado! Puedes ver a los demás hasta el final.'),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: koyuMercan),
                              ),
                            ),
                          ] else ...[
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: zeminMercan,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: kenarMercan),
                              ),
                              child: Text(
                                _text('$turnPlayer "$beklenenHarf" harfiyle kelime arıyor...\nHazırlıklı ol, bomba sana gelebilir!', '$turnPlayer is looking for a word starting with “$beklenenHarf”.\nGet ready. The bomb could be headed your way!', '$turnPlayer sucht ein Wort mit „$beklenenHarf“.\nMach dich bereit. Die Bombe könnte zu dir kommen!', '$turnPlayer busca una palabra que empiece por «$beklenenHarf».\n¡Prepárate, la bomba podría llegar a ti!'),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: koyuMercan),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            if (benimSiram) _turkceKlavye(beklenenHarf),
          ],
        ),
      ),
    );
  }

  Widget _turkceKlavye(String beklenenHarf) => GameLetterKeyboard(
    language: widget.dictionary.options.language,
    rows: widget.dictionary.options.keyboard,
    onKey: (key) => _klavyeBas(key, beklenenHarf),
    accent: koyuMercan,
    dividerColor: kenarMercan,
    keyColors: (key) => key == 'SİL'
        ? (background: acikMercan, foreground: koyuMercan)
        : (background: zeminMercan, foreground: koyuMercan),
  );
}
// ============================================================================
// DOSYA SONU
// ============================================================================
