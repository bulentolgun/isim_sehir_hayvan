// ============================================================================
// BÖLÜM 1: KÜTÜPHANELER VE SINIF TANIMLAMASI
// ============================================================================
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../database/database_manifest.dart';
import '../widgets/game_ui_text.dart';
import 'hangman_keyboard.dart';
import 'hangman_painter.dart';
import 'hangman_word_service.dart';
import '../database_helper.dart';

class HangmanPvpPage extends StatefulWidget {
  final String odaKodu;
  final String oyuncuAdi;
  final String rakipAdi;
  final bool isHost;
  final String language;

  const HangmanPvpPage({
    super.key,
    required this.odaKodu,
    required this.oyuncuAdi,
    required this.rakipAdi,
    required this.isHost,
    this.language = 'tr',
  });

  @override
  State<HangmanPvpPage> createState() => _HangmanPvpPageState();
}
// ============================================================================
// BÖLÜM 1 SONU
// ============================================================================

// ============================================================================
// BÖLÜM 2: OYUN DURUMU VE FİRESTORE DİNLEYİCİLERİ
// ============================================================================
class _HangmanPvpPageState extends State<HangmanPvpPage> {
  static const int maxMistakes = 6;
  static const int totalTurns = 6;
  static const int turnDurationSeconds = 90;
  static const Color purple = Color(0xFF6D28D9);
  static const Color ink = Color(0xFF332454);

  late DocumentReference _roomRef;
  StreamSubscription? _roomSub;

  Map? _roomData;
  Map _gameState = {};
  List _candidateWords = [];
  bool _loadingCandidates = false;
  bool _isGameOverDialogShown = false;

  int _remainingSeconds = turnDurationSeconds;
  Timer? _turnTimer;
  int? _lastEndTime;
  bool _isSubmittingWord = false;
  bool _isAdvancingTurn = false;

  String t(String tr, String en, String de, String es) =>
      DatabaseLanguage.fromCode(widget.language).text(tr, en, de, es);

  List<String> get _alphabet {
    if (widget.language == 'en') {
      return 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'.split('');
    } else if (widget.language == 'de') {
      return 'ABCDEFGHIJKLMNOPQRSTUVWXYZÄÖÜ'.split('');
    } else if (widget.language == 'es') {
      return 'ABCDEFGHIJKLMNOPQRSTUVWXYZÑ'.split('');
    }
    return 'ABCÇDEFGĞHIİJKLMNOÖPRSŞTUÜVYZ'.split('');
  }

  @override
  void initState() {
    super.initState();
    _roomRef = FirebaseFirestore.instance.collection('odalar').doc(widget.odaKodu);
    _initRoomGameState();
    _listenRoom();
    _fetchCandidateWords();
  }

  Future<void> _initRoomGameState() async {
    if (!widget.isHost) return;
    final snap = await _roomRef.get();
    final data = snap.data() as Map?;
    if (data != null && data['gameState'] == null) {
      await _roomRef.update({
        'gameState': {
          'turnCount': 0,
          'phase': 'selecting',
          'hostScore': 0,
          'guestScore': 0,
          'selectedWord': null,
          'selectedCategory': '',
          'guessedLetters': [],
          'mistakes': 0,
          'turnEndTime': 0,
        }
      });
    }
  }

  void _listenRoom() {
    _roomSub = _roomRef.snapshots().listen((snapshot) {
      if (!snapshot.exists || !mounted) return;
      final data = snapshot.data() as Map;
      final gs = Map.from(data['gameState'] ?? {});

      setState(() {
        _roomData = data;
        _gameState = gs;
      });

      final String phase = gs['phase'] ?? 'selecting';
      final int currentEndTime = gs['turnEndTime'] ?? 0;

      if (phase == 'game_over') {
        _turnTimer?.cancel();
        _handleGameOver();
      } else if (phase == 'guessing' && currentEndTime != 0 && currentEndTime != _lastEndTime) {
        _lastEndTime = currentEndTime;
        _startTurnTimer(currentEndTime);
      } else if (phase != 'guessing') {
        _turnTimer?.cancel();
        _lastEndTime = null;
        if (mounted) setState(() => _remainingSeconds = turnDurationSeconds);
      }
    });
  }

  Future<void> _fetchCandidateWords() async {
    setState(() => _loadingCandidates = true);
    final words = await HangmanWordService.getWordsForLanguage(widget.language, count: 10);
    if (!mounted) return;
    setState(() {
      _candidateWords = words;
      _loadingCandidates = false;
    });
  }

  @override
  void dispose() {
    _turnTimer?.cancel();
    _roomSub?.cancel();
    super.dispose();
  }
// ============================================================================
// BÖLÜM 2 SONU
// ============================================================================

// ============================================================================
// BÖLÜM 3: OYUN AKSİYONLARI (KELİME SEÇME, HARF TAHMİNİ, ZAMANLAYICI)
// ============================================================================
  // ALT BÖLÜM 3.1: KELİME SEÇİMİ - ÇİFT TIKLAMAYA KARŞI KORUMA
  Future<void> _selectWord(HangmanWord hw) async {
    if (_isSubmittingWord || _gameState['phase'] != 'selecting') return;
    final int turn = (_gameState['turnCount'] as num?)?.toInt() ?? 0;
    final bool hostSets = turn.isEven;
    if (widget.isHost != hostSets) return;

    setState(() => _isSubmittingWord = true);
    try {
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final snap = await transaction.get(_roomRef);
        final room = snap.data() as Map? ?? {};
        final state = Map.from(room['gameState'] ?? {});
        if (state['phase'] != 'selecting' || state['turnCount'] != turn) return;
        transaction.update(_roomRef, {
          'gameState.selectedWord': hw.word,
          'gameState.selectedCategory': hw.category,
          'gameState.guessedLetters': <String>[],
          'gameState.mistakes': 0,
          'gameState.phase': 'guessing',
          'gameState.turnEndTime': DateTime.now()
              .add(const Duration(seconds: turnDurationSeconds))
              .millisecondsSinceEpoch,
        });
      });
    } finally {
      if (mounted) setState(() => _isSubmittingWord = false);
    }
  }

  // ALT BÖLÜM 3.2: GERİ SAYIMI 90'DAN BAŞLAT
  int _secondsLeft(int endTimeMs) {
    final remainingMs = endTimeMs - DateTime.now().millisecondsSinceEpoch;
    return (remainingMs / 1000).ceil().clamp(0, turnDurationSeconds).toInt();
  }

  void _startTurnTimer(int endTimeMs) {
    _turnTimer?.cancel();
    setState(() => _remainingSeconds = _secondsLeft(endTimeMs));

    _turnTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final diff = _secondsLeft(endTimeMs);
      setState(() => _remainingSeconds = diff);

      if (diff <= 0) {
        timer.cancel();
        final int turnCount = _gameState['turnCount'] ?? 0;
        final bool isHostSetter = (turnCount % 2 == 0);
        final bool isMyGuess = widget.isHost ? !isHostSetter : isHostSetter;

        if (isMyGuess && _gameState['phase'] == 'guessing') {
          _timeUp();
        }
      }
    });
  }

  // ALT BÖLÜM 3.3: SÜRE BİTİMİ - TEK SEFERLİK GÜNCELLEME
  Future<void> _timeUp() async {
    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final snap = await transaction.get(_roomRef);
      final room = snap.data() as Map? ?? {};
      final state = Map.from(room['gameState'] ?? {});
      if (state['phase'] != 'guessing') return;
      final endTime = (state['turnEndTime'] as num?)?.toInt() ?? 0;
      if (endTime == 0 || DateTime.now().millisecondsSinceEpoch < endTime) return;
      transaction.update(_roomRef, {
        'gameState.mistakes': maxMistakes,
        'gameState.phase': 'turn_end',
      });
    });
  }

  // ALT BÖLÜM 3.4: TAHMİN - İKİ CİHAZDA PUAN KAYBINI ÖNLE
  Future<void> _guessLetter(String letter, bool isMyTurnToGuess) async {
    if (!isMyTurnToGuess || _gameState['phase'] != 'guessing') return;
    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final snap = await transaction.get(_roomRef);
      final room = snap.data() as Map? ?? {};
      final state = Map.from(room['gameState'] ?? {});
      if (state['phase'] != 'guessing') return;

      final turn = (state['turnCount'] as num?)?.toInt() ?? 0;
      final hostGuesses = turn.isOdd;
      if (widget.isHost != hostGuesses) return;

      final endTime = (state['turnEndTime'] as num?)?.toInt() ?? 0;
      if (endTime == 0 || DateTime.now().millisecondsSinceEpoch >= endTime) return;

      final guessed = List<String>.from(state['guessedLetters'] ?? []);
      if (guessed.contains(letter)) return;
      final targetWord = (state['selectedWord'] ?? '').toString();
      if (targetWord.isEmpty) return;

      int mistakes = (state['mistakes'] as num?)?.toInt() ?? 0;
      final scoreKey = widget.isHost ? 'hostScore' : 'guestScore';
      int score = (state[scoreKey] as num?)?.toInt() ?? 0;
      guessed.add(letter);

      if (targetWord.contains(letter)) {
        score += targetWord.split('').where((c) => c == letter).length * 10;
      } else {
        score = max(0, score - 5);
        mistakes++;
      }

      final complete = targetWord.split('').every(guessed.contains);
      if (complete) score += 40;
      transaction.update(_roomRef, {
        'gameState.guessedLetters': guessed,
        'gameState.mistakes': mistakes,
        'gameState.$scoreKey': score,
        'gameState.phase': complete || mistakes >= maxMistakes
            ? 'turn_end'
            : 'guessing',
      });
    });
  }

  // ALT BÖLÜM 3.5: SONRAKİ TURA GÜVENLİ GEÇİŞ
  Future<void> _nextTurn() async {
    if (!widget.isHost || _isAdvancingTurn) return;
    setState(() => _isAdvancingTurn = true);
    try {
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final snap = await transaction.get(_roomRef);
        final room = snap.data() as Map? ?? {};
        final state = Map.from(room['gameState'] ?? {});
        if (state['phase'] != 'turn_end') return;
        final nextTurn = ((state['turnCount'] as num?)?.toInt() ?? 0) + 1;
        if (nextTurn >= totalTurns) {
          transaction.update(_roomRef, {'gameState.phase': 'game_over'});
        } else {
          transaction.update(_roomRef, {
            'gameState.turnCount': nextTurn,
            'gameState.phase': 'selecting',
            'gameState.selectedWord': null,
            'gameState.selectedCategory': '',
            'gameState.guessedLetters': <String>[],
            'gameState.mistakes': 0,
            'gameState.turnEndTime': 0,
          });
        }
      });
      await _fetchCandidateWords();
    } finally {
      if (mounted) setState(() => _isAdvancingTurn = false);
    }
  }

  void _handleGameOver() async {
    if (_isGameOverDialogShown) return;
    _isGameOverDialogShown = true;

    final int hostScore = _gameState['hostScore'] ?? 0;
    final int guestScore = _gameState['guestScore'] ?? 0;
    final int myScore = widget.isHost ? hostScore : guestScore;
    final int oppScore = widget.isHost ? guestScore : hostScore;

    // ALT BÖLÜM 3.6: Adam Asmaca PvP puanı ayrı koleksiyona yazılır.
    // Aynı maç, yeniden açıldığında ikinci kez puan kazandırmaz.
    try {
      await DatabaseHelper.instance.saveHangmanScore(
        oyuncuAdi: widget.oyuncuAdi,
        macId: 'pvp_${widget.odaKodu}',
        puan: myScore,
        isPvp: true,
        kazandi: myScore == oppScore ? null : myScore > oppScore,
      );
    } catch (error) {
      debugPrint('[HANGMAN PVP] Puan kaydedilemedi: $error');
    }

    String resultText;
    if (myScore > oppScore) {
      resultText = t('Tebrikler, Kazandın! 🏆\n+$myScore Puan', 'You Won! 🏆\n+$myScore Points', 'Du hast gewonnen! 🏆\n+$myScore Punkte', '¡Has ganado! 🏆\n+$myScore puntos');
    } else if (myScore < oppScore) {
      resultText = t('Rakibin Kazandı! 😢\nPuanın: $myScore', 'Opponent Won! 😢\nYour Score: $myScore', 'Dein Gegner hat gewonnen! 😢\nDeine Punkte: $myScore', '¡Tu rival ha ganado! 😢\nTus puntos: $myScore');
    } else {
      resultText = t('Berabere! 🤝\nPuan: $myScore', 'It\'s a Tie! 🤝\nScore: $myScore', 'Unentschieden! 🤝\nPunkte: $myScore', '¡Empate! 🤝\nPuntos: $myScore');
    }

    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: const Color(0xFFFAF9FF),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(t('MAÇ BİTTİ!', 'MATCH OVER!', 'PARTIE BEENDET!', '¡PARTIDA TERMINADA!'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w900, color: ink, fontSize: 24)),
        content: Text(resultText,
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
              child: Text(t('Lobiye Dön', 'Back to Lobby', 'Zur Lobby', 'Volver a la sala'), style: const TextStyle(fontWeight: FontWeight.w900)),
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
// BÖLÜM 4: ARAYÜZ BİLEŞENLERİ VE EKRAN İNŞASI (BUILD)
// ============================================================================
  // ALT BÖLÜM 4.1: UZUN KELİMELER DAHİL TEK SATIRDA YAN YANA HARF KUTULARI
  Widget _wordTiles(
      String word,
      List<String> guessed,
      bool isSetterView,
      bool isTurnEnd,
      double width,
      ) {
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
          final bool isGuessedByOpponent = guessed.contains(c);
          final bool shown = isGuessedByOpponent || isSetterView || isTurnEnd;

          Color bgColor;
          Color borderColor;
          Color textColor;

          if (isSetterView) {
            if (isGuessedByOpponent) {
              bgColor = const Color(0xFFDCFCE7); // Rakip bildi -> Canlı Yeşil
              borderColor = const Color(0xFF22C55E);
              textColor = const Color(0xFF15803D);
            } else {
              bgColor = const Color(0xFFF3E8FF); // Henüz bilinmedi -> Açık Mor
              borderColor = const Color(0xFFD8B4FE);
              textColor = ink;
            }
          } else {
            bgColor = shown ? const Color(0xFFF1EAFE) : const Color(0xFFF7F3FF);
            borderColor = shown ? const Color(0xFFBBA3F6) : const Color(0xFFE6D9FB);
            textColor = ink;
          }

          return AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutBack,
            margin: EdgeInsets.only(right: i == chars.length - 1 ? 0 : spacing),
            width: tileWidth,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(
                color: borderColor,
                width: isGuessedByOpponent && isSetterView ? 2.0 : 1.5,
              ),
            ),
            child: Text(
              shown ? c : '',
              style: TextStyle(
                fontSize: tileWidth < 28 ? 14 : 19,
                fontWeight: FontWeight.w900,
                color: textColor,
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _keyboard(String targetWord, List<String> guessed, bool enabled) => HangmanKeyboard(
    letters: _alphabet,
    borderColor: const Color(0xFFF0E8FC),
    buildKey: (letter, fontSize) {
      final used = guessed.contains(letter);
      final correct = targetWord.contains(letter);

      return Material(
        color: used ? (correct ? const Color(0xFFDCFCE7) : const Color(0xFFF0ECF5)) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: (used || !enabled) ? null : () => _guessLetter(letter, enabled),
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
                    : (enabled ? purple : Colors.grey.shade400),
              ),
            ),
          ),
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    if (_roomData == null || _gameState.isEmpty) {
      return const Scaffold(
        backgroundColor: Color(0xFFF9F6FF),
        body: Center(child: CircularProgressIndicator(color: purple)),
      );
    }

    final int turnCount = _gameState['turnCount'] ?? 0;
    final String phase = _gameState['phase'] ?? 'selecting';
    final int hostScore = _gameState['hostScore'] ?? 0;
    final int guestScore = _gameState['guestScore'] ?? 0;

    final bool isHostSetter = (turnCount % 2 == 0);
    final bool isMyTurnToSet = widget.isHost ? isHostSetter : !isHostSetter;
    final bool isMyTurnToGuess = !isMyTurnToSet;

    final String myName = widget.oyuncuAdi;
    final String oppName = widget.rakipAdi.isEmpty ? t('Rakip', 'Opponent', 'Gegner', 'Rival') : widget.rakipAdi;
    final int myScore = widget.isHost ? hostScore : guestScore;
    final int oppScore = widget.isHost ? guestScore : hostScore;

    return Scaffold(
      backgroundColor: const Color(0xFFF9F6FF),
      appBar: AppBar(
        toolbarHeight: 50,
        title: Text(
          '${t('ADAM ASMACA', 'HANGMAN', 'GALGENMÄNNCHEN', 'AHORCADO')} (${turnCount + 1}/$totalTurns)',
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF7B2FCB),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 10),
              decoration: const BoxDecoration(
                color: Color(0xFF6A1B9A),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: _scoreLabel(myName, myScore),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(14)),
                    child: Text(
                      phase == 'selecting'
                          ? t('Kelime Seçimi', 'Selecting Word', 'Wortauswahl', 'Selección de palabra')
                          : (phase == 'guessing'
                              ? '⏱ ${GameUiText(DatabaseLanguage.fromCode(widget.language)).seconds(_remainingSeconds)}'
                              : t('Tur Bitti', 'Round Over', 'Runde beendet', 'Ronda terminada')),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12),
                    ),
                  ),
                  Expanded(
                    child: _scoreLabel(oppName, oppScore),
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
                    child: _buildPhaseBody(
                      phase, isMyTurnToSet, isMyTurnToGuess, oppName,
                      drawingHeight: (viewport.maxHeight - 130).clamp(24.0, 174.0),
                    ),
                  ),
                ),
              )),
            ),
            if (phase == 'guessing')
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 7),
                child: _keyboard(
                  (_gameState['selectedWord'] ?? '').toString(),
                  List<String>.from(_gameState['guessedLetters'] ?? []),
                  isMyTurnToGuess,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _scoreLabel(String name, int score) => Column(
    children: [
      Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
      Text('$score', style: const TextStyle(color: Colors.amber, fontSize: 16, fontWeight: FontWeight.w900)),
    ],
  );

  Widget _buildPhaseBody(String phase, bool isMyTurnToSet, bool isMyTurnToGuess, String oppName, {
    required double drawingHeight,
  }) {
    if (phase == 'selecting') {
      if (isMyTurnToSet) {
        return Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    t('Rakibin için bir kelime seç:', 'Pick a word for your opponent:', 'Wähle ein Wort für deinen Gegner:', 'Elige una palabra para tu rival:'),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: ink),
                  ),
                ),
                TextButton.icon(
                  onPressed: _loadingCandidates ? null : _fetchCandidateWords,
                  icon: const Icon(Icons.refresh_rounded, color: purple),
                  label: Text(t('Yenile', 'Refresh', 'Aktualisieren', 'Actualizar'), style: const TextStyle(color: purple, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (_loadingCandidates)
              const Padding(
                padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(color: purple),
              )
            else
              ..._candidateWords.map((hw) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                elevation: 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: Color(0xFFEDE4FF)),
                ),
                child: ListTile(
                  title: Text(hw.word, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: ink)),
                  subtitle: Text('${t('Kategori', 'Category', 'Kategorie', 'Categoría')}: ${hw.category}',
                      style: const TextStyle(color: Color(0xFF77688E), fontWeight: FontWeight.w600)),
                  trailing: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: purple),
                    onPressed: _isSubmittingWord ? null : () => _selectWord(hw),
                    child: Text(t('Seç', 'Select', 'Auswählen', 'Elegir'), style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              )),
          ],
        );
      } else {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 60),
          child: Column(
            children: [
              const CircularProgressIndicator(color: purple),
              const SizedBox(height: 20),
              Text(
                t('$oppName senin için kelime seçiyor...\nHazır ol!', '$oppName is picking a word for you...\nGet ready!', '$oppName wählt ein Wort für dich aus …\nMach dich bereit!', '$oppName está eligiendo una palabra para ti…\n¡Prepárate!'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: ink),
              ),
            ],
          ),
        );
      }
    }

    if (phase == 'guessing' || phase == 'turn_end') {
      final int mistakes = _gameState['mistakes'] ?? 0;
      final List<String> guessed = List<String>.from(_gameState['guessedLetters'] ?? []);
      final String targetWord = (_gameState['selectedWord'] ?? '').toString();
      final String category = (_gameState['selectedCategory'] ?? '').toString();
      final bool isTurnEnd = phase == 'turn_end';
      final bool isSetterView = !isMyTurnToGuess;

      return LayoutBuilder(
        builder: (context, constraints) => Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFF0E8FC)),
              ),
              child: Column(
                children: [
                  Text(
                    isMyTurnToGuess
                        ? t('Sıra Sende: Kelimeyi Bul!', 'Your Turn: Guess the Word!', 'Du bist dran: Errate das Wort!', '¡Te toca adivinar la palabra!')
                        : t('$oppName Tahmin Ediyor (Yeşiller Bilinen Harfler)', '$oppName is Guessing (Green = Guessed)', '$oppName rät. Richtige Buchstaben sind grün.', '$oppName está adivinando. Las letras acertadas están en verde.'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: purple),
                  ),
                  const SizedBox(height: 4),
                  Text('${t('KATEGORİ', 'CATEGORY', 'KATEGORIE', 'CATEGORÍA')}: $category',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF77688E))),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      width: double.infinity,
                      height: drawingHeight,
                      color: const Color(0xFFF7F1FF),
                      child: CustomPaint(
                        painter: HangmanPainter(mistakes: mistakes),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  _wordTiles(targetWord, guessed, isSetterView, isTurnEnd, constraints.maxWidth),
                ],
              ),
            ),
            if (isTurnEnd) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: mistakes >= maxMistakes ? const Color(0xFFFFE8ED) : const Color(0xFFE7F9EE),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    Text(
                      mistakes >= maxMistakes
                          ? t('Adam Asıldı! Kelime: $targetWord', 'Hanged! Word: $targetWord', 'Verloren! Das Wort war: $targetWord', '¡Perdiste! La palabra era: $targetWord')
                          : t('Kelime Bulundu! 🎉', 'Word Solved! 🎉', 'Wort erraten! 🎉', '¡Palabra resuelta! 🎉'),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: mistakes >= maxMistakes ? const Color(0xFFBE123C) : const Color(0xFF166534),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (widget.isHost)
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          style: FilledButton.styleFrom(backgroundColor: purple, padding: const EdgeInsets.symmetric(vertical: 14)),
                          onPressed: _isAdvancingTurn ? null : _nextTurn,
                          child: Text(t('Sonraki Tura Geç', 'Next Turn', 'Nächster Zug', 'Siguiente turno'), style: const TextStyle(fontWeight: FontWeight.w900)),
                        ),
                      )
                    else
                      Text(
                        t('Oda kurucusunun sonraki tura geçmesi bekleniyor...', 'Waiting for host to start next turn...', 'Warte darauf, dass der Gastgeber den nächsten Zug startet …', 'Esperando a que el anfitrión inicie el siguiente turno…'),
                        style: const TextStyle(color: Color(0xFF77688E), fontWeight: FontWeight.bold),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }
// ============================================================================
// BÖLÜM 4 SONU
// ============================================================================
}
// ============================================================================
// DOSYA SONU
// ============================================================================
