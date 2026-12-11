// ==========================================
// BÖLÜM 1: KÜTÜPHANELER VE İÇE AKTARMALAR (IMPORTS)
// ==========================================
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../widgets/game_ui_text.dart';
import '../ad_service.dart';
import '../database/database_manager.dart';
import '../services/play_time_ad_gate.dart';
import '../database_helper.dart';
import 'kelime_islem_dictionary.dart';
import 'kelime_islem_engine.dart';
// ============================================================================
// BÖLÜM 1 SONU
// ============================================================================

// ==========================================
// BÖLÜM 2: TEK KİŞİLİK BİR KELİME BİR İŞLEM SAYFASI (STATEFUL WIDGET)
// ==========================================
class KelimeIslemSoloPage extends StatefulWidget {
  final String language;
  final String oyuncuAdi;
  final KelimeIslemOptions? options;

  const KelimeIslemSoloPage({
    super.key,
    required this.language,
    required this.oyuncuAdi,
    this.options,
  });

  @override
  State<KelimeIslemSoloPage> createState() => _KelimeIslemSoloPageState();
}
// ============================================================================
// BÖLÜM 2 SONU
// ============================================================================

// ==========================================
// BÖLÜM 3: OYUN DURUMU, SKOR KAYDI VE TUR YÖNETİMİ
// ==========================================
class _KelimeIslemSoloPageState extends State<KelimeIslemSoloPage> {
  GameUiText get _ui => GameUiText.of(context);

  // --------------------------------------------------------------------------
  // ALT BÖLÜM 3.1: SABİTLER VE DURUM DEĞİŞKENLERİ
  // --------------------------------------------------------------------------
  static const int totalRounds = 4;
  static const Color purple = Color(0xFF00897B);
  static const Color ink = Color(0xFF0F3D3E);

  int _round = 0;
  int _totalScore = 0;
  bool _isLoading = true;
  bool _loadFailed = false;
  bool _roundOver = false;
  bool _gameFinished = false;
  String Function(AppLocalizations)? _roundMessage;
  bool _showExampleSolution = false;

  // Oturum bazlı mükerrer puan koruması
  late String _sessionId;
  bool _scoreSaving = false;
  bool _scoreSaved = false;
  String? _scoreSaveError;

  int _remainingSeconds = 60;
  Timer? _timer;

  KelimeTuruVerisi? _kelimeVerisi;
  KelimeIslemDictionary? _dictionary;
  Future<List<String>>? _wordSolutions;
  final List<int> _secilenTasIndeksleri = [];
  String? _jokerSecilenHarf;
  bool _dogrulaniyor = false;

  IslemTuruVerisi? _islemVerisi;
  List<int> _aktifSayilar = [];
  final List _gecmisAdimlar = [];
  final List<String> _yapilanIslemler = [];
  int? _seciliIlkSayiIndeksi;
  String? _seciliOperator;

  bool get _isKelimeTuru => _round % 2 == 0;
  AppLocalizations get _l10n => AppLocalizations.of(context)!;

  String _newSessionId() =>
      'ki_solo_${DateTime.now().microsecondsSinceEpoch}_${Random().nextInt(1 << 30)}';
  // --------------------------------------------------------------------------
  // ALT BÖLÜM 3.1 SONU
  // --------------------------------------------------------------------------

  // --------------------------------------------------------------------------
  // ALT BÖLÜM 3.2: TUR BAŞLATMA, ZAMANLAYICI VE SKOR KAYDI
  // --------------------------------------------------------------------------
  @override
  void initState() {
    super.initState();
    _sessionId = _newSessionId();
    _turHazirla();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _saveFinishedScore() async {
    if (_scoreSaving || _scoreSaved) return;
    _scoreSaving = true;
    try {
      await DatabaseHelper.instance.saveKelimeIslemScore(
        oyuncuAdi: widget.oyuncuAdi,
        macId: _sessionId,
        puan: _totalScore,
        isPvp: false,
        language: widget.options?.language ??
            DatabaseLanguage.fromCode(widget.language),
      );
      _scoreSaved =
          widget.oyuncuAdi.trim().isNotEmpty && widget.oyuncuAdi.trim() != 'Misafir';
      if (mounted) setState(() => _scoreSaveError = null);
    } catch (e) {
      if (mounted) setState(() => _scoreSaveError = e.toString());
    } finally {
      _scoreSaving = false;
    }
  }

  Future<void> _turHazirla() async {
    _timer?.cancel();
    setState(() {
      _isLoading = true;
      _loadFailed = false;
      _roundOver = false;
      _roundMessage = null;
      _showExampleSolution = false;
    });

    if (_isKelimeTuru) {
      final KelimeTuruVerisi veri;
      try {
        _dictionary ??= await KelimeIslemDictionary.prepare(widget.options ??
            KelimeIslemOptions(language: DatabaseLanguage.values.byName(widget.language)));
        veri = await _dictionary!.round();
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _loadFailed = true;
        });
        return;
      }
      if (!mounted) return;
      setState(() {
        _kelimeVerisi = veri;
        _wordSolutions = null;
        _secilenTasIndeksleri.clear();
        _jokerSecilenHarf = null;
        _remainingSeconds = 60;
        _isLoading = false;
      });
    } else {
      final veri = KelimeIslemEngine.yeniIslemTuruUret();
      if (!mounted) return;
      setState(() {
        _islemVerisi = veri;
        _aktifSayilar = List<int>.from(veri.sayilar);
        _gecmisAdimlar.clear();
        _yapilanIslemler.clear();
        _seciliIlkSayiIndeksi = null;
        _seciliOperator = null;
        _remainingSeconds = 75;
        _isLoading = false;
      });
    }

    _sayaciBaslat();
  }

  void _sayaciBaslat() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _roundOver || _gameFinished) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_remainingSeconds > 1) {
          _remainingSeconds--;
        } else {
          _remainingSeconds = 0;
          timer.cancel();
          _sureDoldu();
        }
      });
    });
  }

  void _sureDoldu() {
    if (_isKelimeTuru) {
      _kelimeyiOnayla(otomatik: true);
    } else {
      _islemiOnayla();
    }
  }

  Future<void> _sonrakiTuraGec() async {
    if (!await waitForAdBreak(context) || !mounted || !_roundOver || _gameFinished) return;
    if (_round + 1 >= totalRounds) {
      setState(() => _gameFinished = true);
      if (_totalScore > 0) {
        _saveFinishedScore();
      }
    } else {
      setState(() => _round++);
      _turHazirla();
    }
  }
  // --------------------------------------------------------------------------
  // ALT BÖLÜM 3.2 SONU
  // --------------------------------------------------------------------------

  // --------------------------------------------------------------------------
  // ALT BÖLÜM 3.3: KELİME TURU AKSİYONLARI
  // --------------------------------------------------------------------------
  String get _kurulanKelime {
    if (_kelimeVerisi == null) return '';
    final buffer = StringBuffer();
    for (int idx in _secilenTasIndeksleri) {
      String harf = _kelimeVerisi!.harfler[idx].toString();
      if (harf == '★') {
        buffer.write(_jokerSecilenHarf ?? '?');
      } else {
        buffer.write(harf);
      }
    }
    return buffer.toString();
  }

  void _harfTasinaDokun(int index) {
    if (_roundOver || _secilenTasIndeksleri.contains(index)) return;
    String tas = _kelimeVerisi!.harfler[index].toString();
    if (tas == '★') {
      _jokerHarfSeciciAc(index);
    } else {
      setState(() => _secilenTasIndeksleri.add(index));
    }
  }

  void _jokerHarfSeciciAc(int tasIndex) {
    final alfabe = _dictionary!.options.alphabet;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _l10n.kelimeIslemChooseJokerLetter,
              textAlign: TextAlign.center,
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
                    if (_roundOver || _dogrulaniyor || _secilenTasIndeksleri.contains(tasIndex)) return;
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

  Future<void> _kelimeyiOnayla({bool otomatik = false}) async {
    if (_roundOver || _dogrulaniyor) return;
    _timer?.cancel();
    final String kelime = _kurulanKelime;

    if (kelime.length < 3 || kelime.contains('?')) {
      setState(() {
        _roundOver = true;
        _roundMessage = (l10n) =>
            l10n.kelimeIslemNoValidWord(0, _kelimeVerisi!.ornekUzunKelime);
      });
      return;
    }

    setState(() => _dogrulaniyor = true);
    final bool gecerli;
    try {
      gecerli = await _dictionary!.accepts(kelime, _kelimeVerisi!.harfler);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _dogrulaniyor = false;
        _roundOver = otomatik;
        _roundMessage = (_) => _ui.readPackFailed;
      });
      if (!otomatik) _sayaciBaslat();
      return;
    }
    if (!mounted) return;

    int kazanilan = 0;
    if (gecerli) {
      kazanilan = kelime.length == 9 ? 120 : kelime.length * 10;
    }

    setState(() {
      _dogrulaniyor = false;
      _roundOver = true;
      _totalScore += kazanilan;
      _roundMessage = (l10n) => gecerli
          ? l10n.kelimeIslemValidWord(kelime, kazanilan)
          : l10n.kelimeIslemInvalidWord(0, kelime, _kelimeVerisi!.ornekUzunKelime);
    });
  }
  // --------------------------------------------------------------------------
  // ALT BÖLÜM 3.3 SONU
  // --------------------------------------------------------------------------

  // --------------------------------------------------------------------------
  // ALT BÖLÜM 3.4: İŞLEM TURU AKSİYONLARI (KART BİRLEŞTİRME)
  // --------------------------------------------------------------------------
  void _sayiyaDokun(int index) {
    if (_roundOver) return;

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

    if (op == '+') {
      sonuc = a + b;
    } else if (op == '-') {
      if (a - b > 0) sonuc = a - b;
    } else if (op == '×') {
      sonuc = a * b;
    } else if (op == '÷') {
      if (b != 0 && a % b == 0) sonuc = a ~/ b;
    }

    if (sonuc == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_l10n.kelimeIslemInvalidOperation),
          duration: const Duration(seconds: 1),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() {
      _gecmisAdimlar.add(List<int>.from(_aktifSayilar));
      _yapilanIslemler.add('$a$op $b =$sonuc');

      int buyukIdx = max(_seciliIlkSayiIndeksi!, index);
      int kucukIdx = min(_seciliIlkSayiIndeksi!, index);
      _aktifSayilar.removeAt(buyukIdx);
      _aktifSayilar.removeAt(kucukIdx);
      _aktifSayilar.add(sonuc!);

      _seciliIlkSayiIndeksi = null;
      _seciliOperator = null;
    });

    if (sonuc == _islemVerisi!.hedefSayi) {
      _islemiOnayla();
    }
  }

  void _islemGeriAl() {
    if (_roundOver || _gecmisAdimlar.isEmpty) return;
    setState(() {
      _aktifSayilar = List<int>.from(_gecmisAdimlar.removeLast());
      _yapilanIslemler.removeLast();
      _seciliIlkSayiIndeksi = null;
      _seciliOperator = null;
    });
  }

  void _islemiOnayla() {
    if (_roundOver || _islemVerisi == null) return;
    _timer?.cancel();

    int hedef = _islemVerisi!.hedefSayi;
    int enYakinSayi = _aktifSayilar.first;
    int enKucukFark = (hedef - enYakinSayi).abs();

    for (int s in _aktifSayilar) {
      int fark = (hedef - s).abs();
      if (fark < enKucukFark) {
        enKucukFark = fark;
        enYakinSayi = s;
      }
    }

    int kazanilan = 0;
    if (enKucukFark == 0) {
      kazanilan = 100;
    } else if (enKucukFark <= 9) {
      kazanilan = (10 - enKucukFark) * 10;
    }

    setState(() {
      _roundOver = true;
      _totalScore += kazanilan;
      _showExampleSolution = enKucukFark != 0;
      _roundMessage = (l10n) => enKucukFark == 0
          ? l10n.kelimeIslemExactResult(hedef, kazanilan)
          : l10n.kelimeIslemClosestResult(enYakinSayi, enKucukFark, kazanilan);
    });
  }
  // --------------------------------------------------------------------------
  // ALT BÖLÜM 3.4 SONU
  // --------------------------------------------------------------------------
// ============================================================================
// BÖLÜM 3 SONU
// ============================================================================

// ==========================================
// BÖLÜM 4: EKRAN ARAYÜZÜ (BUILD METODU)
// ==========================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: _gameFinished
          ? const SafeArea(top: false, child: BottomBannerAdWidget())
          : null,
      backgroundColor: const Color(0xFFF2FBF9),
      appBar: AppBar(
        title: Text(
          _l10n.kelimeIslemHeader,
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF00A884),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: purple))
          : _loadFailed
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_l10n.kelimeIslemOpenPackError, textAlign: TextAlign.center),
                    OutlinedButton(onPressed: _turHazirla, child: Text(_ui.retry)),
                  ],
                ),
              ),
            )
          : SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(14),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: _gameFinished ? _sonucEkrani() : _aktifTurEkrani(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _aktifTurEkrani() {
    final letters = _kelimeVerisi?.harfler ?? const <String>[];

    return Column(
      children: [
        Row(
          children: [
            _ustKart(_l10n.roundText, '${_round + 1}/$totalRounds', Icons.flag_rounded, purple),
            const SizedBox(width: 8),
            _ustKart(_l10n.scoreText.toUpperCase(), '$_totalScore', Icons.stars_rounded, const Color(0xFFF59E0B)),
            const SizedBox(width: 8),
            _ustKart(
              _l10n.timeText.toUpperCase(),
              _ui.seconds(_remainingSeconds),
              Icons.timer_rounded,
              _remainingSeconds <= 12 ? Colors.redAccent : const Color(0xFF0EA5E9),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _isKelimeTuru ? _kelimeTuruGovdesi() : _islemTuruGovdesi(),
        if (_roundOver) ...[
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFD1F2EB),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: purple.withValues(alpha: 0.4)),
            ),
            child: Column(
              children: [
                Text(
                  _roundMessage!(_l10n),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w800, color: ink, fontSize: 14.5),
                ),
                if (_showExampleSolution) ...[
                  const SizedBox(height: 6),
                  Text(
                    _l10n.kelimeIslemExampleSolution(_islemVerisi!.cozumYolu),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),

          // KELİME TURU BİTTİĞİNDE OLUŞTURULABİLECEK EN UZUN KELİMELER
          if (_isKelimeTuru && letters.isNotEmpty) ...[
            const SizedBox(height: 10),
            FutureBuilder<List<String>>(
              future: _wordSolutions ??= _dictionary!.solutions(letters),
              builder: (context, snapshot) {
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const SizedBox.shrink();
                }
                final ornekKelimeler = snapshot.data!;
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFF80CBC4)),
                  ),
                  child: Column(
                    children: [
                      Text(
                        _l10n.kelimeIslemLongestWords,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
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
                              color: const Color(0xFFE0F7F1),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFF80CBC4)),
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

          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: purple,
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
              onPressed: _sonrakiTuraGec,
              icon: const Icon(Icons.arrow_forward_rounded),
              label: Text(
                _round + 1 == totalRounds ? _l10n.kelimeIslemShowResults : _l10n.kelimeIslemNextRoundHeader,
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _ustKart(String baslik, String deger, IconData ikon, Color renk) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFB2DFDB)),
        ),
        child: Column(
          children: [
            Icon(ikon, color: renk, size: 19),
            const SizedBox(height: 3),
            Text(deger, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: ink)),
            Text(baslik, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFF4A7C7E))),
          ],
        ),
      ),
    );
  }

  Widget _kelimeTuruGovdesi() {
    final harfler = _kelimeVerisi?.harfler ?? [];
    final kelime = _kurulanKelime;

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
          Text(
            _l10n.kelimeIslemWordRound,
            style: const TextStyle(fontWeight: FontWeight.w900, color: purple, fontSize: 14),
          ),
          Text(_l10n.kelimeIslemWordGoal, textAlign: TextAlign.center),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 58),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F8F5),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF80CBC4), width: 1.5),
            ),
            child: Center(
              child: Text(
                kelime.isEmpty ? _l10n.kelimeIslemWordHint : kelime,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: kelime.isEmpty ? 13.5 : 24,
                  fontWeight: FontWeight.w900,
                  letterSpacing: kelime.isEmpty ? 0 : 3,
                  color: kelime.isEmpty ? Colors.grey : ink,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (!_roundOver) ...[
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _secilenTasIndeksleri.isEmpty
                        ? null
                        : () {
                      setState(() {
                        int son = _secilenTasIndeksleri.removeLast();
                        if (_kelimeVerisi!.harfler[son] == '★') {
                          _jokerSecilenHarf = null;
                        }
                      });
                    },
                    icon: const Icon(Icons.backspace_outlined, size: 18),
                    label: Text(_l10n.kelimeIslemUndo, textAlign: TextAlign.center),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF16A34A),
                      minimumSize: const Size(0, 48),
                    ),
                    onPressed: _dogrulaniyor ? null : () => _kelimeyiOnayla(),
                    icon: const Icon(Icons.check_circle_outline_rounded),
                    label: Text(_l10n.kelimeIslemConfirmWord,
                        style: const TextStyle(fontWeight: FontWeight.w900)),
                  ),
                ),
              ],
            ),
          ],
          if (!_roundOver)
            const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: List.generate(harfler.length, (index) {
              final bool kullanildi = _secilenTasIndeksleri.contains(index);
              final bool isJoker = harfler[index] == '★';
              final tile = GestureDetector(
                onTap: () => _harfTasinaDokun(index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 56,
                  height: 60,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: kullanildi
                        ? Colors.grey.shade200
                        : (isJoker ? const Color(0xFFFEF3C7) : const Color(0xFFE0F7F1)),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: kullanildi
                          ? Colors.grey.shade300
                          : (isJoker ? const Color(0xFFF59E0B) : purple),
                      width: 1.8,
                    ),
                  ),
                  child: Text(
                    harfler[index].toString(),
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: kullanildi
                          ? Colors.grey.shade400
                          : (isJoker ? const Color(0xFFD97706) : ink),
                    ),
                  ),
                ),
              );
              return isJoker
                  ? Tooltip(message: _l10n.kelimeIslemJoker, child: tile)
                  : tile;
            }),
          ),
        ],
      ),
    );
  }

  Widget _islemTuruGovdesi() {
    final hedef = _islemVerisi?.hedefSayi ?? 0;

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
          Text(
            _l10n.kelimeIslemNumberRound,
            style: const TextStyle(fontWeight: FontWeight.w900, color: purple, fontSize: 14),
          ),
          Text(_l10n.kelimeIslemNumberGoal, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF00BFA5), Color(0xFF00695C)]),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                Text(_l10n.kelimeIslemTarget,
                    style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold)),
                Text('$hedef',
                    style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w900)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (!_roundOver) ...[
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _gecmisAdimlar.isEmpty ? null : _islemGeriAl,
                    icon: const Icon(Icons.undo_rounded, size: 18),
                    label: Text(_l10n.kelimeIslemUndo, textAlign: TextAlign.center),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF16A34A),
                      minimumSize: const Size(0, 48),
                    ),
                    onPressed: _islemiOnayla,
                    icon: const Icon(Icons.check_circle_outline_rounded),
                    label: Text(_l10n.kelimeIslemConfirmResult,
                        style: const TextStyle(fontWeight: FontWeight.w900)),
                  ),
                ),
              ],
            ),
          ],
          if (!_roundOver)
            const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: List.generate(_aktifSayilar.length, (index) {
              final bool secili = _seciliIlkSayiIndeksi == index;
              final bool baslangicDisi = index >= 6 || _yapilanIslemler.isNotEmpty && _aktifSayilar[index] > 75;
              return GestureDetector(
                onTap: () => _sayiyaDokun(index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  decoration: BoxDecoration(
                    color: secili
                        ? const Color(0xFFFEF3C7)
                        : (baslangicDisi ? const Color(0xFFDCFCE7) : const Color(0xFFE0F7F1)),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: secili
                          ? const Color(0xFFF59E0B)
                          : (baslangicDisi ? const Color(0xFF22C55E) : purple),
                      width: secili ? 2.4 : 1.6,
                    ),
                  ),
                  child: Text(
                    '${_aktifSayilar[index]}',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: ink),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 14),
          if (!_roundOver)
            Wrap(
              alignment: WrapAlignment.center,
              runSpacing: 6,
              children: ['+', '-', '×', '÷'].map((op) {
                final bool secili = _seciliOperator == op;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: InkWell(
                    onTap: _seciliIlkSayiIndeksi == null
                        ? null
                        : () => setState(() => _seciliOperator = op),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: 52,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: secili ? purple : const Color(0xFFE8F8F5),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: purple, width: 1.5),
                      ),
                      child: Text(
                        op,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: secili ? Colors.white : purple,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          if (_yapilanIslemler.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: _yapilanIslemler
                  .map((adim) => Chip(
                label: Text(adim, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                backgroundColor: const Color(0xFFE0F7F1),
              ))
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _sonucEkrani() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFB2DFDB)),
      ),
      child: Column(
        children: [
          const Icon(Icons.emoji_events_rounded, size: 80, color: Color(0xFFF59E0B)),
          const SizedBox(height: 12),
          Text(
            _l10n.kelimeIslemRoundsComplete(totalRounds),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: ink),
          ),
          const SizedBox(height: 8),
          Text(
            widget.oyuncuAdi.trim().isEmpty || widget.oyuncuAdi.trim() == 'Misafir'
                ? _l10n.kelimeIslemGuest : widget.oyuncuAdi,
            style: const TextStyle(color: Color(0xFF4A7C7E), fontSize: 16),
          ),
          const SizedBox(height: 10),
          Text(
            _l10n.kelimeIslemPoints(_totalScore),
            style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: purple),
          ),
          const SizedBox(height: 10),
          if (widget.oyuncuAdi.trim().isEmpty || widget.oyuncuAdi.trim() == 'Misafir')
            Text(_l10n.kelimeIslemGuestScoreNote)
          else if (_scoreSaveError != null) ...[
            Text(_l10n.kelimeIslemScoreSaveFailed,
                style: const TextStyle(color: Colors.red)),
            TextButton(onPressed: _saveFinishedScore, child: Text(_l10n.kelimeIslemRetrySave)),
          ] else if (_scoreSaved)
            Text(_l10n.kelimeIslemSoloScoreSaved,
                style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: purple, padding: const EdgeInsets.symmetric(vertical: 15)),
              onPressed: () async {
                if (!await waitForAdBreak(context) || !mounted || !_gameFinished ||
                    (_scoreSaveError != null && !_scoreSaved)) {
                  return;
                }
                setState(() {
                  _sessionId = _newSessionId();
                  _scoreSaved = false;
                  _scoreSaveError = null;
                  _round = 0;
                  _totalScore = 0;
                  _gameFinished = false;
                });
                _turHazirla();
              },
              icon: const Icon(Icons.replay_rounded),
              label: Text(_l10n.kelimeIslemPlayAgain),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(_l10n.kelimeIslemBackToMenu),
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
