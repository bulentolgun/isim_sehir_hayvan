import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../widgets/game_ui_text.dart';
import '../database/database_manifest.dart';
import '../widgets/game_letter_keyboard.dart';
import '../services/play_time_ad_gate.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'harf_al_engine.dart';
import 'harf_al_dictionary.dart' hide HarfAlSoru;
import '../services/multiplayer_rooms.dart';
import '../services/room_presence.dart';

class HarfAlArenaPage extends StatefulWidget {
  final String odaKodu;
  final String oyuncuAdi;
  final bool isHost;
  final String matchId;
  final HarfAlDictionary dictionary;

  const HarfAlArenaPage({
    super.key,
    required this.odaKodu,
    required this.oyuncuAdi,
    required this.isHost,
    required this.matchId,
    required this.dictionary,
  });

  @override
  State<HarfAlArenaPage> createState() => _HarfAlArenaPageState();
}

class _HarfAlArenaPageState extends State<HarfAlArenaPage> {
  GameUiText get _ui => GameUiText(widget.dictionary.options.language);

  String _text(String tr, String en, String de, String es) =>
      _ui.language.text(tr, en, de, es);
  static const int soruSuresiSn = 35;
  static const Color anaMavi = Color(0xFF1E88E5);
  static const Color koyuMavi = Color(0xFF0D47A1);
  static const Color acikMavi = Color(0xFFE3F2FD);
  static const Color zeminMavi = Color(0xFFF3F8FE);
  static const Color kenarMavi = Color(0xFFBBDEFB);

  late DocumentReference<Map<String, dynamic>> _roomRef;
  late RoomPresence _presence;
  late bool _isHost;
  bool _removed = false;
  bool _initializing = false;
  StreamSubscription? _roomSub;

  Map<String, dynamic>? _roomData;
  Map<String, dynamic> _arenaState = {};
  List<Map<String, String>>? _deck;
  bool _incompatible = false;

  int _aktifSoruIndex = -1;
  bool _benCevapladim = false;
  int _benimTurPuanim = 0;
  String _hataMesaji = '';

  final Set<int> _acilanIndeksler = {};
  final List<String> _girilenHarfler = [];

  int _kalanSure = soruSuresiSn;
  Timer? _soruTimer;
  int? _sonBitisZamani;
  bool _ilerletiliyor = false;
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
    _soruTimer?.cancel();
    _roomSub?.cancel();
    _presence.dispose();
    super.dispose();
  }

  bool _matchesDeck(Object? actual) {
    final expected = _deck;
    if (expected == null || actual is! List ||
        actual.length != expected.length) {
      return false;
    }
    for (var i = 0; i < expected.length; i++) {
      final row = actual[i];
      if (row is! Map || row['kelime'] != expected[i]['kelime'] ||
          row['tanim'] != expected[i]['tanim']) {
        return false;
      }
    }
    return true;
  }

  bool _validRoom(Map<String, dynamic> data) =>
      !_incompatible &&
      data['macId'] == widget.matchId &&
      data['durum'] == 'BASLADI' &&
      widget.dictionary.config.allowsPlay(data, MultiplayerRooms.activePlayers(data)) &&
      _matchesDeck(data[HarfAlRoomConfig.deckField]);

  bool _validRound(Map<String, dynamic> data) {
    final state = data['harfAlState'];
    return _validRoom(data) && state is Map && _matchesDeck(state['questions']);
  }

  void _rejectRoom() {
    _soruTimer?.cancel();
    setState(() => _incompatible = true);
  }

  Future<void> _arenaBaslatHost(List<String> oyuncular) async {
    if (!_isHost || _initializing) return;
    _initializing = true;
    try {
      await MultiplayerRooms.initializeGame(_roomRef, widget.oyuncuAdi, 'harfAlState', {
          'round': 0,
          'phase': 'playing',
          'questions': _deck!,
          'scores': {for (final p in oyuncular) p: 0},
          'submissions': <String, dynamic>{},
          'roundEndTime': _presence.now
              .add(const Duration(seconds: soruSuresiSn))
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
      if (!mounted || _incompatible) return;
      if (!snap.exists) {
        if (!snap.metadata.isFromCache) _rejectRoom();
        return;
      }
      final data = snap.data()!;
      if (data['macId'] != widget.matchId || data['durum'] != 'BASLADI') {
        if (!snap.metadata.isFromCache) _rejectRoom();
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
      final deck = data[HarfAlRoomConfig.deckField];
      if (_deck == null && !snap.metadata.isFromCache &&
          widget.dictionary.containsDeck(deck)) {
        _deck = [
          for (final row in deck as List)
            {'kelime': row['kelime'] as String, 'tanim': row['tanim'] as String},
        ];
      }
      if (!_validRoom(data)) {
        if (!snap.metadata.isFromCache) _rejectRoom();
        return;
      }
      final rawState = data['harfAlState'];
      if (rawState == null) {
        if (_isHost) _arenaBaslatHost(active);
        return;
      }

      if (!_validRound(data)) {
        if (!snap.metadata.isFromCache) _rejectRoom();
        return;
      }
      final state = Map<String, dynamic>.from(rawState as Map);
      final round = state['round'];
      if (round is! int || round < 0 || round >= _deck!.length) {
        if (!snap.metadata.isFromCache) _rejectRoom();
        return;
      }
      if (round != _aktifSoruIndex) {
        _aktifSoruIndex = round;
        _benCevapladim = false;
        _benimTurPuanim = 0;
        _hataMesaji = '';
        _acilanIndeksler.clear();
        _girilenHarfler.clear();
      }

      setState(() {
        _roomData = data;
        _arenaState = state;
      });

      final String phase = (state['phase'] ?? 'playing').toString();
      final int endTime = (state['roundEndTime'] as num?)?.toInt() ?? 0;
      if (_isHost && phase == 'playing' && endTime > 0 &&
          endTime <= _presence.now.millisecondsSinceEpoch) {
        _turuKapat();
      }

      if (phase == 'game_over') {
        _soruTimer?.cancel();
        _finalSonucGoster();
        return;
      }

      if (phase == 'playing') {
        if (endTime != 0 && endTime != _sonBitisZamani) {
          _sonBitisZamani = endTime;
          _sayaciBaslat(endTime);
        }

        if (_isHost && !_ilerletiliyor) {
          final oyuncular = MultiplayerRooms.activePlayers(data);
          final subs = Map<String, dynamic>.from(state['submissions'] ?? {});
          if (oyuncular.isNotEmpty && oyuncular.every(subs.containsKey)) {
            _turuKapat();
          }
        }
      } else {
        _soruTimer?.cancel();
        _sonBitisZamani = null;
      }
    });
  }

  void _sayaciBaslat(int endTimeMs) {
    _soruTimer?.cancel();
    setState(() {
      _kalanSure = ((endTimeMs - _presence.now.millisecondsSinceEpoch) / 1000)
          .ceil()
          .clamp(0, soruSuresiSn);
    });

    _soruTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final left = ((endTimeMs - _presence.now.millisecondsSinceEpoch) / 1000)
          .ceil()
          .clamp(0, soruSuresiSn);
      setState(() => _kalanSure = left);

      if (left <= 0) {
        timer.cancel();
        if (_isHost && _arenaState['phase'] == 'playing') {
          _turuKapat();
        }
      }
    });
  }

  Future<void> _turuKapat() async {
    if (!_isHost || _ilerletiliyor) return;
    _ilerletiliyor = true;
    try {
      await MultiplayerRooms.updateGamePhase(
        _roomRef,
        host: widget.oyuncuAdi,
        stateField: 'harfAlState',
        round: _arenaState['round'],
        phase: 'playing',
        canUpdate: _validRound,
        changes: {
          'harfAlState.phase': 'round_end',
        },
      );
    } catch (e) {
      debugPrint('Tur kapatılamadı: $e');
    } finally {
      _ilerletiliyor = false;
    }
  }

  Future<void> _sonrakiTuraGec() async {
    if (!_isHost || _ilerletiliyor) return;
    setState(() => _ilerletiliyor = true);
    try {
      final expectedRound = _arenaState['round'];
      if (!await waitForAdBreak(context) || !mounted) return;
      Future<void> advance(Map<String, dynamic> changes) {
        return MultiplayerRooms.updateGamePhase(
          _roomRef,
          host: widget.oyuncuAdi,
          stateField: 'harfAlState',
          round: expectedRound,
          phase: 'round_end',
          canUpdate: _validRound,
          changes: changes,
        );
      }

      final sorular = List.from(_arenaState['questions'] ?? []);
      final int nextRound = _aktifSoruIndex + 1;

      if (nextRound >= sorular.length) {
        await advance({'harfAlState.phase': 'game_over'});
      } else {
        await advance({
          'harfAlState.round': nextRound,
          'harfAlState.phase': 'playing',
          'harfAlState.submissions': <String, dynamic>{},
          'harfAlState.roundEndTime': _presence.now
              .add(const Duration(seconds: soruSuresiSn))
              .millisecondsSinceEpoch,
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_text('Sonraki tur başlatılamadı. Tekrar dene.', 'Could not start the next round. Try again.', 'Die nächste Runde konnte nicht starten. Versuche es erneut.', 'No se pudo iniciar la siguiente ronda. Inténtalo de nuevo.'))),
        );
      }
    } finally {
      if (mounted) setState(() => _ilerletiliyor = false);
    }
  }

  void _harfAl(int kelimeUzunlugu) {
    if (_benCevapladim || _arenaState['phase'] != 'playing') return;
    final kapali = List.generate(kelimeUzunlugu, (i) => i)
        .where((i) => !_acilanIndeksler.contains(i))
        .toList();
    if (kapali.length <= 1) return; // En az 1 harf tahmine kalsın
    setState(() {
      _acilanIndeksler.add(kapali[Random().nextInt(kapali.length)]);
      _girilenHarfler.clear();
      _hataMesaji = '';
    });
  }

  void _klavyeBas(String tus, String dogruKelime) {
    if (_benCevapladim || _arenaState['phase'] != 'playing') return;
    final bosSayisi = dogruKelime.length - _acilanIndeksler.length;

    if (tus == 'SİL') {
      if (_girilenHarfler.isNotEmpty) {
        setState(() {
          _girilenHarfler.removeLast();
          _hataMesaji = '';
        });
      }
      return;
    }

    if (tus == 'ENTER') {
      _cevabiGonder(dogruKelime);
      return;
    }

    if (_girilenHarfler.length < bosSayisi) {
      setState(() {
        _girilenHarfler.add(tus);
        _hataMesaji = '';
      });
    }
  }

  Future<void> _cevabiGonder(String dogruKelime) async {
    final expectedRound = _arenaState['round'];
    final bosSayisi = dogruKelime.length - _acilanIndeksler.length;
    if (_girilenHarfler.length < bosSayisi) {
      setState(() => _hataMesaji = _text('Lütfen tüm boş kutuları doldur!', 'Fill in all the empty boxes.', 'Fülle alle leeren Felder aus.', 'Rellena todas las casillas vacías.'));
      return;
    }

    final buffer = StringBuffer();
    int ptr = 0;
    for (int i = 0; i < dogruKelime.length; i++) {
      if (_acilanIndeksler.contains(i)) {
        buffer.write(dogruKelime[i]);
      } else {
        buffer.write(_girilenHarfler[ptr++]);
      }
    }

    final girilen = buffer.toString();
    if (girilen != dogruKelime) {
      setState(() {
        _girilenHarfler.clear();
        _hataMesaji = _text('"$girilen" yanlış, tekrar dene!', '“$girilen” is incorrect. Try again!', '„$girilen“ ist nicht richtig. Versuche es erneut!', '«$girilen» no es correcto. ¡Inténtalo de nuevo!');
      });
      return;
    }

    final lettersOpened = _acilanIndeksler.length;
    final int tabanPuan = max(100, (dogruKelime.length - lettersOpened) * 100);

    final gained = await FirebaseFirestore.instance.runTransaction<int?>((tx) async {
      final snap = await tx.get(_roomRef);
      final data = snap.data() ?? {};
      if (!_validRound(data)) return null;
      final state = Map<String, dynamic>.from(data['harfAlState'] ?? {});
      if (state['phase'] != 'playing' || state['round'] != expectedRound ||
          (state['roundEndTime'] as num? ?? 0) < _presence.now.millisecondsSinceEpoch ||
          !MultiplayerRooms.activePlayers(data).contains(widget.oyuncuAdi)) {
        return null;
      }

      final subs = Map<String, dynamic>.from(state['submissions'] ?? {});
      if (subs.containsKey(widget.oyuncuAdi)) return null;

      final int sira = subs.length + 1;
      final int hizBonusu = sira == 1 ? 50 : (sira == 2 ? 25 : 0);
      final int kazanilan = tabanPuan + hizBonusu;

      subs[widget.oyuncuAdi] = {
        'gained': kazanilan,
        'rank': sira,
        'lettersOpened': lettersOpened,
      };

      final scores = Map<String, dynamic>.from(state['scores'] ?? {});
      scores[widget.oyuncuAdi] =
          ((scores[widget.oyuncuAdi] as num?)?.toInt() ?? 0) + kazanilan;

      tx.update(_roomRef, {
        'harfAlState.submissions': subs,
        'harfAlState.scores': scores,
      });
      return kazanilan;
    });
    if (mounted && _arenaState['round'] == expectedRound && gained != null) {
      setState(() {
        _benCevapladim = true;
        _benimTurPuanim = gained;
      });
    }
  }

  Future<void> _finalSonucGoster() async {
    if (_finalGosterildi) return;
    _finalGosterildi = true;

    final scores = Map<String, dynamic>.from(_arenaState['scores'] ?? {});
    final sorted = scores.entries.toList()
      ..sort((a, b) => ((b.value as num?)?.toInt() ?? 0)
          .compareTo((a.value as num?)?.toInt() ?? 0));

    final int myScore = (scores[widget.oyuncuAdi] as num?)?.toInt() ?? 0;
    try {
      await HarfAlEngine.skorKaydet(
        oyuncuAdi: widget.oyuncuAdi,
        kazanilanPuan: myScore,
        isArena: true,
        macId: _roomData?['macId']?.toString() ?? widget.odaKodu,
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
        title: Text(
          _text('🏆 HARF AL FİNAL SIRALAMASI', '🏆 LETTER QUIZ RESULTS', '🏆 BUCHSTABENQUIZ: ENDERGEBNIS', '🏆 RESULTADOS DEL CONCURSO DE LETRAS'),
          textAlign: TextAlign.center,
          style: TextStyle(
              fontWeight: FontWeight.w900, color: koyuMavi, fontSize: 19),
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
                  color: i == 0 ? acikMavi : zeminMavi,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: kenarMavi),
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
                              fontWeight: FontWeight.w900, color: koyuMavi)),
                    ),
                    Text('${e.value} ${_ui.points}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w900, color: anaMavi)),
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
              style: FilledButton.styleFrom(backgroundColor: anaMavi),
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

  @override
  Widget build(BuildContext context) {
    if (_incompatible) {
      return Scaffold(
        appBar: AppBar(title: Text(_text('HARF AL ARENA', 'LETTER QUIZ ARENA', 'BUCHSTABENQUIZ-ARENA', 'ARENA DE LETRAS'))),
        body: Center(
          child: Text(_text('Odanın soru paketi veya soru sırası doğrulanamadı.', 'Could not verify the room’s word pack or question order.', 'Das Wortpaket oder die Fragenreihenfolge konnte nicht geprüft werden.', 'No se pudo verificar el paquete ni el orden de las preguntas.')),
        ),
      );
    }
    if (_roomData == null || _arenaState.isEmpty) {
      return const Scaffold(
        backgroundColor: zeminMavi,
        body: Center(child: CircularProgressIndicator(color: anaMavi)),
      );
    }

    final sorular = List.from(_arenaState['questions'] ?? []);
    final int round = (_arenaState['round'] as num?)?.toInt() ?? 0;
    final String phase = (_arenaState['phase'] ?? 'playing').toString();
    final Map soruMap =
    round < sorular.length ? (sorular[round] as Map) : {};
    final String dogruKelime = (soruMap['kelime'] ?? '').toString();
    final String tanim = (soruMap['tanim'] ?? '').toString();

    final scores = Map<String, dynamic>.from(_arenaState['scores'] ?? {});
    final subs = Map<String, dynamic>.from(_arenaState['submissions'] ?? {});
    final sortedScores = scores.entries.toList()
      ..sort((a, b) => ((b.value as num?)?.toInt() ?? 0)
          .compareTo((a.value as num?)?.toInt() ?? 0));

    final bosIndeksler = List.generate(dogruKelime.length, (i) => i)
        .where((i) => !_acilanIndeksler.contains(i))
        .toList();

    return Scaffold(
      backgroundColor: zeminMavi,
      appBar: AppBar(
        title: Text(
          _text('HARF AL ARENA (${round + 1}/${sorular.length})', 'LETTER QUIZ ARENA (${round + 1}/${sorular.length})', 'BUCHSTABENQUIZ-ARENA (${round + 1}/${sorular.length})', 'ARENA DE LETRAS (${round + 1}/${sorular.length})'),
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
        ),
        centerTitle: true,
        backgroundColor: anaMavi,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Üst Canlı Puan & Süre Şeridi
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
              decoration: const BoxDecoration(
                color: koyuMavi,
                borderRadius:
                BorderRadius.vertical(bottom: Radius.circular(22)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _text('Bilen: ${subs.length}/${sortedScores.length}', 'Solved: ${subs.length}/${sortedScores.length}', 'Gelöst: ${subs.length}/${sortedScores.length}', 'Aciertos: ${subs.length}/${sortedScores.length}'),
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
                          phase == 'playing' ? '⏱ ${_ui.seconds(_kalanSure)}' : _ui.roundOver,
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 13),
                        ),
                      ),
                      Text(
                        _text('Puanın: ${scores[widget.oyuncuAdi] ?? 0}', 'Your score: ${scores[widget.oyuncuAdi] ?? 0}', 'Deine Punkte: ${scores[widget.oyuncuAdi] ?? 0}', 'Tu puntuación: ${scores[widget.oyuncuAdi] ?? 0}'),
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
                            '${i + 1}. ${e.key}: ${e.value}${done ? ' ✓' : ''}',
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
                padding: const EdgeInsets.all(14),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 540),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: kenarMavi),
                      ),
                      child: Column(
                        children: [
                          Text(
                            _text('${dogruKelime.length} HARFLİ KELİME', '${dogruKelime.length}-LETTER WORD', 'WORT MIT ${dogruKelime.length} BUCHSTABEN', 'PALABRA DE ${dogruKelime.length} LETRAS'),
                            style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                color: anaMavi,
                                fontSize: 13),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            tanim,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                                color: koyuMavi),
                          ),
                          const SizedBox(height: 18),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final count = dogruKelime.isNotEmpty
                                  ? dogruKelime.length
                                  : 1;
                              final double gap =
                                  count >= 10 ? 3.5 : (count >= 8 ? 4.5 : 6.0);
                              final double available =
                                  constraints.maxWidth - gap * (count - 1);
                              final double boxW =
                                  (available / count).clamp(20.0, 42.0);
                              final double boxH =
                                  (boxW * 1.18).clamp(32.0, 46.0);
                              final double fontSize =
                                  (boxW * 0.54).clamp(13.0, 19.0);
                              final double radius =
                                  (boxW * 0.24).clamp(6.0, 10.0);

                              return FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: List.generate(dogruKelime.length,
                                      (i) {
                                    final ipucu =
                                        _acilanIndeksler.contains(i);
                                    final bosIdx = bosIndeksler.indexOf(i);
                                    String ch = '';
                                    if (phase == 'round_end' ||
                                        _benCevapladim ||
                                        ipucu) {
                                      ch = dogruKelime[i];
                                    } else if (bosIdx != -1 &&
                                        bosIdx < _girilenHarfler.length) {
                                      ch = _girilenHarfler[bosIdx];
                                    }
                                    return Padding(
                                      padding: EdgeInsets.only(
                                          right: i == dogruKelime.length - 1
                                              ? 0
                                              : gap),
                                      child: Container(
                                        width: boxW,
                                        height: boxH,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color:
                                              ipucu ? acikMavi : zeminMavi,
                                          borderRadius:
                                              BorderRadius.circular(radius),
                                          border: Border.all(
                                              color: ipucu
                                                  ? anaMavi
                                                  : kenarMavi,
                                              width: 1.8),
                                        ),
                                        child: Text(
                                          ch,
                                          style: TextStyle(
                                              fontSize: fontSize,
                                              fontWeight: FontWeight.w900,
                                              color: koyuMavi),
                                        ),
                                      ),
                                    );
                                  }),
                                ),
                              );
                            },
                          ),
                          if (_hataMesaji.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Text(_hataMesaji,
                                style: const TextStyle(
                                    color: Colors.redAccent,
                                    fontWeight: FontWeight.bold)),
                          ],
                          if (_benCevapladim && phase == 'playing') ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDCFCE7),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                _text('Doğru bildin! +$_benimTurPuanim Puan 🎉\nDiğer oyuncular bekleniyor...', 'Correct! +$_benimTurPuanim pts 🎉\nWaiting for the other players…', 'Richtig! +$_benimTurPuanim Pkt. 🎉\nWarte auf die anderen Spieler …', '¡Correcto! +$_benimTurPuanim pts. 🎉\nEsperando a los demás jugadores…'),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF166534)),
                              ),
                            ),
                          ],
                          if (phase == 'playing' && !_benCevapladim) ...[
                            const SizedBox(height: 16),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: anaMavi,
                                side: const BorderSide(color: anaMavi),
                              ),
                              onPressed: () => _harfAl(dogruKelime.length),
                              icon:
                              const Icon(Icons.lightbulb_outline_rounded),
                              label: Text(_text('Harf Al (-100 Puan)', 'Reveal a letter (-100 pts)', 'Buchstaben aufdecken (-100 Pkt.)', 'Revelar letra (-100 pts.)')),
                            ),
                          ],
                          if (phase == 'round_end') ...[
                            const SizedBox(height: 16),
                            Text(
                              _text('Doğru Kelime: $dogruKelime', 'Correct word: $dogruKelime', 'Richtiges Wort: $dogruKelime', 'Palabra correcta: $dogruKelime'),
                              style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: koyuMavi),
                            ),
                            const SizedBox(height: 12),
                            if (_isHost)
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton(
                                  style: FilledButton.styleFrom(
                                      backgroundColor: anaMavi),
                                  onPressed:
                                  _ilerletiliyor ? null : _sonrakiTuraGec,
                                  child: Text(
                                    round + 1 >= sorular.length
                                        ? _ui.finalResults
                                        : _text('Sonraki Soruya Geç', 'Next question', 'Nächste Frage', 'Siguiente pregunta'),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w900),
                                  ),
                                ),
                              )
                            else
                              Text(
                                  _text('Oda kurucusu sonraki soruyu başlatıyor...', 'The host is starting the next question...', 'Der Gastgeber startet die nächste Frage …', 'El anfitrión está iniciando la siguiente pregunta…')),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            if (phase == 'playing' && !_benCevapladim)
              _turkceKlavye(dogruKelime),
          ],
        ),
      ),
    );
  }

  Widget _turkceKlavye(String dogruKelime) => GameLetterKeyboard(
    language: widget.dictionary.options.language,
    rows: HarfAlOptions.keyboard(widget.dictionary.options.language),
    onKey: (key) => _klavyeBas(key, dogruKelime),
    accent: koyuMavi,
    dividerColor: kenarMavi,
    keyColors: (key) => key == 'SİL'
        ? (background: acikMavi, foreground: koyuMavi)
        : (background: zeminMavi, foreground: koyuMavi),
  );
}
