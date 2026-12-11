import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../database/database_manifest.dart';
import '../widgets/game_letter_keyboard.dart';
import '../ad_service.dart';
import '../services/play_time_ad_gate.dart';
import 'harf_al_engine.dart';
import 'harf_al_dictionary.dart' hide HarfAlSoru;

class HarfAlSoloPage extends StatefulWidget {
  final String oyuncuAdi;
  final HarfAlOptions options;

  const HarfAlSoloPage({
    super.key,
    required this.oyuncuAdi,
    this.options = const HarfAlOptions(),
  });

  @override
  State<HarfAlSoloPage> createState() => _HarfAlSoloPageState();
}

class _HarfAlSoloPageState extends State<HarfAlSoloPage> {
  String _text(String tr, String en, String de, String es) =>
      widget.options.language.text(tr, en, de, es);
  static const Color anaMavi = Color(0xFF1E88E5);
  static const Color koyuMavi = Color(0xFF0D47A1);
  static const Color acikMavi = Color(0xFFE3F2FD);
  static const Color zeminMavi = Color(0xFFF3F8FE);
  static const Color kenarMavi = Color(0xFFBBDEFB);

  List<HarfAlSoru> _sorular = [];
  bool _yukleniyor = true;
  String? _paketHatasi;
  HarfAlDictionary? _dictionary;
  int _soruIndex = 0;
  int _toplamPuan = 0;

  // Süre yönetimi: 240 sn genel süre + Cevapla'ya basınca 20 sn tahmin süresi
  int _genelSure = 240;
  int _cevaplamaSuresi = 20;
  bool _cevapModunda = false;
  Timer? _timer;

  // Harf kutuları ve oyuncu girişi
  final Set<int> _acilanIndeksler = {};
  final List<String> _girilenHarfler = [];
  bool _soruBitti = false;
  bool _dogruBildi = false;
  bool _oyunBitti = false;
  String _durumMesaji = '';

  HarfAlSoru get _aktifSoru => _sorular[_soruIndex];
  int get _alinanHarfSayisi => _acilanIndeksler.length;
  int get _soruPotansiyelPuani =>
      max(0, (_aktifSoru.harfSayisi - _alinanHarfSayisi) * 100);

  @override
  void initState() {
    super.initState();
    _oyunuBaslat();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _oyunuBaslat() async {
    _timer?.cancel();
    setState(() {
      _yukleniyor = true;
      _paketHatasi = null;
    });
    final List<HarfAlSoru> liste;
    try {
      _dictionary ??= await HarfAlDictionary.prepare(widget.options);
      liste = _dictionary!.pick();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _yukleniyor = false;
        _paketHatasi = _text('Seçilen soru paketi açılamadı. $error', 'Could not open the selected question pack.', 'Das gewählte Fragenpaket konnte nicht geöffnet werden.', 'No se pudo abrir el paquete de preguntas seleccionado.');
      });
      return;
    }
    if (!mounted) return;
    setState(() {
      _sorular = liste;
      _soruIndex = 0;
      _toplamPuan = 0;
      _genelSure = 240;
      _oyunBitti = false;
      _yukleniyor = false;
    });
    _soruyuHazirla();
    _sayaciBaslat();
  }

  void _soruyuHazirla() {
    _acilanIndeksler.clear();
    _girilenHarfler.clear();
    _cevapModunda = false;
    _cevaplamaSuresi = 20;
    _soruBitti = false;
    _dogruBildi = false;
    _durumMesaji = '';
  }

  void _sayaciBaslat() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _oyunBitti) {
        timer.cancel();
        return;
      }
      if (_soruBitti) return;

      setState(() {
        if (_cevapModunda) {
          if (_cevaplamaSuresi > 1) {
            _cevaplamaSuresi--;
          } else {
            _cevaplamaSuresi = 0;
            _soruyuSonlandir(bildi: false, sebep: _text('20 saniyelik tahmin süresi doldu!', 'Your 20 seconds to answer are up!', 'Deine 20 Sekunden zum Antworten sind abgelaufen!', '¡Se acabaron los 20 segundos para responder!'));
          }
        } else {
          if (_genelSure > 1) {
            _genelSure--;
          } else {
            _genelSure = 0;
            _oyunuBitir();
          }
        }
      });
    });
  }

  void _harfAl() {
    if (_soruBitti || _cevapModunda || _oyunBitti) return;
    final kapaliIndeksler = List.generate(_aktifSoru.harfSayisi, (i) => i)
        .where((i) => !_acilanIndeksler.contains(i))
        .toList();

    if (kapaliIndeksler.isEmpty) return;

    final secilen = kapaliIndeksler[Random().nextInt(kapaliIndeksler.length)];
    setState(() {
      _acilanIndeksler.add(secilen);
    });

    // Bütün harfler açıldıysa soru 0 puanla tamamlanır
    if (_acilanIndeksler.length >= _aktifSoru.harfSayisi) {
      _soruyuSonlandir(
        bildi: false,
        sebep: _text('Tüm harfler açıldı (0 Puan).', 'All letters revealed (0 pts).', 'Alle Buchstaben aufgedeckt (0 Pkt.).', 'Se revelaron todas las letras (0 pts.).'),
      );
    }
  }

  void _cevaplaModunaGec() {
    if (_soruBitti || _cevapModunda || _oyunBitti) return;
    setState(() {
      _cevapModunda = true;
      _cevaplamaSuresi = 20;
      _girilenHarfler.clear();
      _durumMesaji = '';
    });
  }

  List<int> get _bosKutular => List.generate(_aktifSoru.harfSayisi, (i) => i)
      .where((i) => !_acilanIndeksler.contains(i))
      .toList();

  void _klavyeBas(String tus) {
    if (!_cevapModunda || _soruBitti || _oyunBitti) return;

    if (tus == 'SİL') {
      if (_girilenHarfler.isNotEmpty) {
        setState(() {
          _girilenHarfler.removeLast();
          _durumMesaji = '';
        });
      }
      return;
    }

    if (tus == 'ENTER') {
      _tahminiKontrolEt();
      return;
    }

    if (_girilenHarfler.length < _bosKutular.length) {
      setState(() {
        _girilenHarfler.add(tus);
        _durumMesaji = '';
      });
    }
  }

  void _tahminiKontrolEt() {
    final boslar = _bosKutular;
    if (_girilenHarfler.length < boslar.length) {
      setState(() => _durumMesaji = _text('Lütfen tüm boş kutuları doldurun.', 'Fill in all the empty boxes.', 'Fülle alle leeren Felder aus.', 'Rellena todas las casillas vacías.'));
      return;
    }

    final buffer = StringBuffer();
    int girisPtr = 0;
    for (int i = 0; i < _aktifSoru.harfSayisi; i++) {
      if (_acilanIndeksler.contains(i)) {
        buffer.write(_aktifSoru.kelime[i]);
      } else {
        buffer.write(_girilenHarfler[girisPtr++]);
      }
    }

    final kurulan = buffer.toString();
    if (kurulan == _aktifSoru.kelime) {
      _soruyuSonlandir(bildi: true, sebep: _text('Tebrikler! Doğru bildin 🎉', 'Well done! That is correct 🎉', 'Gut gemacht! Das ist richtig 🎉', '¡Bien hecho! Es correcto 🎉'));
    } else {
      setState(() {
        _girilenHarfler.clear();
        _durumMesaji = _text('"$kurulan" doğru değil, tekrar dene!', '“$kurulan” is incorrect. Try again!', '„$kurulan“ ist nicht richtig. Versuche es erneut!', '«$kurulan» no es correcto. ¡Inténtalo de nuevo!');
      });
    }
  }

  void _soruyuSonlandir({required bool bildi, required String sebep}) {
    final kazanilan = bildi ? _soruPotansiyelPuani : 0;
    setState(() {
      _soruBitti = true;
      _dogruBildi = bildi;
      _cevapModunda = false;
      _toplamPuan += kazanilan;
      _durumMesaji = bildi
          ? _text('$sebep (+$kazanilan Puan)', '$sebep (+$kazanilan pts)', '$sebep (+$kazanilan Pkt.)', '$sebep (+$kazanilan pts.)')
          : _text('$sebep Doğru Cevap: ${_aktifSoru.kelime}', '$sebep Correct answer: ${_aktifSoru.kelime}', '$sebep Richtige Antwort: ${_aktifSoru.kelime}', '$sebep Respuesta correcta: ${_aktifSoru.kelime}');
    });
  }

  Future<void> _sonrakiSoru() async {
    if (!await waitForAdBreak(context) || !mounted || !_soruBitti || _oyunBitti) return;
    if (_soruIndex + 1 >= _sorular.length) {
      _oyunuBitir();
    } else {
      setState(() {
        _soruIndex++;
        _soruyuHazirla();
      });
    }
  }

  Future<void> _oyunuBitir() async {
    _timer?.cancel();
    setState(() => _oyunBitti = true);
    await HarfAlEngine.skorKaydet(
      oyuncuAdi: widget.oyuncuAdi,
      kazanilanPuan: _toplamPuan,
      isArena: false,
      language: widget.options.language,
    );
  }

  String _sureFormat(int sn) {
    final dk = (sn ~/ 60).toString().padLeft(2, '0');
    final s = (sn % 60).toString().padLeft(2, '0');
    return '$dk:$s';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: zeminMavi,
      bottomNavigationBar: _oyunBitti
          ? const SafeArea(top: false, child: BottomBannerAdWidget())
          : null,
      appBar: AppBar(
        title: Text(
          _text('HARF AL', 'LETTER QUIZ', 'BUCHSTABENQUIZ', 'CONCURSO DE LETRAS'),
          style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.6),
        ),
        centerTitle: true,
        backgroundColor: anaMavi,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _yukleniyor
          ? const Center(child: CircularProgressIndicator(color: anaMavi))
          : _paketHatasi != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_paketHatasi!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    OutlinedButton(
                        onPressed: _oyunuBaslat,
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
    final boslar = _bosKutular;
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  children: [
                    // Üst Durum Kartları
                    Row(
                      children: [
                        _ustBilgi(_text('SORU', 'QUESTION', 'FRAGE', 'PREGUNTA'), '${_soruIndex + 1}/14',
                            Icons.help_outline_rounded, anaMavi),
                        const SizedBox(width: 8),
                        _ustBilgi(_text('PUAN', 'SCORE', 'PUNKTE', 'PUNTOS'), '$_toplamPuan', Icons.stars_rounded,
                            const Color(0xFFF59E0B)),
                        const SizedBox(width: 8),
                        _ustBilgi(
                          _cevapModunda ? _text('TAHMİN', 'GUESS', 'RATEN', 'INTENTO') : _text('SÜRE', 'TIME', 'ZEIT', 'TIEMPO'),
                          _cevapModunda
                              ? '${_cevaplamaSuresi}s'
                              : _sureFormat(_genelSure),
                          Icons.timer_rounded,
                          _cevapModunda || _genelSure <= 20
                              ? Colors.redAccent
                              : koyuMavi,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Ana Soru & Tanım Paneli
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: kenarMavi),
                        boxShadow: [
                          BoxShadow(
                            color: anaMavi.withValues(alpha: 0.08),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 5),
                                decoration: BoxDecoration(
                                  color: acikMavi,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  _text('${_aktifSoru.harfSayisi} HARFLİ', '${_aktifSoru.harfSayisi} LETTERS', '${_aktifSoru.harfSayisi} BUCHSTABEN', '${_aktifSoru.harfSayisi} LETRAS'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: koyuMavi,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 5),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDCFCE7),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  _text('Değer: $_soruPotansiyelPuani P', 'Value: $_soruPotansiyelPuani pts', 'Wert: $_soruPotansiyelPuani Pkt.', 'Valor: $_soruPotansiyelPuani pts.'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF15803D),
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _aktifSoru.tanim,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 17,
                              height: 1.4,
                              fontWeight: FontWeight.w800,
                              color: koyuMavi,
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Harf Kutuları (her zaman tek sırada sığar)
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final count = _aktifSoru.harfSayisi > 0
                                  ? _aktifSoru.harfSayisi
                                  : 1;
                              final double gap =
                                  count >= 10 ? 3.5 : (count >= 8 ? 4.5 : 6.0);
                              final double available =
                                  constraints.maxWidth - gap * (count - 1);
                              final double boxW =
                                  (available / count).clamp(20.0, 44.0);
                              final double boxH =
                                  (boxW * 1.18).clamp(32.0, 48.0);
                              final double fontSize =
                                  (boxW * 0.56).clamp(13.0, 21.0);
                              final double radius =
                                  (boxW * 0.25).clamp(6.0, 11.0);

                              return FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: List.generate(count, (i) {
                                    final bool ipucuAcik =
                                        _acilanIndeksler.contains(i);
                                    final int bosSira = boslar.indexOf(i);
                                    String gosterilen = '';

                                    if (_soruBitti || ipucuAcik) {
                                      gosterilen = _aktifSoru.kelime[i];
                                    } else if (_cevapModunda &&
                                        bosSira != -1 &&
                                        bosSira < _girilenHarfler.length) {
                                      gosterilen = _girilenHarfler[bosSira];
                                    }

                                    Color kutuRenk = zeminMavi;
                                    Color kenarRenk = kenarMavi;
                                    Color yaziRenk = koyuMavi;

                                    if (_soruBitti) {
                                      kutuRenk = _dogruBildi
                                          ? const Color(0xFFDCFCE7)
                                          : const Color(0xFFFEE2E2);
                                      kenarRenk = _dogruBildi
                                          ? const Color(0xFF22C55E)
                                          : Colors.redAccent;
                                    } else if (ipucuAcik) {
                                      kutuRenk = acikMavi;
                                      kenarRenk = anaMavi;
                                    } else if (_cevapModunda &&
                                        gosterilen.isNotEmpty) {
                                      kutuRenk = const Color(0xFFFEF3C7);
                                      kenarRenk = const Color(0xFFF59E0B);
                                    }

                                    return Padding(
                                      padding: EdgeInsets.only(
                                          right: i == count - 1 ? 0 : gap),
                                      child: Container(
                                        width: boxW,
                                        height: boxH,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: kutuRenk,
                                          borderRadius:
                                              BorderRadius.circular(radius),
                                          border: Border.all(
                                              color: kenarRenk, width: 1.8),
                                        ),
                                        child: Text(
                                          gosterilen,
                                          style: TextStyle(
                                            fontSize: fontSize,
                                            fontWeight: FontWeight.w900,
                                            color: yaziRenk,
                                          ),
                                        ),
                                      ),
                                    );
                                  }),
                                ),
                              );
                            },
                          ),

                          if (_durumMesaji.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: _soruBitti
                                    ? (_dogruBildi
                                    ? const Color(0xFFE7F9EE)
                                    : const Color(0xFFFFE8ED))
                                    : const Color(0xFFFEF3C7),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                _durumMesaji,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: _soruBitti
                                      ? (_dogruBildi
                                      ? const Color(0xFF166534)
                                      : const Color(0xFFBE123C))
                                      : const Color(0xFFB45309),
                                ),
                              ),
                            ),
                          ],

                          const SizedBox(height: 18),

                          if (!_soruBitti && !_cevapModunda)
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: anaMavi,
                                      side: const BorderSide(
                                          color: anaMavi, width: 1.6),
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 14),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                          BorderRadius.circular(14)),
                                    ),
                                    onPressed: _harfAl,
                                    icon: const Icon(
                                        Icons.lightbulb_outline_rounded),
                                    label: Text(
                                      _text('Harf Al (-100)', 'Reveal a letter (-100)', 'Buchstaben aufdecken (-100)', 'Revelar letra (-100)'),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w900),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: const Color(0xFF16A34A),
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 14),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                          BorderRadius.circular(14)),
                                    ),
                                    onPressed: _cevaplaModunaGec,
                                    icon: const Icon(
                                        Icons.pause_circle_filled_rounded),
                                    label: Text(
                                      _text('Cevapla', 'Answer', 'Antworten', 'Responder'),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w900),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          else if (_soruBitti)
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: anaMavi,
                                  padding:
                                  const EdgeInsets.symmetric(vertical: 15),
                                ),
                                onPressed: _sonrakiSoru,
                                icon: const Icon(Icons.arrow_forward_rounded),
                                label: Text(
                                  _soruIndex + 1 >= _sorular.length
                                      ? _text('SONUÇLARI GÖR', 'SEE RESULTS', 'ERGEBNISSE ANSEHEN', 'VER RESULTADOS')
                                      : _text('SONRAKİ SORU', 'NEXT QUESTION', 'NÄCHSTE FRAGE', 'SIGUIENTE PREGUNTA'),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w900),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (_cevapModunda && !_soruBitti) _turkceKlavye(),
      ],
    );
  }

  Widget _ustBilgi(String baslik, String deger, IconData ikon, Color renk) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: kenarMavi),
        ),
        child: Column(
          children: [
            Icon(ikon, color: renk, size: 19),
            const SizedBox(height: 3),
            Text(deger,
                style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: koyuMavi)),
            Text(baslik,
                style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF546E7A))),
          ],
        ),
      ),
    );
  }

  Widget _turkceKlavye() => GameLetterKeyboard(
    language: widget.options.language,
    rows: HarfAlOptions.keyboard(widget.options.language),
    onKey: _klavyeBas,
    accent: koyuMavi,
    dividerColor: kenarMavi,
    submitLabel: _text('ONAYLA', 'SUBMIT', 'ABGEBEN', 'ENVIAR'),
    keyColors: (key) => key == 'SİL'
        ? (background: acikMavi, foreground: koyuMavi)
        : (background: zeminMavi, foreground: koyuMavi),
  );

  Widget _sonucEkrani() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: kenarMavi),
            ),
            child: Column(
              children: [
                const Icon(Icons.emoji_events_rounded,
                    size: 84, color: Color(0xFFF59E0B)),
                const SizedBox(height: 12),
                Text(
                  _text('YARIŞMA TAMAMLANDI!', 'QUIZ COMPLETE!', 'QUIZ BEENDET!', '¡CONCURSO TERMINADO!'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w900,
                      color: koyuMavi),
                ),
                const SizedBox(height: 8),
                Text(widget.oyuncuAdi,
                    style: const TextStyle(
                        color: Color(0xFF546E7A), fontSize: 16)),
                const SizedBox(height: 10),
                Text(
                  _text('$_toplamPuan / 9800 PUAN', '$_toplamPuan / 9800 PTS', '$_toplamPuan / 9800 PKT.', '$_toplamPuan / 9800 PTS.'),
                  style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: anaMavi),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: anaMavi,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                    onPressed: () async {
                      if (await waitForAdBreak(context) && mounted && _oyunBitti) {
                        await _oyunuBaslat();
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
