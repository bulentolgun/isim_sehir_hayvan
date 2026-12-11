// ============================================================================
// BÖLÜM 1: KÜTÜPHANELER VE SAYFA TANIMI
// ============================================================================
import 'package:flutter/material.dart';
import '../widgets/game_letter_keyboard.dart';
import '../ad_service.dart';
import '../services/game_leaderboard.dart';
import '../services/play_time_ad_gate.dart';
import 'wordle_board.dart';
import 'wordle_dictionary.dart';
import 'wordle_engine.dart';
import 'wordle_text.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class WordleSoloPage extends StatefulWidget {
  final String oyuncuAdi;
  final WordleDictionary dictionary;

  const WordleSoloPage({
    super.key,
    required this.oyuncuAdi,
    this.dictionary = const WordleDictionary.legacy(),
  });

  @override
  State<WordleSoloPage> createState() => _WordleSoloPageState();
}

// ============================================================================
// BÖLÜM 2: OYUN DURUMU VE AKSİYONLAR
// ============================================================================
class _WordleSoloPageState extends State<WordleSoloPage> {
  static const Color green = Color(0xFF2E7D32);
  static const Color yellow = Color(0xFFD97706);
  static const Color grey = Color(0xFF6B7280);
  static const Color ink = Color(0xFF1F2937);

  bool _isLoading = true;
  bool _loadFailed = false;
  bool _kontrolEdiliyor = false;
  bool _oyunBitti = false;
  bool _kazandi = false;

  String _gizliKelime = '';
  String _aktifTahmin = '';
  String _bilgiMesaji = '';

  final List<String> _tahminler = [];
  final List<List<HarfDurumu>> _satirDurumlari = [];
  final Map<String, HarfDurumu> _klavyeDurumlari = {};

  int _toplamPuan = 0;
  int _cozulenKelimeSayisi = 0;

  int get _wordLength => widget.dictionary.options.length;
  WordleText get _text => WordleText(widget.dictionary.options.language.name);

  @override
  void initState() {
    super.initState();
    _yeniOyunBaslat();
  }

  Future<void> _yeniOyunBaslat() async {
    setState(() {
      _isLoading = true;
      _loadFailed = false;
      _oyunBitti = false;
      _kazandi = false;
      _aktifTahmin = '';
      _bilgiMesaji = '';
      _tahminler.clear();
      _satirDurumlari.clear();
      _klavyeDurumlari.clear();
    });

    try {
      final yeniKelime = await widget.dictionary.pick();
      if (!mounted) return;
      setState(() {
        _gizliKelime = yeniKelime;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadFailed = true;
      });
    }
  }

  void _klavyeTusunaBas(String tus) {
    if (_oyunBitti || _kontrolEdiliyor || _isLoading) return;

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
    if (_aktifTahmin.length != _wordLength) {
      setState(() => _bilgiMesaji = _text.lengthError(_wordLength));
      return;
    }

    setState(() {
      _kontrolEdiliyor = true;
      _bilgiMesaji = '';
    });

    final bool gecerli;
    try {
      gecerli = await widget.dictionary.accepts(_aktifTahmin);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _kontrolEdiliyor = false;
        _bilgiMesaji = _text.packageError;
      });
      return;
    }
    if (!mounted) return;

    if (!gecerli) {
      setState(() {
        _kontrolEdiliyor = false;
        _bilgiMesaji = _text.unknownWord(_aktifTahmin);
      });
      return;
    }

    final durumlar = WordleEngine.tahminiDegerlendir(_aktifTahmin, _gizliKelime,
        language: widget.dictionary.options.language);
    for (int i = 0; i < _wordLength; i++) {
      _klavyeRenginiGuncelle(_aktifTahmin[i], durumlar[i]);
    }

    final girilen = _aktifTahmin;
    final dogruBildi = girilen == _gizliKelime;

    setState(() {
      _tahminler.add(girilen);
      _satirDurumlari.add(durumlar);
      _aktifTahmin = '';
      _kontrolEdiliyor = false;

      if (dogruBildi) {
        _oyunBitti = true;
        _kazandi = true;
        final kazanilan = WordleEngine.puanHesapla(
          bildi: true,
          denemeSayisi: _tahminler.length,
        );
        _toplamPuan += kazanilan;
        _cozulenKelimeSayisi++;
        if (widget.oyuncuAdi.trim().isNotEmpty && widget.oyuncuAdi != 'Misafir') {
          GameLeaderboard.wordle
              .scores(widget.dictionary.options.language)
              .doc(widget.oyuncuAdi.trim())
              .set({
            'oyuncuAdi': widget.oyuncuAdi.trim(),
            'soloPuan': FieldValue.increment(kazanilan),
            'toplamPuan': FieldValue.increment(kazanilan),
            'sonGuncelleme': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }
      } else if (_tahminler.length >= WordleEngine.maksimumHak) {
        _oyunBitti = true;
        _kazandi = false;
      }
    });
  }

  // ==========================================================================
  // BÖLÜM 3: EKRAN TASARIMI
  // ==========================================================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FBF6),
      bottomNavigationBar: _oyunBitti
          ? const SafeArea(top: false, child: BottomBannerAdWidget())
          : null,
      appBar: AppBar(
        title: Text(
          _text.title,
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
        ),
        centerTitle: true,
        backgroundColor: green,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: green))
          : _loadFailed
          ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(_text.packageError),
              TextButton(onPressed: _yeniOyunBaslat, child: Text(_text.retry)),
            ]))
          : SafeArea(
        child: Column(
          children: [
            // Üst Bilgi Barı (Süresiz: Çözülen Kelime & Toplam Puan)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: const BoxDecoration(
                color: Color(0xFF1B5E20),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      '👤 ${widget.oyuncuAdi}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _text('Çözülen: $_cozulenKelimeSayisi', 'Solved: $_cozulenKelimeSayisi',
                            'Gelöst: $_cozulenKelimeSayisi', 'Resueltas: $_cozulenKelimeSayisi'),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        '⭐ $_toplamPuan ${_text.points}',
                        style: const TextStyle(
                          color: Colors.amber,
                          fontWeight: FontWeight.w900,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: WordleBoard(
                wordLength: _wordLength,
                guesses: _tahminler,
                evaluations: _satirDurumlari,
                draft: _oyunBitti ? '' : _aktifTahmin,
                animateTiles: true,
                feedback: _bilgiMesaji.isEmpty ? null : _tahminUyarisi(),
                footer: _oyunBitti ? _oyunSonuKarti() : null,
              ),
            ),

            if (!_oyunBitti) _turkceKlavye(),
          ],
        ),
      ),
    );
  }

  Widget _tahminUyarisi() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    decoration: BoxDecoration(
      color: const Color(0xFFFEE2E2),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.redAccent),
    ),
    child: Text(
      _bilgiMesaji,
      textAlign: TextAlign.center,
      style: const TextStyle(
        color: Color(0xFF991B1B),
        fontWeight: FontWeight.w800,
        fontSize: 13,
      ),
    ),
  );

  Widget _oyunSonuKarti() {
    final kazanilan = WordleEngine.puanHesapla(
      bildi: _kazandi,
      denemeSayisi: _tahminler.length,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _kazandi ? green : Colors.redAccent,
          width: 1.8,
        ),
      ),
      child: Column(
        children: [
          Text(
            _kazandi
                ? _text('🎉 Harika! ${_tahminler.length}. Hakta Bildin (+$kazanilan P)',
                    '🎉 Solved in ${_tahminler.length} guesses (+$kazanilan Pts)',
                    '🎉 In ${_tahminler.length} Versuchen gelöst (+$kazanilan Pkt)',
                    '🎉 Resuelta en ${_tahminler.length} intentos (+$kazanilan ptos.)')
                : _text('💡 Gizli Kelime: $_gizliKelime', '💡 Secret word: $_gizliKelime',
                    '💡 Gesuchtes Wort: $_gizliKelime', '💡 Palabra secreta: $_gizliKelime'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w900,
              color: _kazandi ? green : const Color(0xFFB91C1C),
            ),
          ),
          if (_kazandi) ...[
            const SizedBox(height: 4),
            Text(
              _text('Kelime: $_gizliKelime', 'Word: $_gizliKelime',
                  'Wort: $_gizliKelime', 'Palabra: $_gizliKelime'),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: ink,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  child: Text(
                    _text('Menüye Dön', 'Back to menu', 'Zum Menü', 'Volver al menú'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: green,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  onPressed: () async {
                    if (await waitForAdBreak(context) && mounted && _oyunBitti) {
                      await _yeniOyunBaslat();
                    }
                  },
                  icon: const Icon(Icons.replay_rounded),
                  label: Text(
                    _text.newWord,
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ),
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
