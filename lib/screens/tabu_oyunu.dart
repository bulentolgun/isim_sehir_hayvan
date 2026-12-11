import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show AssetBundle;

import '../ad_service.dart';
import '../services/play_time_ad_gate.dart';

class TabuKarti {
  final String kategoriId;
  final String anaKelime;
  final List<String> yasakliKelimeler;

  const TabuKarti({
    required this.kategoriId,
    required this.anaKelime,
    required this.yasakliKelimeler,
  });

  /// 1 kelime: +1, 2 kelime: +2, 3+ kelime: +3 puan
  int get puanDegeri {
    final kelimeSayisi = anaKelime.trim().split(RegExp(r'\s+')).length;
    return kelimeSayisi.clamp(1, 3);
  }

  factory TabuKarti.fromJson(String kategoriId, Map<String, dynamic> json) {
    return TabuKarti(
      kategoriId: kategoriId,
      anaKelime: (json['kelime'] as String).trim(),
      yasakliKelimeler: List<String>.from(json['yasaklar'] as List),
    );
  }
}

class TabuKategorisi {
  final String id;
  final String ad;
  final List<TabuKarti> kartlar;

  const TabuKategorisi({
    required this.id,
    required this.ad,
    required this.kartlar,
  });
}

enum _OyunAsamasi { yukleniyor, kurulum, oynaniyor, turOzeti, oyunBitti }

class TabuOyunuEkrani extends StatefulWidget {
  const TabuOyunuEkrani({super.key});

  @override
  State<TabuOyunuEkrani> createState() => _TabuOyunuEkraniState();
}

class _TabuOyunuEkraniState extends State<TabuOyunuEkrani> {
  final _aTakimiCtrl = TextEditingController();
  final _bTakimiCtrl = TextEditingController();
  String? _dil;

  String _t(String tr, String en, String de, String es) => switch (_dil) {
        'en' => en,
        'de' => de,
        'es' => es,
        _ => tr,
      };

  _OyunAsamasi _asama = _OyunAsamasi.yukleniyor;
  List<TabuKategorisi> _tumKategoriler = [];
  Set<String> _seciliKategoriIdleri = {};

  int _secilenSure = 90;
  int _hedefPuan = 25;
  final int _maksPas = 3;

  int _aSkor = 0;
  int _bSkor = 0;
  bool _siraATakiminda = true;

  final List<TabuKarti> _aktifDeste = [];
  final Set<String> _kullanilanKelimeler = {};

  // Pas geçilen eski kelimeler
  final List<TabuKarti> _pasKartlari = [];
  int _eskiKartIndeksi = 0;

  int _kalanSure = 90;
  int _kalanPas = 3;
  int _turKazanilanPuan = 0;
  int _turTabuSayisi = 0;
  int _turPasSayisi = 0;
  Timer? _sayac;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final dil = Localizations.localeOf(context).languageCode;
    if (_dil == dil) return;
    final eskiA = _t('A Takımı', 'Team A', 'Team A', 'Equipo A');
    final eskiB = _t('B Takımı', 'Team B', 'Team B', 'Equipo B');
    _dil = dil;
    if (_aTakimiCtrl.text.isEmpty || _aTakimiCtrl.text == eskiA) {
      _aTakimiCtrl.text = _t('A Takımı', 'Team A', 'Team A', 'Equipo A');
    }
    if (_bTakimiCtrl.text.isEmpty || _bTakimiCtrl.text == eskiB) {
      _bTakimiCtrl.text = _t('B Takımı', 'Team B', 'Team B', 'Equipo B');
    }
    _sayac?.cancel();
    _asama = _OyunAsamasi.yukleniyor;
    _kutuphaneyiYukle(dil, DefaultAssetBundle.of(context));
  }

  Future<void> _kutuphaneyiYukle(String dil, AssetBundle assets) async {
    final yerellesmis = const {'en', 'de', 'es'}.contains(dil);
    final hamMetin = await assets.loadString(yerellesmis
        ? 'assets/data/tabu_kartlari_diller.json'
        : 'assets/data/tabu_kartlari_genisletilmis.json');
    final veri = jsonDecode(hamMetin) as Map<String, dynamic>;
    final kategoriListesi = veri[yerellesmis ? dil : 'kategoriler'] as List<dynamic>;

    final yuklenenler = <TabuKategorisi>[];
    for (final item in kategoriListesi) {
      final map = item as Map<String, dynamic>;
      final id = map['id'] as String;
      final ad = map['ad'] as String;
      final kartlar = (map['kartlar'] as List<dynamic>)
          .map((k) => TabuKarti.fromJson(id, k as Map<String, dynamic>))
          .toList();
      yuklenenler.add(TabuKategorisi(id: id, ad: ad, kartlar: kartlar));
    }

    if (!mounted || _dil != dil) return;
    setState(() {
      _tumKategoriler = yuklenenler;
      _seciliKategoriIdleri = yuklenenler.map((e) => e.id).toSet();
      _asama = _OyunAsamasi.kurulum;
    });
  }

  void _desteyiHazirla({bool gecmisiSifirla = false}) {
    if (gecmisiSifirla) {
      _kullanilanKelimeler.clear();
    }

    final havuz = <TabuKarti>[];
    for (final kat in _tumKategoriler) {
      if (_seciliKategoriIdleri.contains(kat.id)) {
        havuz.addAll(
          kat.kartlar.where((k) => !_kullanilanKelimeler.contains(k.anaKelime)),
        );
      }
    }

    // Seçili kategorilerdeki tüm kartlar tüketildiyse havuzu yeniden doldur
    if (havuz.isEmpty) {
      _kullanilanKelimeler.clear();
      for (final kat in _tumKategoriler) {
        if (_seciliKategoriIdleri.contains(kat.id)) {
          havuz.addAll(kat.kartlar);
        }
      }
    }

    havuz.shuffle(Random());
    _aktifDeste
      ..clear()
      ..addAll(havuz);
  }

  bool get _eskiKelimeModundaMi => _kalanPas == 0;

  TabuKarti get _aktifKart {
    if (_eskiKelimeModundaMi) {
      if (_eskiKartIndeksi >= _pasKartlari.length) {
        _eskiKartIndeksi = 0;
      }
      return _pasKartlari[_eskiKartIndeksi];
    }

    if (_aktifDeste.isEmpty) {
      _desteyiHazirla();
    }
    return _aktifDeste.last;
  }

  void _siradakiYeniKartaGec() {
    if (_aktifDeste.isNotEmpty) {
      final biten = _aktifDeste.removeLast();
      _kullanilanKelimeler.add(biten.anaKelime);
    }
    if (_aktifDeste.isEmpty) {
      _desteyiHazirla();
    }
  }

  Future<void> _yeniOyunuBaslat() async {
    if (!await waitForAdBreak(context) || !mounted ||
        _asama != _OyunAsamasi.kurulum || _seciliKategoriIdleri.isEmpty) {
      return;
    }
    setState(() {
      _aSkor = 0;
      _bSkor = 0;
      _siraATakiminda = true;
      _desteyiHazirla(gecmisiSifirla: true);
    });
    _turuBaslat();
  }

  void _turuBaslat() {
    _sayac?.cancel();
    setState(() {
      _asama = _OyunAsamasi.oynaniyor;
      _kalanSure = _secilenSure;
      _kalanPas = _maksPas;
      _pasKartlari.clear();
      _eskiKartIndeksi = 0;
      _turKazanilanPuan = 0;
      _turTabuSayisi = 0;
      _turPasSayisi = 0;
    });

    _sayac = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_kalanSure <= 1) {
        timer.cancel();
        _turuBitir();
      } else {
        setState(() => _kalanSure--);
      }
    });
  }

  void _skorGuncelle(int degisim) {
    if (_siraATakiminda) {
      _aSkor += degisim;
    } else {
      _bSkor += degisim;
    }
  }

  void _dogruBasildi() {
    final kazanilan = _aktifKart.puanDegeri;

    setState(() {
      _turKazanilanPuan += kazanilan;
      _skorGuncelle(kazanilan);

      if (_eskiKelimeModundaMi) {
        _pasKartlari.removeAt(_eskiKartIndeksi);
        if (_pasKartlari.isNotEmpty) {
          _eskiKartIndeksi %= _pasKartlari.length;
        }
      } else {
        _siradakiYeniKartaGec();
      }
    });

    if (_aSkor >= _hedefPuan || _bSkor >= _hedefPuan) {
      _sayac?.cancel();
      setState(() => _asama = _OyunAsamasi.oyunBitti);
      return;
    }

    if (_eskiKelimeModundaMi && _pasKartlari.isEmpty) {
      _sayac?.cancel();
      _turuBitir();
    }
  }

  void _tabuBasildi() {
    setState(() {
      _turTabuSayisi++;
      _skorGuncelle(-2);

      if (_eskiKelimeModundaMi) {
        _pasKartlari.removeAt(_eskiKartIndeksi);
        if (_pasKartlari.isNotEmpty) {
          _eskiKartIndeksi %= _pasKartlari.length;
        }
      } else {
        _siradakiYeniKartaGec();
      }
    });

    if (_eskiKelimeModundaMi && _pasKartlari.isEmpty) {
      _sayac?.cancel();
      _turuBitir();
    }
  }

  void _pasBasildi() {
    if (_eskiKelimeModundaMi) {
      if (_pasKartlari.length > 1) {
        setState(() {
          _eskiKartIndeksi = (_eskiKartIndeksi + 1) % _pasKartlari.length;
        });
      }
      return;
    }

    setState(() {
      _pasKartlari.add(_aktifKart);
      _kalanPas--;
      _turPasSayisi++;
      _skorGuncelle(-1);
      _siradakiYeniKartaGec();

      if (_kalanPas == 0) {
        _eskiKartIndeksi = 0;
      }
    });
  }

  void _turuBitir() {
    setState(() {
      _asama = (_aSkor >= _hedefPuan || _bSkor >= _hedefPuan)
          ? _OyunAsamasi.oyunBitti
          : _OyunAsamasi.turOzeti;
    });
  }

  Future<void> _sonrakiTakimaGec() async {
    if (!await waitForAdBreak(context) || !mounted ||
        _asama != _OyunAsamasi.turOzeti) {
      return;
    }
    setState(() {
      _siraATakiminda = !_siraATakiminda;
      if (!_eskiKelimeModundaMi) {
        _siradakiYeniKartaGec();
      }
    });
    _turuBaslat();
  }

  @override
  void dispose() {
    _sayac?.cancel();
    _aTakimiCtrl.dispose();
    _bTakimiCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F8),
      bottomNavigationBar: _asama == _OyunAsamasi.kurulum ||
              _asama == _OyunAsamasi.oyunBitti
          ? const SafeArea(top: false, child: BottomBannerAdWidget())
          : null,
      appBar: AppBar(
        title: Text(_t('TABU', 'TABOO', 'TABU', 'TABÚ'), style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2)),
        centerTitle: true,
        backgroundColor: const Color(0xFF5B21B6),
        foregroundColor: Colors.white,
        actions: [
          if (_asama != _OyunAsamasi.kurulum && _asama != _OyunAsamasi.yukleniyor)
            IconButton(
              icon: const Icon(Icons.settings_backup_restore),
              tooltip: _t('Kuruluma Dön', 'Back to setup', 'Zur Einrichtung', 'Volver a la configuración'),
              onPressed: () {
                _sayac?.cancel();
                setState(() => _asama = _OyunAsamasi.kurulum);
              },
            ),
        ],
      ),
      body: SafeArea(
        child: switch (_asama) {
          _OyunAsamasi.yukleniyor => const Center(child: CircularProgressIndicator()),
          _OyunAsamasi.kurulum => _kurulumEkrani(),
          _OyunAsamasi.oynaniyor => _oyunEkrani(),
          _OyunAsamasi.turOzeti => _turOzetiEkrani(),
          _OyunAsamasi.oyunBitti => _oyunBittiEkrani(),
        },
      ),
    );
  }

  Widget _kurulumEkrani() {
    final seciliKartToplami = _tumKategoriler
        .where((k) => _seciliKategoriIdleri.contains(k.id))
        .fold(0, (toplam, k) => toplam + k.kartlar.length);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_t('Takım İsimleri', 'Team names', 'Teamnamen', 'Nombres de los equipos'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _aTakimiCtrl,
                    decoration: InputDecoration(
                      labelText: _t('1. Takım', 'Team 1', 'Team 1', 'Equipo 1'),
                      prefixIcon: const Icon(Icons.group, color: Colors.deepPurple),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _bTakimiCtrl,
                    decoration: InputDecoration(
                      labelText: _t('2. Takım', 'Team 2', 'Team 2', 'Equipo 2'),
                      prefixIcon: const Icon(Icons.group, color: Colors.teal),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(_t('Kategoriler ($seciliKartToplami Kart)', 'Categories ($seciliKartToplami cards)', 'Kategorien ($seciliKartToplami Karten)', 'Categorías ($seciliKartToplami cartas)'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            if (_seciliKategoriIdleri.length == _tumKategoriler.length) {
                              _seciliKategoriIdleri.clear();
                            } else {
                              _seciliKategoriIdleri = _tumKategoriler.map((e) => e.id).toSet();
                            }
                          });
                        },
                        child: Text(_seciliKategoriIdleri.length == _tumKategoriler.length
                            ? _t('Tümünü Kaldır', 'Deselect all', 'Alle abwählen', 'Quitar selección')
                            : _t('Tümünü Seç', 'Select all', 'Alle auswählen', 'Seleccionar todo')),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: _tumKategoriler.map((kat) {
                      final secili = _seciliKategoriIdleri.contains(kat.id);
                      return FilterChip(
                        label: Text('${kat.ad} (${kat.kartlar.length})'),
                        selected: secili,
                        onSelected: (val) {
                          setState(() {
                            if (val) {
                              _seciliKategoriIdleri.add(kat.id);
                            } else {
                              _seciliKategoriIdleri.remove(kat.id);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_t('Tur Süresi', 'Round duration', 'Rundendauer', 'Duración de la ronda'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  SegmentedButton<int>(
                    segments: [
                      for (final seconds in const [60, 90, 120])
                        ButtonSegment(value: seconds, label: Text('$seconds ${_t('sn', 's', 's', 's')}')),
                    ],
                    selected: {_secilenSure},
                    onSelectionChanged: (v) => setState(() => _secilenSure = v.first),
                  ),
                  const SizedBox(height: 14),
                  Text(_t('Hedef Puan', 'Target score', 'Zielpunktzahl', 'Puntuación objetivo'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  SegmentedButton<int>(
                    segments: [
                      for (final points in const [15, 25, 40])
                        ButtonSegment(value: points, label: Text('$points ${_t('Puan', 'pts', 'Pkt.', 'pts.')}')),
                    ],
                    selected: {_hedefPuan},
                    onSelectionChanged: (v) => setState(() => _hedefPuan = v.first),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF5B21B6),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: _seciliKategoriIdleri.isEmpty ? null : _yeniOyunuBaslat,
            icon: const Icon(Icons.play_arrow_rounded, size: 28),
            label: Text(_t('OYUNU BAŞLAT', 'START GAME', 'SPIEL STARTEN', 'INICIAR PARTIDA'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _oyunEkrani() {
    final aktifTakimAdi = _siraATakiminda ? _aTakimiCtrl.text : _bTakimiCtrl.text;
    final kart = _aktifKart;
    final sureKritik = _kalanSure <= 10;
    final kazanilanPuan = kart.puanDegeri;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _skorKutusu(_aTakimiCtrl.text, _aSkor, _siraATakiminda)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: CircleAvatar(
                  radius: 28,
                  backgroundColor: sureKritik ? Colors.red : const Color(0xFF5B21B6),
                  child: Text(
                    '$_kalanSure',
                    style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
                  ),
                ),
              ),
              Expanded(child: _skorKutusu(_bTakimiCtrl.text, _bSkor, !_siraATakiminda)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _t('Sıra: $aktifTakimAdi', 'Turn: $aktifTakimAdi', 'Am Zug: $aktifTakimAdi', 'Turno: $aktifTakimAdi'),
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.black87),
              ),
              if (_eskiKelimeModundaMi) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade100,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.amber.shade700),
                  ),
                  child: Text(
                    '${_t('Eski Kelimeler', 'Skipped cards', 'Übersprungene Karten', 'Cartas pasadas')} (${_eskiKartIndeksi + 1}/${_pasKartlari.length})',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Colors.amber.shade900),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
                    decoration: BoxDecoration(
                      color: _eskiKelimeModundaMi ? Colors.amber.shade800 : const Color(0xFF6D28D9),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                          margin: const EdgeInsets.only(bottom: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '+$kazanilanPuan ${_t('Puan', 'pts', 'Pkt.', 'pts.')}',
                            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ),
                        Text(
                          kart.anaKelime,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 23,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: kart.yasakliKelimeler
                            .map(
                              (kelime) => Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              kelime,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                color: Colors.red.shade800,
                              ),
                            ),
                          ),
                        )
                            .toList(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _aksiyonButonu(
                  etiket: '${_t('TABU', 'TABOO', 'TABU', 'TABÚ')}\n(-2)',
                  renk: Colors.red.shade600,
                  ikon: Icons.cancel_outlined,
                  onTap: _tabuBasildi,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _aksiyonButonu(
                  etiket: _eskiKelimeModundaMi
                      ? (_pasKartlari.length > 1
                          ? _t('SONRAKİ\nESKİ (0)', 'NEXT SKIPPED\n(0)', 'NÄCHSTE KARTE\n(0)', 'SIGUIENTE\n(0)')
                          : _t('PAS BİTTİ\n(0)', 'NO SKIPS LEFT\n(0)', 'KEIN PASS MEHR\n(0)', 'SIN PASES\n(0)'))
                      : _t('PAS (-1)\n(Hak: $_kalanPas)', 'SKIP (-1)\n($_kalanPas left)', 'PASSEN (-1)\n($_kalanPas übrig)', 'PASAR (-1)\n(Quedan $_kalanPas)'),
                  renk: _eskiKelimeModundaMi
                      ? (_pasKartlari.length > 1 ? Colors.blueGrey.shade600 : Colors.grey)
                      : Colors.amber.shade800,
                  ikon: Icons.skip_next_rounded,
                  onTap: (_eskiKelimeModundaMi && _pasKartlari.length <= 1) ? null : _pasBasildi,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _aksiyonButonu(
                  etiket: '${_t('DOĞRU', 'CORRECT', 'RICHTIG', 'ACIERTO')}\n(+$kazanilanPuan)',
                  renk: Colors.green.shade600,
                  ikon: Icons.check_circle_outline,
                  onTap: _dogruBasildi,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _skorKutusu(String ad, int skor, bool aktif) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      decoration: BoxDecoration(
        color: aktif ? const Color(0xFFEDE9FE) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: aktif ? const Color(0xFF6D28D9) : Colors.grey.shade300,
          width: aktif ? 2 : 1,
        ),
      ),
      child: Column(
        children: [
          Text(ad, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
          Text('$skor', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }

  Widget _aksiyonButonu({
    required String etiket,
    required Color renk,
    required IconData ikon,
    required VoidCallback? onTap,
  }) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: renk,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: Column(
        children: [
          Icon(ikon, size: 25),
          const SizedBox(height: 4),
          Text(etiket, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
        ],
      ),
    );
  }

  Widget _turOzetiEkrani() {
    final bitenTakim = _siraATakiminda ? _aTakimiCtrl.text : _bTakimiCtrl.text;
    final siradakiTakim = !_siraATakiminda ? _aTakimiCtrl.text : _bTakimiCtrl.text;
    final turNet = _turKazanilanPuan - (_turTabuSayisi * 2) - _turPasSayisi;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                children: [
                  Text(_t('$bitenTakim Turu Bitti!', '$bitenTakim finished its turn!', 'Runde für $bitenTakim beendet!', '¡Terminó el turno de $bitenTakim!'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 14),
                  Text(
                    '${_t('Doğru', 'Correct', 'Richtig', 'Aciertos')}: +$_turKazanilanPuan  •  Tabu: -${_turTabuSayisi * 2}  •  ${_t('Pas', 'Skips', 'Pässe', 'Pases')}: -$_turPasSayisi',
                    style: const TextStyle(fontSize: 15),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${_t('Tur Net Puanı', 'Round score', 'Rundenpunkte', 'Puntos de la ronda')}: ${turNet >= 0 ? '+$turNet' : '$turNet'}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const Divider(height: 28),
                  Text(
                    '${_aTakimiCtrl.text}: $_aSkor   |   ${_bTakimiCtrl.text}: $_bSkor',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF5B21B6)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF5B21B6),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: _sonrakiTakimaGec,
            icon: const Icon(Icons.swap_horiz_rounded),
            label: Text(_t('Sıra: $siradakiTakim (Başlat)', 'Start $siradakiTakim’s turn', 'Runde für $siradakiTakim starten', 'Iniciar el turno de $siradakiTakim'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _oyunBittiEkrani() {
    final kazanan = _aSkor >= _hedefPuan ? _aTakimiCtrl.text : _bTakimiCtrl.text;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                children: [
                  const Icon(Icons.emoji_events_rounded, size: 64, color: Colors.amber),
                  const SizedBox(height: 12),
                  Text(_t('Kazanan: $kazanan!', 'Winner: $kazanan!', '$kazanan gewinnt!', '¡Ha ganado $kazanan!'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 12),
                  Text(
                    '${_aTakimiCtrl.text}: $_aSkor   —   ${_bTakimiCtrl.text}: $_bSkor',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF5B21B6),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: () => setState(() => _asama = _OyunAsamasi.kurulum),
            icon: const Icon(Icons.refresh_rounded),
            label: Text(_t('Yeni Oyun Kur', 'New game', 'Neues Spiel', 'Nueva partida'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
