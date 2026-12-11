// ==========================================
// BÖLÜM 1: KÜTÜPHANELER VE İÇE AKTARMALAR (IMPORTS)
// ==========================================
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../ad_service.dart';
import '../services/play_time_ad_gate.dart';
import '../database/database_manifest.dart';
import 'hangman_dictionary.dart';
import 'hangman_text.dart';
import 'hangman_keyboard.dart';
import 'hangman_painter.dart';
import 'hangman_word_service.dart';
import '../database_helper.dart';
// ============================================================================
// BÖLÜM 1 SONU
// ============================================================================

// ==========================================
// BÖLÜM 2: TEK KİŞİLİK ADAM ASMACA SAYFASI (STATEFUL WIDGET)
// ==========================================
class HangmanSoloPage extends StatefulWidget {
  final String language;
  final String oyuncuAdi;
  final HangmanDictionary? dictionary;
  const HangmanSoloPage(
      {super.key, required this.language, required this.oyuncuAdi, this.dictionary});

  @override
  State<HangmanSoloPage> createState() => _HangmanSoloPageState();
}
// ============================================================================
// BÖLÜM 2 SONU
// ============================================================================

// ==========================================
// BÖLÜM 3: OYUN DURUMU, 90 SN ZAMANLAYICI VE MANTIK YÖNETİMİ
// ==========================================
class _HangmanSoloPageState extends State<HangmanSoloPage> {
  // --------------------------------------------------------------------------
  // ALT BÖLÜM 3.1: SABİTLER VE DURUM DEĞİŞKENLERİ
  // --------------------------------------------------------------------------
  static const int maxMistakes = 6;
  static const int totalRounds = 3;
  static const int turnSeconds = 90;
  static const Color purple = Color(0xFFEF6C00);
  static const Color ink = Color(0xFF4E2307);

  List<HangmanWord> _words = [];
  bool _isLoading = true;
  String? _wordLoadError;
  final Set<String> _guessed = <String>{};
  int _round = 0;
  int _mistakes = 0;
  int _score = 0;
  bool _finished = false;
  bool _timeExpired = false;

  // ALT BÖLÜM 3.1.1: Her solo oturumu için benzersiz kayıt anahtarı
  late String _sessionId;
  bool _scoreSaving = false;
  bool _scoreSaved = false;
  String? _scoreSaveError;

  String _newSessionId() =>
      'solo_${DateTime.now().microsecondsSinceEpoch}_${Random().nextInt(1 << 30)}';

  // ALT BÖLÜM 3.1.2: Firestore'a tek seferlik puan kaydı
  Future<void> _saveFinishedScore() async {
    if (_scoreSaving || _scoreSaved) return;
    _scoreSaving = true;
    try {
      await DatabaseHelper.instance.saveHangmanScore(
        oyuncuAdi: widget.oyuncuAdi,
        macId: _sessionId,
        puan: _score,
        isPvp: false,
        language: _gameLanguage,
      );
      _scoreSaved = widget.oyuncuAdi.trim().isNotEmpty && widget.oyuncuAdi.trim() != 'Misafir';
      if (mounted) setState(() => _scoreSaveError = null);
    } catch (error) {
      if (mounted) setState(() => _scoreSaveError = error.toString());
      debugPrint('[HANGMAN SOLO] Puan kaydedilemedi: $error');
    } finally {
      _scoreSaving = false;
    }
  }


  int _remainingSeconds = turnSeconds;
  Timer? _roundTimer;

  DatabaseLanguage get _gameLanguage => widget.dictionary?.options.language ??
      DatabaseLanguage.fromCode(widget.language);
  HangmanText get _text => HangmanText(_gameLanguage.name);
  HangmanWord get _current => _words[_round];
  bool get _won => _current.word.split('').every(_guessed.contains);
  bool get _lost => _mistakes >= maxMistakes || _timeExpired;
  bool get _roundOver => _won || _lost;
  String t(String tr, String en, String de, String es) => _text(tr, en, de, es);
  // --------------------------------------------------------------------------
  // ALT BÖLÜM 3.1 SONU
  // --------------------------------------------------------------------------

  // --------------------------------------------------------------------------
  // ALT BÖLÜM 3.2: BAŞLATMA, SQLITE KELİME ÇEKME VE 90 SN GERİ SAYIM
  // --------------------------------------------------------------------------
  @override
  void initState() {
    super.initState();
    _sessionId = _newSessionId();
    _loadWords();
  }

  @override
  void dispose() {
    _roundTimer?.cancel();
    super.dispose();
  }

  void _startRoundTimer() {
    _roundTimer?.cancel();
    _remainingSeconds = turnSeconds;
    _timeExpired = false;

    _roundTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_roundOver || _finished) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_remainingSeconds > 1) {
          _remainingSeconds--;
        } else {
          _remainingSeconds = 0;
          _timeExpired = true;
          _mistakes = maxMistakes;
          timer.cancel();
        }
      });
    });
  }

  Future<void> _loadWords() async {
    _roundTimer?.cancel();
    setState(() => _isLoading = true);
    List<HangmanWord> fetched = [];
    String? loadError;
    try {
      final dictionary = widget.dictionary;
      fetched = dictionary == null
          ? await HangmanWordService.getWordsForLanguage(
              widget.language, count: totalRounds)
          : await dictionary.pick(count: totalRounds);
      if (mounted && fetched.isEmpty) {
        loadError = t('Kelime bulunamadı. Tekrar deneyin.',
            'No words found. Please retry.', 'Keine Wörter gefunden.',
            'No se encontraron palabras.');
      }
    } catch (e) {
      if (mounted) loadError = _text.packageError;
      debugPrint('[HANGMAN SOLO] Kelime yükleme hatası: $e');
    }
    if (!mounted) return;
    setState(() {
      _words = fetched;
      _wordLoadError = loadError;
      _round = 0;
      _mistakes = 0;
      _score = 0;
      _finished = false;
      _timeExpired = false;
      _guessed.clear();
      _isLoading = false;
    });
    if (_words.isNotEmpty) {
      _startRoundTimer();
    }
  }

  Future<void> _restart() async {
    if (!await waitForAdBreak(context) || !mounted || _isLoading ||
        (_scoreSaveError != null && !_scoreSaved)) {
      return;
    }
    _sessionId = _newSessionId();
    _scoreSaved = false;
    _scoreSaveError = null;
    _loadWords();
  }

  void _guess(String letter) {
    if (_words.isEmpty || _finished || _roundOver || _guessed.contains(letter)) return;
    setState(() {
      _guessed.add(letter);
      if (!_current.word.contains(letter)) _mistakes++;
      if (_won) {
        _score += 20;
        _roundTimer?.cancel();
      } else if (_lost) {
        _roundTimer?.cancel();
      }
    });
  }

  Future<void> _nextRound() async {
    if (!await waitForAdBreak(context) || !mounted ||
        _words.isEmpty || !_roundOver || _finished) {
      return;
    }
    _roundTimer?.cancel();
    setState(() {
      if (_round + 1 >= _words.length) {
        _finished = true;
      } else {
        _round++;
        _mistakes = 0;
        _timeExpired = false;
        _guessed.clear();
        _startRoundTimer();
      }
    });
    if (_finished) _saveFinishedScore();
  }
  // --------------------------------------------------------------------------
  // ALT BÖLÜM 3.2 SONU
  // --------------------------------------------------------------------------
// ============================================================================
// BÖLÜM 3 SONU
// ============================================================================

// ==========================================
// BÖLÜM 4: TASARIM BİLEŞENLERİ (PANEL, İSTATİSTİK, KELİME KUTULARI, KLAVYE)
// ==========================================
  // --------------------------------------------------------------------------
  // ALT BÖLÜM 4.1: BEYAZ KART PANELİ VE ÜST İSTATİSTİK KARTI
  // --------------------------------------------------------------------------
  Widget _panel({required Widget child, EdgeInsets? padding}) => Container(
    width: double.infinity,
    padding: padding ?? const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: const Color(0xFFFFE0B2)),
      boxShadow: const [BoxShadow(color: Color(0x14EF6C00), blurRadius: 22, offset: Offset(0, 8))],
    ),
    child: child,
  );

  Widget _stat(String label, String value, IconData icon, Color color) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFFFE0B2))),
      child: Column(children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(children: [
            Icon(icon, color: color, size: 14),
            const SizedBox(width: 4),
            Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: ink)),
          ]),
        ),
        Text(label, style: const TextStyle(fontSize: 10, color: Color(0xFF8D5B3C), fontWeight: FontWeight.w700)),
      ]),
    ),
  );
  // --------------------------------------------------------------------------
  // ALT BÖLÜM 4.1 SONU
  // --------------------------------------------------------------------------

  // --------------------------------------------------------------------------
  // ALT BÖLÜM 4.2: DİNAMİK KELİME KUTULARI
  // --------------------------------------------------------------------------
  Widget _wordTiles(double width) {
    final chars = _current.word.split('');
    final maxTile = chars.length >= 10 ? 34.0 : 43.0;
    const spacing = 5.0;
    final tileWidth = ((width - (chars.length - 1) * spacing) / chars.length)
        .clamp(20.0, maxTile);

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(chars.length, (index) {
          final letter = chars[index];
          final shown = _guessed.contains(letter) || _lost;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            margin: EdgeInsets.only(right: index == chars.length - 1 ? 0 : spacing),
            width: tileWidth,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: shown
                  ? (_won ? const Color(0xFFE0F8E8) : const Color(0xFFFFF3E0))
                  : const Color(0xFFFFF8EE),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: shown ? const Color(0xFFFFB74D) : const Color(0xFFFFE0B2),
                width: 1.5,
              ),
            ),
            child: Text(
              shown ? letter : '',
              style: TextStyle(
                fontSize: tileWidth < 30 ? 16 : 21,
                fontWeight: FontWeight.w900,
                color: ink,
              ),
            ),
          );
        }),
      ),
    );
  }
  // --------------------------------------------------------------------------
  // ALT BÖLÜM 4.2 SONU
  // --------------------------------------------------------------------------

  // --------------------------------------------------------------------------
  // ALT BÖLÜM 4.3: EKRANA UYUMLU HARF KLAVYESİ (YEŞİL/KIRMIZI + BELİRGİN İ HARFİ)
  // --------------------------------------------------------------------------
  Widget _buildLetterLabel(String letter, double fontSize, Color color) {
    // 'İ' harfinin noktası küçük ekranda 'I' ile karışmasın diye üst nokta vurgusu
    if (letter == 'İ') {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 4.5,
            height: 4.5,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(height: 1.5),
          Container(
            width: 3.4,
            height: fontSize * 0.72,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(1.5)),
          ),
        ],
      );
    }
    if (letter == 'I') {
      return Container(
        width: 3.4,
        height: fontSize * 0.85,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(1.5)),
      );
    }
    return Text(
      letter,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w900,
        color: color,
      ),
    );
  }

  Widget _keyboard() => HangmanKeyboard(
    letters: HangmanOptions.keyboard(_gameLanguage, classic: widget.dictionary == null),
    borderColor: const Color(0xFFFFE0B2),
    title: Text(
      t('BİR HARF SEÇ', 'CHOOSE A LETTER', 'WÄHLE EINEN BUCHSTABEN', 'ELIGE UNA LETRA'),
      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: ink),
    ),
    buildKey: (letter, fontSize) {
      final bool used = _guessed.contains(letter);
      final bool correct = _current.word.contains(letter);

      Color bgColor = Colors.white;
      Color borderColor = const Color(0xFFFFCC80);
      Color letterColor = purple;

      if (used) {
        if (correct) {
          bgColor = const Color(0xFFDCFCE7); // Bilinen harf: Yeşil
          borderColor = const Color(0xFF22C55E);
          letterColor = const Color(0xFF15803D);
        } else {
          bgColor = const Color(0xFFFEE2E2); // Yanlış harf: Kırmızı
          borderColor = const Color(0xFFEF4444);
          letterColor = const Color(0xFFDC2626);
        }
      }

      return Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: used || _roundOver ? null : () => _guess(letter),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borderColor, width: used ? 1.8 : 1.5),
            ),
            child: _buildLetterLabel(letter, fontSize, letterColor),
          ),
        ),
      );
    },
  );
  // --------------------------------------------------------------------------
  // ALT BÖLÜM 4.3 SONU
  // --------------------------------------------------------------------------
// ============================================================================
// BÖLÜM 4 SONU
// ============================================================================

// ==========================================
// BÖLÜM 5: ANA OYUN EKRANI İSKELETİ (BUILD METODU)
// ==========================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFBF5),
      bottomNavigationBar: _finished
          ? const SafeArea(top: false, child: BottomBannerAdWidget())
          : null,
      appBar: AppBar(
        toolbarHeight: 50,
        title: Text(t('ADAM ASMACA', 'HANGMAN', 'GALGENMÄNNCHEN', 'AHORCADO'), style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.6)),
        centerTitle: true,
        backgroundColor: const Color(0xFFEF6C00),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: purple))
          : _words.isEmpty
          ? Center(child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.info_outline, size: 48, color: purple),
          const SizedBox(height: 12),
          Text(_wordLoadError ?? t('Kelime bulunamadı.', 'No words found.', 'Keine Wörter gefunden.', 'No se encontraron palabras.'),
              textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(onPressed: _loadWords,
              child: Text(t('TEKRAR DENE', 'RETRY', 'ERNEUT VERSUCHEN', 'REINTENTAR'))),
        ]),
      ))
          : SafeArea(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 590),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 7, 10, 7),
                    child: _finished
                        ? SingleChildScrollView(child: _finishScreen())
                        : Column(
                            children: [
                              _roundStats(),
                              const SizedBox(height: 6),
                              Flexible(
                                child: LayoutBuilder(builder: (context, viewport) {
                                  return SingleChildScrollView(
                                    child: _roundPanel(viewport.maxWidth, viewport.maxHeight),
                                  );
                                }),
                              ),
                              if (!_roundOver) ...[
                                const SizedBox(height: 6),
                                _keyboard(),
                              ],
                            ],
                          ),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _roundStats() => Row(
    children: [
      _stat(t('TUR', 'ROUND', 'RUNDE', 'RONDA'), '${_round + 1}/${_words.length}', Icons.flag_rounded, purple),
      const SizedBox(width: 5),
      _stat(t('PUAN', 'SCORE', 'PUNKTE', 'PUNTOS'), '$_score', Icons.stars_rounded, const Color(0xFFF59E0B)),
      const SizedBox(width: 5),
      _stat(t('HAK', 'TRIES', 'VERSUCHE', 'INTENTOS'), '${maxMistakes - _mistakes}', Icons.favorite_rounded, const Color(0xFFEC4899)),
      const SizedBox(width: 5),
      _stat(
        t('SÜRE', 'TIME', 'ZEIT', 'TIEMPO'),
        '${_remainingSeconds}s',
        Icons.timer_rounded,
        _remainingSeconds <= 15 ? Colors.redAccent : const Color(0xFF0EA5E9),
      ),
    ],
  );

  Widget _roundPanel(double width, double height) {
    final sideBySide = width >= 460 && height < 220;
    final drawingHeight = (height - (sideBySide ? 18 : 108)).clamp(32.0, 174.0);
    final category = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.category_rounded, color: purple, size: 15),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            _text.hint(_current.category, _current.clue),
            textAlign: TextAlign.center,
            style: const TextStyle(color: ink, fontWeight: FontWeight.w800, fontSize: 14),
          ),
        ),
      ],
    );
    final wordDetails = Column(
      children: [
        Text(
          '${t('Yanlış tahmin', 'Wrong guesses', 'Fehlversuche', 'Intentos fallidos')}: $_mistakes / $maxMistakes',
          style: const TextStyle(color: Color(0xFF8D5B3C), fontSize: 12, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 5),
        LayoutBuilder(builder: (context, constraints) => _wordTiles(constraints.maxWidth)),
      ],
    );
    final drawing = ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        height: drawingHeight,
        color: const Color(0xFFFFF3E0),
        child: TweenAnimationBuilder<double>(
          key: ValueKey(_round),
          tween: Tween(begin: 0, end: _mistakes.toDouble()),
          duration: const Duration(milliseconds: 260),
          builder: (context, value, child) => CustomPaint(
            painter: HangmanPainter(mistakes: value.round()),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
    return _panel(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      child: Column(children: [
        if (sideBySide)
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(child: drawing),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: Column(children: [category, const SizedBox(height: 5), wordDetails]),
            ),
          ])
        else ...[
          category,
          const SizedBox(height: 6),
          drawing,
          const SizedBox(height: 5),
          wordDetails,
        ],
        if (_roundOver) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _won ? const Color(0xFFE7F9EE) : const Color(0xFFFFE8ED),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              _won
                  ? t('Harika! +20 puan 🎉', 'Great job! +20 points 🎉', 'Gut gemacht! +20 Punkte 🎉', '¡Bien hecho! +20 puntos 🎉')
                  : (_timeExpired
                      ? '${t('Süre doldu! Doğru kelime', 'Time is up! The word', 'Zeit abgelaufen! Das Wort', '¡Se acabó el tiempo! La palabra')}: ${_current.word}'
                      : '${t('Doğru kelime', 'The word', 'Das Wort', 'La palabra')}: ${_current.word}'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                color: _won ? const Color(0xFF166534) : const Color(0xFFBE123C),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _nextRound,
              icon: const Icon(Icons.arrow_forward_rounded),
              label: Text(_round + 1 == _words.length
                  ? t('SONUÇLARI GÖR', 'SEE RESULTS', 'ERGEBNISSE', 'VER RESULTADOS')
                  : t('SONRAKİ KELİME', 'NEXT WORD', 'NÄCHSTES WORT', 'SIGUIENTE PALABRA')),
              style: FilledButton.styleFrom(
                backgroundColor: purple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
            ),
          ),
        ],
      ]),
    );
  }
// ============================================================================
// BÖLÜM 5 SONU
// ============================================================================

// ==========================================
// BÖLÜM 6: OYUN SONU (SKOR VE YENİDEN OYNA) EKRANI
// ==========================================
  Widget _finishScreen() => _panel(child: Column(children: [
    const SizedBox(height: 12),
    const Icon(Icons.emoji_events_rounded, size: 86, color: Color(0xFFF59E0B)),
    const SizedBox(height: 14),
    Text(t('OYUN TAMAMLANDI!', 'GAME COMPLETE!', 'SPIEL BEENDET!', '¡JUEGO TERMINADO!'), textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900, color: ink)),
    const SizedBox(height: 10),
    Text(widget.oyuncuAdi, style: const TextStyle(color: Color(0xFF8D5B3C), fontSize: 17)),
    const SizedBox(height: 10),
    Text('$_score / ${_words.length * 20}',
        style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: purple)),
    const SizedBox(height: 12),
    if (widget.oyuncuAdi.trim().isEmpty || widget.oyuncuAdi.trim() == 'Misafir')
      Text(t('Misafir puanları çevrimiçi kaydedilmez.', 'Guest scores are not saved online.', 'Gastpunkte werden lokal angezeigt.', 'La puntuación de invitado se muestra localmente.')),
    if (_scoreSaveError != null) ...[
      Text(t('Puan kaydedilemedi. Tekrar dene.', 'Score not saved. Try again.', 'Speichern fehlgeschlagen. Erneut versuchen.', 'No se guardó la puntuación. Reintenta.'),
          style: const TextStyle(color: Colors.red)),
      TextButton(onPressed: _saveFinishedScore,
          child: Text(t('PUANI TEKRAR KAYDET', 'RETRY SAVE', 'ERNEUT SPEICHERN', 'REINTENTAR'))),
    ] else if (_scoreSaved)
      Text(t('Puan kaydedildi', 'Score saved', 'Punkte gespeichert', 'Puntuación guardada'),
          style: const TextStyle(color: Colors.green)),
    const SizedBox(height: 24),
    SizedBox(width: double.infinity, child: FilledButton.icon(
      onPressed: _restart, icon: const Icon(Icons.replay_rounded),
      label: Text(t('YENİDEN OYNA', 'PLAY AGAIN', 'NOCH EINMAL', 'JUGAR OTRA VEZ')),
      style: FilledButton.styleFrom(backgroundColor: purple,
          padding: const EdgeInsets.symmetric(vertical: 15)),
    )),
    TextButton(onPressed: () => Navigator.pop(context),
        child: Text(t('Menüye Dön', 'Back to Menu', 'Zum Menü', 'Volver al menú'))),
  ]));
// ============================================================================
// BÖLÜM 6 SONU
// ============================================================================
}
// ============================================================================
// DOSYA SONU
// ============================================================================
