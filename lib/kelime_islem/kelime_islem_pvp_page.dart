// ==========================================
// BÖLÜM 1: KÜTÜPHANELER VE İÇE AKTARMALAR (IMPORTS)
// ==========================================
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../widgets/game_ui_text.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../database_helper.dart';
import 'kelime_islem_dictionary.dart';
import 'kelime_islem_engine.dart';
// ============================================================================
// BÖLÜM 1 SONU
// ============================================================================

// ==========================================
// BÖLÜM 2: ÇOK OYUNCULU (PvP) BİR KELİME BİR İŞLEM SAYFASI
// ==========================================
class KelimeIslemPvpPage extends StatefulWidget {
  final String odaKodu;
  final String oyuncuAdi;
  final String rakipAdi;
  final bool isHost;
  final String language;

  const KelimeIslemPvpPage({
    super.key,
    required this.odaKodu,
    required this.oyuncuAdi,
    required this.rakipAdi,
    required this.isHost,
    this.language = 'tr',
  });

  @override
  State<KelimeIslemPvpPage> createState() => _KelimeIslemPvpPageState();
}
// ============================================================================
// BÖLÜM 2 SONU
// ============================================================================

// ==========================================
// BÖLÜM 3: OYUN DURUMU VE FİRESTORE ODA SENKRONİZASYONU
// ==========================================
class _KelimeIslemPvpPageState extends State<KelimeIslemPvpPage> {
  GameUiText get _ui => GameUiText.of(context);

  // --------------------------------------------------------------------------
  // ALT BÖLÜM 3.1: SABİTLER VE DURUM DEĞİŞKENLERİ
  // --------------------------------------------------------------------------
  static const int totalRounds = 4; // 0,2 -> Kelime | 1,3 -> İşlem
  static const Color purple = Color(0xFF00897B);
  static const Color ink = Color(0xFF0F3D3E);

  late DocumentReference<Map<String, dynamic>> _roomRef;
  StreamSubscription? _roomSub;
  late KelimeIslemDictionary _dictionary;
  String? _matchId;
  String? _packageError;
  Future<List<String>>? _wordSolutions;

  Map<String, dynamic> _gameState = {};
  int _lastSyncedRound = -1;
  bool _roundSubmitted = false;
  bool _isGameOverDialogShown = false;

  int _remainingSeconds = 60;
  Timer? _turnTimer;
  int? _lastEndTime;

  // Kelime Turu Değişkenleri
  final List<int> _secilenTasIndeksleri = [];
  String? _jokerSecilenHarf;
  bool _dogrulaniyor = false;

  // İşlem Turu Değişkenleri
  List<int> _aktifSayilar = [];
  final List<List<int>> _gecmisAdimlar = [];
  final List<String> _yapilanIslemler = [];
  int? _seciliIlkSayiIndeksi;
  String? _seciliOperator;

  AppLocalizations get _l10n => AppLocalizations.of(context)!;

  @override
  void initState() {
    super.initState();
    _roomRef = FirebaseFirestore.instance.collection('odalar').doc(widget.odaKodu);
    _openRoom();
  }

  Future<void> _openRoom() async {
    try {
      final snapshot = await _roomRef.get(const GetOptions(source: Source.server));
      final data = snapshot.data();
      final id = data?['macId'];
      if (data == null || id is! String) throw const FormatException();
      final config = KelimeIslemRoomConfig.read(data);
      _dictionary = await KelimeIslemDictionary.prepare(config.options,
          requiredRevision: config.revision);
      if (!mounted) return;
      _matchId = id;
      if (widget.isHost && data['gameState'] == null) {
        await _prepareAndPushRound(0, 0, 0);
      }
      if (mounted) _listenRoom();
    } catch (_) {
      if (mounted) {
        setState(() => _packageError = _l10n.kelimeIslemRoomPackError);
      }
    }
  }

  @override
  void dispose() {
    _turnTimer?.cancel();
    _roomSub?.cancel();
    super.dispose();
  }

  Future<void> _prepareAndPushRound(int roundIndex, int hostScore, int guestScore) async {
    final bool isKelime = roundIndex % 2 == 0;
    final int duration = isKelime ? 60 : 75;
    final int endTime = DateTime.now().add(Duration(seconds: duration)).millisecondsSinceEpoch;

    if (isKelime) {
      final veri = await _dictionary.round();
      await _roomRef.update({
        'gameState': {
          'round': roundIndex,
          'type': 'kelime',
          'phase': 'playing',
          'hostScore': hostScore,
          'guestScore': guestScore,
          'harfler': veri.harfler,
          'ornekKelime': veri.ornekUzunKelime,
          'hostDone': false,
          'guestDone': false,
          'hostResult': '',
          'guestResult': '',
          'turnEndTime': endTime,
        }
      });
    } else {
      final veri = KelimeIslemEngine.yeniIslemTuruUret();
      await _roomRef.update({
        'gameState': {
          'round': roundIndex,
          'type': 'islem',
          'phase': 'playing',
          'hostScore': hostScore,
          'guestScore': guestScore,
          'sayilar': veri.sayilar,
          'hedefSayi': veri.hedefSayi,
          'cozumYolu': veri.cozumYolu,
          'hostDone': false,
          'guestDone': false,
          'hostResult': '',
          'guestResult': '',
          'turnEndTime': endTime,
        }
      });
    }
  }

  void _listenRoom() {
    _roomSub = _roomRef.snapshots(includeMetadataChanges: true).listen((snap) {
      if (!snap.exists || !mounted || snap.metadata.isFromCache || _packageError != null) return;
      final data = snap.data()!;
      try {
        if (data['macId'] != _matchId ||
            KelimeIslemRoomConfig.read(data).identity != _dictionary.config.identity) {
          throw const FormatException();
        }
      } on FormatException {
        _turnTimer?.cancel();
        setState(() => _packageError = _l10n.kelimeIslemRoomPackChanged);
        return;
      }
      final gs = Map<String, dynamic>.from(data['gameState'] ?? {});
      if (gs.isEmpty) return;

      final int currentRound = gs['round'] ?? 0;
      final String phase = gs['phase'] ?? 'playing';
      final int endTime = gs['turnEndTime'] ?? 0;

      // Yeni tura geçildiyse yerel tahtayı sıfırla
      if (currentRound != _lastSyncedRound) {
        _lastSyncedRound = currentRound;
        _roundSubmitted = false;
        _wordSolutions = null;
        _secilenTasIndeksleri.clear();
        _jokerSecilenHarf = null;
        _gecmisAdimlar.clear();
        _yapilanIslemler.clear();
        _seciliIlkSayiIndeksi = null;
        _seciliOperator = null;
        if (gs['type'] == 'islem') {
          _aktifSayilar = List<int>.from(gs['sayilar'] ?? []);
        }
      }

      setState(() => _gameState = gs);

      if (phase == 'game_over') {
        _turnTimer?.cancel();
        _handleGameOver();
        return;
      }

      // Her iki oyuncu da onayladıysa kurucu turu 'round_end' fazına geçirir
      if (widget.isHost &&
          phase == 'playing' &&
          gs['hostDone'] == true &&
          gs['guestDone'] == true) {
        _roomRef.update({'gameState.phase': 'round_end'});
      }

      if (phase == 'playing' && endTime != 0 && endTime != _lastEndTime) {
        _lastEndTime = endTime;
        _startTurnTimer(endTime);
      } else if (phase != 'playing') {
        _turnTimer?.cancel();
        _lastEndTime = null;
      }
    });
  }

  void _startTurnTimer(int endTimeMs) {
    _turnTimer?.cancel();
    _remainingSeconds = max(0, (endTimeMs - DateTime.now().millisecondsSinceEpoch) ~/ 1000);

    _turnTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final diff = (endTimeMs - DateTime.now().millisecondsSinceEpoch) ~/ 1000;
      setState(() => _remainingSeconds = max(0, diff));

      if (diff <= 0) {
        timer.cancel();
        if (!_roundSubmitted) {
          _submitCurrentTurn(autoSubmit: true);
        }
        if (widget.isHost && diff <= -3 && _gameState['phase'] == 'playing') {
          _roomRef.update({'gameState.phase': 'round_end'});
        }
      }
    });
  }
  // --------------------------------------------------------------------------
  // ALT BÖLÜM 3.2 SONU
  // --------------------------------------------------------------------------

  // --------------------------------------------------------------------------
  // ALT BÖLÜM 3.3: KELİME VE İŞLEM AKSİYONLARI
  // --------------------------------------------------------------------------
  String get _kurulanKelime {
    final List harfler = _gameState['harfler'] ?? [];
    final buffer = StringBuffer();
    for (int idx in _secilenTasIndeksleri) {
      if (idx < harfler.length) {
        String h = harfler[idx].toString();
        buffer.write(h == '★' ? (_jokerSecilenHarf ?? '?') : h);
      }
    }
    return buffer.toString();
  }

  void _harfTasinaDokun(int index) {
    if (_roundSubmitted || _gameState['phase'] != 'playing') return;
    if (_secilenTasIndeksleri.contains(index)) return;
    final List harfler = _gameState['harfler'] ?? [];
    if (harfler[index] == '★') {
      _jokerHarfSeciciAc(index);
    } else {
      setState(() => _secilenTasIndeksleri.add(index));
    }
  }

  void _jokerHarfSeciciAc(int tasIndex) {
    final alfabe = _dictionary.options.alphabet;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _l10n.kelimeIslemChooseJokerLetter,
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: ink),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: alfabe.map((h) {
                return InkWell(
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() {
                      _jokerSecilenHarf = h;
                      _secilenTasIndeksleri.add(tasIndex);
                    });
                  },
                  child: Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0F7F1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: purple),
                    ),
                    child: Text(h, style: const TextStyle(fontWeight: FontWeight.w900, color: purple)),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  void _sayiyaDokun(int index) {
    if (_roundSubmitted || _gameState['phase'] != 'playing') return;

    if (_seciliIlkSayiIndeksi == null || _seciliOperator == null) {
      setState(() {
        _seciliIlkSayiIndeksi = (_seciliIlkSayiIndeksi == index) ? null : index;
      });
      return;
    }

    if (_seciliIlkSayiIndeksi == index) {
      setState(() {
        _seciliIlkSayiIndeksi = null;
        _seciliOperator = null;
      });
      return;
    }

    int a = _aktifSayilar[_seciliIlkSayiIndeksi!];
    int b = _aktifSayilar[index];
    String op = _seciliOperator!;
    int? sonuc;

    if (op == '+') sonuc = a + b;
    else if (op == '-' && a - b > 0) sonuc = a - b;
    else if (op == '×') sonuc = a * b;
    else if (op == '÷' && b != 0 && a % b == 0) sonuc = a ~/ b;

    if (sonuc == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_l10n.kelimeIslemInvalidIntegerOperation),
          duration: const Duration(seconds: 1),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() {
      _gecmisAdimlar.add(List.from(_aktifSayilar));
      _yapilanIslemler.add('$a $op $b = $sonuc');

      int buyuk = max(_seciliIlkSayiIndeksi!, index);
      int kucuk = min(_seciliIlkSayiIndeksi!, index);
      _aktifSayilar.removeAt(buyuk);
      _aktifSayilar.removeAt(kucuk);
      _aktifSayilar.add(sonuc!);

      _seciliIlkSayiIndeksi = null;
      _seciliOperator = null;
    });

    if (sonuc == (_gameState['hedefSayi'] ?? 0)) {
      _submitCurrentTurn();
    }
  }

  Future<void> _submitCurrentTurn({bool autoSubmit = false}) async {
    if (_roundSubmitted || _dogrulaniyor) return;
    setState(() {
      _roundSubmitted = true;
      _dogrulaniyor = true;
    });

    final String type = _gameState['type'] ?? 'kelime';
    int earned = 0;
    String resultSummary = '';

    if (type == 'kelime') {
      final String word = _kurulanKelime;
      if (word.length >= 3 && !word.contains('?')) {
        final bool valid;
        try {
          valid = await _dictionary.accepts(
              word, List<String>.from(_gameState['harfler'] ?? []));
        } catch (_) {
          if (mounted) {
            setState(() => _packageError = _ui.readPackFailed);
          }
          _turnTimer?.cancel();
          return;
        }
        if (valid) {
          earned = word.length == 9 ? 120 : word.length * 10;
          resultSummary = '$word (+$earned)';
        } else {
          resultSummary = _l10n.kelimeIslemPvpInvalidWord(0, word);
        }
      } else {
        resultSummary = _l10n.kelimeIslemPvpNoWord(0);
      }
    } else {
      final int target = _gameState['hedefSayi'] ?? 0;
      if (_aktifSayilar.isNotEmpty) {
        int closest = _aktifSayilar.first;
        int minDiff = (target - closest).abs();
        for (int s in _aktifSayilar) {
          int d = (target - s).abs();
          if (d < minDiff) {
            minDiff = d;
            closest = s;
          }
        }
        if (minDiff == 0) earned = 100;
        else if (minDiff <= 9) earned = (10 - minDiff) * 10;
        resultSummary = '$closest (+$earned)';
      }
    }

    if (!mounted) return;
    setState(() => _dogrulaniyor = false);

    final Map<String, dynamic> updates = {};
    if (widget.isHost) {
      updates['gameState.hostScore'] = FieldValue.increment(earned);
      updates['gameState.hostDone'] = true;
      updates['gameState.hostResult'] = resultSummary;
    } else {
      updates['gameState.guestScore'] = FieldValue.increment(earned);
      updates['gameState.guestDone'] = true;
      updates['gameState.guestResult'] = resultSummary;
    }

    await _roomRef.update(updates);
  }

  Future<void> _nextRound() async {
    if (!widget.isHost) return;
    final int currentRound = _gameState['round'] ?? 0;
    final int nextRound = currentRound + 1;

    if (nextRound >= totalRounds) {
      await _roomRef.update({'gameState.phase': 'game_over'});
    } else {
      final int hostScore = _gameState['hostScore'] ?? 0;
      final int guestScore = _gameState['guestScore'] ?? 0;
      await _prepareAndPushRound(nextRound, hostScore, guestScore);
    }
  }

  void _handleGameOver() async {
    if (_isGameOverDialogShown) return;
    _isGameOverDialogShown = true;

    final int hostScore = _gameState['hostScore'] ?? 0;
    final int guestScore = _gameState['guestScore'] ?? 0;
    final int myScore = widget.isHost ? hostScore : guestScore;
    final int oppScore = widget.isHost ? guestScore : hostScore;

    if (myScore > 0 || oppScore > 0) {
      await DatabaseHelper.instance.saveKelimeIslemScore(
        oyuncuAdi: widget.oyuncuAdi,
        macId: 'ki_pvp_${widget.odaKodu}',
        puan: myScore,
        isPvp: true,
        kazandi: myScore == oppScore ? null : (myScore > oppScore),
      );
    }

    String msg;
    if (myScore > oppScore) {
      msg = _l10n.kelimeIslemPvpWin(myScore);
    } else if (myScore < oppScore) {
      msg = _l10n.kelimeIslemPvpLoss(myScore);
    } else {
      msg = _l10n.kelimeIslemPvpTie(myScore);
    }

    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: const Color(0xFFF7FCFB),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(_l10n.kelimeIslemMatchOver,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w900, color: ink, fontSize: 24)),
        content: Text(msg,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: purple)),
        actions: [
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: purple, padding: const EdgeInsets.symmetric(vertical: 14)),
              onPressed: () {
                Navigator.pop(dialogCtx);
                Navigator.pop(context);
              },
              child: Text(_l10n.kelimeIslemBackToLobby, style: const TextStyle(fontWeight: FontWeight.w900)),
            ),
          ),
        ],
      ),
    );
  }
  // --------------------------------------------------------------------------
  // ALT BÖLÜM 3.3 SONU
  // --------------------------------------------------------------------------
// ============================================================================
// BÖLÜM 3 SONU
// ============================================================================

// ==========================================
// BÖLÜM 4: EKRAN ARAYÜZÜ (BUILD METODU)
// ==========================================
  @override
  Widget build(BuildContext context) {
    if (_packageError != null) {
      return Scaffold(
        appBar: AppBar(title: Text(_l10n.kelimeIslemHeader)),
        body: Center(child: Text(_packageError!)),
      );
    }
    if (_gameState.isEmpty) {
      return const Scaffold(
        backgroundColor: Color(0xFFF2FBF9),
        body: Center(child: CircularProgressIndicator(color: purple)),
      );
    }

    final int round = _gameState['round'] ?? 0;
    final String phase = _gameState['phase'] ?? 'playing';
    final String type = _gameState['type'] ?? 'kelime';
    final int hostScore = _gameState['hostScore'] ?? 0;
    final int guestScore = _gameState['guestScore'] ?? 0;

    final int myScore = widget.isHost ? hostScore : guestScore;
    final int oppScore = widget.isHost ? guestScore : hostScore;
    final String myRes = widget.isHost ? (_gameState['hostResult'] ?? '') : (_gameState['guestResult'] ?? '');
    final String oppRes = widget.isHost ? (_gameState['guestResult'] ?? '') : (_gameState['hostResult'] ?? '');

    final letters = List<String>.from(_gameState['harfler'] ?? []);

    return Scaffold(
      backgroundColor: const Color(0xFFF2FBF9),
      appBar: AppBar(
        title: Text(
          '${_l10n.kelimeIslemHeader} (${round + 1}/$totalRounds)',
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF00A884),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Üst Skor Çubuğu
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 18),
              decoration: const BoxDecoration(
                color: Color(0xFF00695C),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    children: [
                      Text(widget.oyuncuAdi, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                      Text('$myScore', style: const TextStyle(color: Colors.amber, fontSize: 22, fontWeight: FontWeight.w900)),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(14)),
                    child: Text(
                      phase == 'playing' ? '⏱ ${_ui.seconds(_remainingSeconds)}' : _ui.roundOver,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14),
                    ),
                  ),
                  Column(
                    children: [
                      Text(widget.rakipAdi, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                      Text('$oppScore', style: const TextStyle(color: Colors.amber, fontSize: 22, fontWeight: FontWeight.w900)),
                    ],
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(14),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Column(
                      children: [
                        if (type == 'kelime') _buildKelimeBoard() else _buildIslemBoard(),

                        if (_roundSubmitted && phase == 'playing') ...[
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFFD1F2EB),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: purple)),
                                const SizedBox(width: 10),
                                Text(
                                  _l10n.kelimeIslemWaitingForPlayer(widget.rakipAdi),
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: ink),
                                ),
                              ],
                            ),
                          ),
                        ],

                        if (phase == 'round_end') ...[
                          const SizedBox(height: 14),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: purple, width: 1.5),
                            ),
                            child: Column(
                              children: [
                                Text(_l10n.kelimeIslemRoundResults,
                                    style: const TextStyle(fontWeight: FontWeight.w900, color: purple, fontSize: 15)),
                                const SizedBox(height: 10),
                                Text('${widget.oyuncuAdi}: $myRes', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                const SizedBox(height: 4),
                                Text('${widget.rakipAdi}: $oppRes', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                const SizedBox(height: 10),
                                if (type == 'kelime' && letters.isNotEmpty)
                                  FutureBuilder<List<String>>(
                                    future: _wordSolutions ??= _dictionary.solutions(letters),
                                    builder: (context, snapshot) {
                                      if (!snapshot.hasData || snapshot.data!.isEmpty) {
                                        return Text(
                                          _l10n.kelimeIslemExampleWord((_gameState['ornekKelime'] ?? '').toString()),
                                          textAlign: TextAlign.center,
                                          style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
                                        );
                                      }
                                      final ornekKelimeler = snapshot.data!;
                                      return Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.all(10),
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
                                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                                  decoration: BoxDecoration(
                                                    color: Colors.white,
                                                    borderRadius: BorderRadius.circular(10),
                                                    border: Border.all(color: const Color(0xFF80CBC4)),
                                                  ),
                                                  child: Text(
                                                    '$kelime (${kelime.length})',
                                                    style: const TextStyle(
                                                      fontSize: 12,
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
                                  )
                                else
                                  Text(
                                    _l10n.kelimeIslemExampleSolution(_gameState['cozumYolu'].toString()),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
                                  ),
                                const SizedBox(height: 14),
                                if (widget.isHost)
                                  SizedBox(
                                    width: double.infinity,
                                    child: FilledButton(
                                      style: FilledButton.styleFrom(backgroundColor: purple, padding: const EdgeInsets.symmetric(vertical: 14)),
                                      onPressed: _nextRound,
                                      child: Text(
                                        round + 1 == totalRounds ? _l10n.kelimeIslemFinishMatch : _l10n.kelimeIslemNextRound,
                                        style: const TextStyle(fontWeight: FontWeight.w900),
                                      ),
                                    ),
                                  )
                                else
                                  Text(
                                    _l10n.kelimeIslemWaitingForNextRound,
                                    style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKelimeBoard() {
    final List harfler = _gameState['harfler'] ?? [];
    final String kelime = _kurulanKelime;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFB2DFDB)),
      ),
      child: Column(
        children: [
          Text(_l10n.kelimeIslemWordRound, style: const TextStyle(fontWeight: FontWeight.w900, color: purple)),
          Text(_l10n.kelimeIslemWordGoal, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 54),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F8F5),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF80CBC4)),
            ),
            child: Center(
              child: Text(
                kelime.isEmpty ? _l10n.kelimeIslemWordHint : kelime,
                style: TextStyle(fontSize: kelime.isEmpty ? 14 : 24, fontWeight: FontWeight.w900, letterSpacing: 2, color: ink),
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (!_roundSubmitted && _gameState['phase'] == 'playing') ...[
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _secilenTasIndeksleri.isEmpty
                        ? null
                        : () {
                      setState(() {
                        int son = _secilenTasIndeksleri.removeLast();
                        if (harfler[son] == '★') _jokerSecilenHarf = null;
                      });
                    },
                    icon: const Icon(Icons.backspace_outlined, size: 18),
                    label: Text(_l10n.kelimeIslemUndo),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFF16A34A), minimumSize: const Size(0, 48)),
                    onPressed: _dogrulaniyor ? null : () => _submitCurrentTurn(),
                    icon: const Icon(Icons.check_circle_outline_rounded),
                    label: Text(_l10n.kelimeIslemConfirmWord, style: const TextStyle(fontWeight: FontWeight.w900)),
                  ),
                ),
              ],
            ),
          ],
          if (!_roundSubmitted && _gameState['phase'] == 'playing')
            const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: List.generate(harfler.length, (i) {
              final bool used = _secilenTasIndeksleri.contains(i);
              final bool isJoker = harfler[i] == '★';
              return GestureDetector(
                onTap: () => _harfTasinaDokun(i),
                child: Container(
                  width: 56,
                  height: 60,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: used ? Colors.grey.shade200 : (isJoker ? const Color(0xFFFEF3C7) : const Color(0xFFE0F7F1)),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: used ? Colors.grey.shade300 : (isJoker ? const Color(0xFFF59E0B) : purple), width: 1.6),
                  ),
                  child: Text(
                    harfler[i].toString(),
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: used ? Colors.grey : ink),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildIslemBoard() {
    final int hedef = _gameState['hedefSayi'] ?? 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFB2DFDB)),
      ),
      child: Column(
        children: [
          Text(_l10n.kelimeIslemNumberRound, style: const TextStyle(fontWeight: FontWeight.w900, color: purple)),
          Text(_l10n.kelimeIslemNumberGoal, textAlign: TextAlign.center),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 10),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF00BFA5), Color(0xFF00695C)]),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Text(_l10n.kelimeIslemTarget, style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold)),
                Text('$hedef', style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (!_roundSubmitted && _gameState['phase'] == 'playing') ...[
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _gecmisAdimlar.isEmpty
                        ? null
                        : () {
                      setState(() {
                        _aktifSayilar = _gecmisAdimlar.removeLast();
                        _yapilanIslemler.removeLast();
                        _seciliIlkSayiIndeksi = null;
                        _seciliOperator = null;
                      });
                    },
                    icon: const Icon(Icons.undo_rounded, size: 18),
                    label: Text(_l10n.kelimeIslemUndo),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFF16A34A), minimumSize: const Size(0, 48)),
                    onPressed: () => _submitCurrentTurn(),
                    icon: const Icon(Icons.check_circle_outline_rounded),
                    label: Text(_l10n.kelimeIslemConfirmResult, style: const TextStyle(fontWeight: FontWeight.w900)),
                  ),
                ),
              ],
            ),
          ],
          if (!_roundSubmitted && _gameState['phase'] == 'playing')
            const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: List.generate(_aktifSayilar.length, (i) {
              final bool secili = _seciliIlkSayiIndeksi == i;
              return GestureDetector(
                onTap: () => _sayiyaDokun(i),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  decoration: BoxDecoration(
                    color: secili ? const Color(0xFFFEF3C7) : const Color(0xFFE0F7F1),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: secili ? const Color(0xFFF59E0B) : purple, width: secili ? 2.2 : 1.5),
                  ),
                  child: Text('${_aktifSayilar[i]}', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: ink)),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          if (!_roundSubmitted && _gameState['phase'] == 'playing')
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: ['+', '-', '×', '÷'].map((op) {
                final bool secili = _seciliOperator == op;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: InkWell(
                    onTap: _seciliIlkSayiIndeksi == null ? null : () => setState(() => _seciliOperator = op),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 48,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: secili ? purple : const Color(0xFFE8F8F5),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: purple, width: 1.5),
                      ),
                      child: Text(op, style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: secili ? Colors.white : purple)),
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
// ============================================================================
// BÖLÜM 4 SONU
// ============================================================================
}
// ============================================================================
// DOSYA SONU
// ============================================================================
