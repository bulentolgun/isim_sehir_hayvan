// ============================================================================
// SON HARF SOLO MODU (SAATLİ BOMBA ZİNCİRİ) - TAM DOSYA
// ============================================================================
import 'dart:async';
import 'package:flutter/material.dart';
import '../widgets/game_ui_text.dart';
import '../database/database_manifest.dart';
import '../widgets/game_letter_keyboard.dart';
import '../ad_service.dart';
import '../services/play_time_ad_gate.dart';
import 'son_harf_engine.dart';
import 'son_harf_dictionary.dart';

class SonHarfSoloPage extends StatefulWidget {
  final String oyuncuAdi;
  final SonHarfOptions options;
  final bool versusBot;

  const SonHarfSoloPage({
    super.key, required this.oyuncuAdi,
    this.options = const SonHarfOptions(),
    this.versusBot = false,
  });

  @override
  State<SonHarfSoloPage> createState() => _SonHarfSoloPageState();
}

class _SonHarfSoloPageState extends State<SonHarfSoloPage> {
  GameUiText get _ui => GameUiText(widget.options.language);

  String _text(String tr, String en, String de, String es) =>
      widget.options.language.text(tr, en, de, es);
  static const Color anaMercan = Color(0xFFE53935);
  static const Color koyuMercan = Color(0xFFB71C1C);
  static const Color acikMercan = Color(0xFFFFEBEE);
  static const Color zeminMercan = Color(0xFFFFF8F8);
  static const Color kenarMercan = Color(0xFFFFCDD2);

  static const int turSuresi = 12;

  bool _yukleniyor = true;
  bool _oyunBitti = false;
  bool _gonderiliyor = false;
  String? _paketHatasi;
  String? _sonucMesaji;
  SonHarfDictionary? _dictionary;

  String _sonKelime = '';
  String _beklenenHarf = '';
  String _yazilanEk = ''; // Beklenen harften sonra oyuncunun yazdığı harfler
  final List<String> _zincir = [];

  int _toplamPuan = 0;
  int _kalanSaniye = turSuresi;
  String _hataMesaji = '';
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _yeniOyunBaslat();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _yeniOyunBaslat() async {
    _timer?.cancel();
    setState(() {
      _yukleniyor = true;
      _paketHatasi = null;
    });
    final String baslangic;
    try {
      _dictionary ??= await SonHarfDictionary.prepare(widget.options);
      baslangic = await _dictionary!.opening();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _yukleniyor = false;
        _paketHatasi = _text('Seçilen kelime paketi açılamadı. $error', 'Could not open the selected word pack.', 'Das gewählte Wortpaket konnte nicht geöffnet werden.', 'No se pudo abrir el paquete de palabras seleccionado.');
      });
      return;
    }

    if (!mounted) return;
    setState(() {
      _zincir
        ..clear()
        ..add(baslangic);
      _sonKelime = baslangic;
      _beklenenHarf = widget.options.nextLetter(baslangic);
      _yazilanEk = '';
      _toplamPuan = 0;
      _kalanSaniye = turSuresi;
      _hataMesaji = '';
      _oyunBitti = false;
      _sonucMesaji = null;
      _yukleniyor = false;
    });

    _sayaciBaslat();
  }

  void _sayaciBaslat() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _oyunBitti) {
        t.cancel();
        return;
      }
      if (_kalanSaniye > 1) {
        setState(() => _kalanSaniye--);
      } else {
        t.cancel();
        _oyunuBitir();
      }
    });
  }

  void _klavyeBas(String tus) {
    if (_oyunBitti || _yukleniyor || _gonderiliyor) return;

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
      _kelimeGonder();
      return;
    }

    if (_yazilanEk.length < 14) {
      setState(() {
        _yazilanEk += tus;
        _hataMesaji = '';
      });
    }
  }

  Future<void> _kelimeGonder() async {
    if (_gonderiliyor) return;
    _gonderiliyor = true;
    final turnTimer = _timer;
    final tamKelime = '$_beklenenHarf$_yazilanEk';
    try {
      final hata = await _dictionary!.validate(tamKelime, _beklenenHarf, _zincir);
      if (!mounted || _oyunBitti || _yukleniyor || _timer != turnTimer) return;
      if (hata != null) {
        setState(() {
          _hataMesaji = hata;
          _yazilanEk = '';
        });
        return;
      }
      final kazanilan = SonHarfEngine.puanHesapla(tamKelime, _kalanSaniye);
      setState(() {
        _zincir.add(tamKelime);
        _sonKelime = tamKelime;
        _beklenenHarf = widget.options.nextLetter(tamKelime);
        _yazilanEk = '';
        _toplamPuan += kazanilan;
        _kalanSaniye = turSuresi;
        _hataMesaji = '';
      });
      if (widget.versusBot) {
        _timer?.cancel();
        await _botOyna();
      }
    } catch (_) {
      if (mounted && !_oyunBitti && !_yukleniyor && _timer == turnTimer) {
        setState(() => _hataMesaji = _ui.readPackFailed);
      }
    } finally {
      _gonderiliyor = false;
    }
  }

  Future<void> _botOyna() async {
    final String? word;
    try {
      word = await _dictionary!.botAnswer(_beklenenHarf, _zincir);
    } catch (_) {
      if (mounted) {
        await _oyunuBitir(message: _ui.readPackFailed);
      }
      return;
    }
    if (!mounted) return;
    if (word case final String reply) {
      setState(() {
        _zincir.add(reply);
        _sonKelime = reply;
        _beklenenHarf = widget.options.nextLetter(reply);
      });
      _sayaciBaslat();
    } else {
      await _oyunuBitir(message: _text('Bot "$_beklenenHarf" ile başlayamadı. Kazandın!', 'The bot couldn’t find a word starting with “$_beklenenHarf”. You win!', 'Der Bot hat kein Wort mit „$_beklenenHarf“ gefunden. Du hast gewonnen!', 'El bot no encontró una palabra que empiece por «$_beklenenHarf». ¡Has ganado!'));
    }
  }

  Future<void> _oyunuBitir({String? message}) async {
    _timer?.cancel();
    setState(() {
      _kalanSaniye = 0;
      _oyunBitti = true;
      _sonucMesaji = message;
    });
    await SonHarfEngine.skorKaydet(
      oyuncuAdi: widget.oyuncuAdi,
      kazanilanPuan: _toplamPuan,
      isArena: false,
      language: widget.options.language,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: zeminMercan,
      bottomNavigationBar: _oyunBitti
          ? const SafeArea(top: false, child: BottomBannerAdWidget())
          : null,
      appBar: AppBar(
        title: Text(
          _text('SON HARF ZİNCİRİ', 'LAST LETTER', 'LETZTER BUCHSTABE', 'ÚLTIMA LETRA'),
          style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.6),
        ),
        centerTitle: true,
        backgroundColor: anaMercan,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _yukleniyor
          ? const Center(child: CircularProgressIndicator(color: anaMercan))
          : _paketHatasi != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_paketHatasi!, textAlign: TextAlign.center),
                    OutlinedButton(onPressed: _yeniOyunBaslat,
                        child: Text(_text('Tekrar Dene', 'Try again', 'Erneut versuchen', 'Reintentar'))),
                  ],
                ),
              ),
            )
          : SafeArea(
        child: _oyunBitti ? _sonucEkrani() : _oyunEkrani(),
      ),
    );
  }

  Widget _oyunEkrani() {
    final sonHarfHam = _sonKelime[_sonKelime.length - 1];
    final yumusakGDonustu = sonHarfHam == 'Ğ';

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: Column(
                  children: [
                    Row(
                      children: [
                        _ustKart(_text('ZİNCİR', 'CHAIN', 'KETTE', 'CADENA'), '${_zincir.length - 1}',
                            Icons.link_rounded, anaMercan),
                        const SizedBox(width: 8),
                        _ustKart(_text('PUAN', 'SCORE', 'PUNKTE', 'PUNTOS'), '$_toplamPuan', Icons.stars_rounded,
                            const Color(0xFFF59E0B)),
                        const SizedBox(width: 8),
                        _ustKart(
                          'BOMBA',
                          '💣 ${_kalanSaniye}s',
                          Icons.timer_rounded,
                          _kalanSaniye <= 4 ? Colors.red : koyuMercan,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Önceki Kelimeler Şeridi
                    SizedBox(
                      height: 36,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        reverse: true,
                        itemCount: _zincir.length,
                        separatorBuilder: (_, __) => const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 4),
                          child: Icon(Icons.arrow_back_rounded,
                              size: 14, color: anaMercan),
                        ),
                        itemBuilder: (_, idx) {
                          final k = _zincir[_zincir.length - 1 - idx];
                          final aktif = idx == 0;
                          return Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: aktif ? anaMercan : Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: kenarMercan),
                            ),
                            child: Text(
                              k,
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                                color: aktif ? Colors.white : koyuMercan,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Ana Kelime & Yeni Giriş Kutusu
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: kenarMercan, width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: anaMercan.withValues(alpha: 0.08),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Text(
                            _text('SON KELİME', 'LAST WORD', 'LETZTES WORT', 'ÚLTIMA PALABRA'),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Colors.grey,
                              letterSpacing: 1.1,
                            ),
                          ),
                          const SizedBox(height: 6),
                          RichText(
                            text: TextSpan(
                              style: const TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 2,
                                color: koyuMercan,
                              ),
                              children: [
                                TextSpan(
                                  text: _sonKelime.substring(
                                      0, _sonKelime.length - 1),
                                ),
                                TextSpan(
                                  text: sonHarfHam,
                                  style: const TextStyle(
                                    color: anaMercan,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (yumusakGDonustu) ...[
                            const SizedBox(height: 4),
                            Text(
                              _text('(Ğ ile bittiği için G harfiyle devam edilir)', '(The word ends in Ğ, so continue with G.)', '(Das Wort endet auf Ğ. Spiele mit G weiter.)', '(La palabra termina en Ğ, así que continúa con G.)'),
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: anaMercan),
                            ),
                          ],
                          const SizedBox(height: 20),

                          // Oyuncunun Yazdığı Kelime Alanı
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                            decoration: BoxDecoration(
                              color: zeminMercan,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: anaMercan, width: 2),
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
                                    _beklenenHarf,
                                    style: const TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    _yazilanEk.isEmpty ? '...' : _yazilanEk,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 24,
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
                            const SizedBox(height: 12),
                            Text(
                              _hataMesaji,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: anaMercan,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        _turkceKlavye(),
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
          border: Border.all(color: kenarMercan),
        ),
        child: Column(
          children: [
            Icon(ikon, color: renk, size: 19),
            const SizedBox(height: 3),
            Text(deger,
                style: TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w900, color: renk)),
            Text(baslik,
                style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.black54)),
          ],
        ),
      ),
    );
  }

  Widget _turkceKlavye() => GameLetterKeyboard(
    language: widget.options.language,
    rows: widget.options.keyboard,
    onKey: _klavyeBas,
    accent: koyuMercan,
    dividerColor: kenarMercan,
    keyColors: (key) => key == 'SİL'
        ? (background: acikMercan, foreground: koyuMercan)
        : (background: zeminMercan, foreground: koyuMercan),
  );

  Widget _sonucEkrani() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: kenarMercan),
            ),
            child: Column(
              children: [
                const Text('💥', style: TextStyle(fontSize: 64)),
                const SizedBox(height: 8),
                Text(
                  _sonucMesaji ?? _text('SÜRE BİTTİ, BOMBA PATLADI!', 'TIME IS UP!', 'ZEIT ABGELAUFEN!', '¡SE ACABÓ EL TIEMPO!'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      color: koyuMercan),
                ),
                const SizedBox(height: 10),
                Text(
                  _text('Kurulan Zincir: ${_zincir.length - 1} Kelime', 'Chain length: ${_zincir.length - 1} words', 'Kettenlänge: ${_zincir.length - 1} Wörter', 'Longitud de la cadena: ${_zincir.length - 1} palabras'),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  _text('$_toplamPuan PUAN', '$_toplamPuan PTS', '$_toplamPuan PKT.', '$_toplamPuan PTS.'),
                  style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                      color: anaMercan),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: anaMercan,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                    onPressed: () async {
                      if (await waitForAdBreak(context) && mounted && _oyunBitti) {
                        await _yeniOyunBaslat();
                      }
                    },
                    icon: const Icon(Icons.replay_rounded),
                    label: Text(_text('YENİDEN OYNA', 'PLAY AGAIN', 'ERNEUT SPIELEN', 'JUGAR OTRA VEZ'),
                        style: const TextStyle(fontWeight: FontWeight.w900)),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(_text('Menüye Dön', 'Back to menu', 'Zum Menü', 'Volver al menú')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
// ============================================================================
// DOSYA SONU
// ============================================================================
