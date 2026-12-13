// ============================================================================
// BÖLÜM 1: KÜTÜPHANELER VE SINIF TANIMLAMALARI
// ============================================================================
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart'; // kIsWeb komutu için gerekli

import 'ad_service.dart';
import 'services/isim_sehir_match.dart';
import 'services/isim_sehir_words.dart';
import 'services/play_time_ad_gate.dart';
import 'services/room_presence.dart';
import 'database_helper.dart';
import 'result_page.dart';
import 'l10n/app_localizations.dart';

class GamePage extends StatefulWidget {
  final String? isim;
  final String? odaKodu;
  final int toplamTurSayisi;
  final Map<String, dynamic>? misafirMevcutOdaVerisi;

  final int? yuzIndex;
  final int? aksesuarIndex;
  final int? renkIndex;
  final String? oyuncuAdi;
  final String? rakipAdi;
  final int mevcutTur;
  final int oyuncuKumulatifSkor;
  final int rakip1KumulatifSkor;
  final String? secilenHarf;

  const GamePage({
    super.key,
    this.isim,
    this.odaKodu,
    required this.toplamTurSayisi,
    this.misafirMevcutOdaVerisi,
    this.yuzIndex,
    this.aksesuarIndex,
    this.renkIndex,
    this.oyuncuAdi,
    this.rakipAdi,
    this.mevcutTur = 1,
    this.oyuncuKumulatifSkor = 0,
    this.rakip1KumulatifSkor = 0,
    this.secilenHarf,
  });

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> with WidgetsBindingObserver {
  // --- 1.1. Alt Başlık: Değişkenler ve Listeler ---
  late String ben;
  List<String> masadakiHerkes = [];
  Map<String, int> macSkorlari = {};
  Map<String, int> tumTurPuanlari = {};
  Map<int, Map<String, int>> gecmisTurPuanlari = {};
  Map<String, int> genelKumulatifSkorlar = {};
  Map<String, Map<int, String>> tumCevaplar = {};
  Map<String, Map<int, int>> tumKategoriPuanlari = {};

  int _guncelMevcutTur = 1;
  int aktifKategoriIndex = 0;
  bool turBittiMi = false;
  bool benHazirMiyim = false;
  bool rakipBekleniyor = false;
  String secilenHarf = "A";

  final TextEditingController _inputController = TextEditingController();
  final FocusNode _inputFocus = FocusNode();
  IsimSehirMatch? _match;
  RoomPresence? _presence;
  DateTime get _roomNow => _presence?.now ?? DateTime.now();
  DateTime? _roundDeadline;
  DateTime? _submissionTime;
  Map<String, dynamic>? _roomData;
  late final String _localMatchId;
  bool _puanlamaSuruyor = false;
  bool _gonderiliyor = false;
  Timer? _puanlamaTimer;
  Timer? _gonderimTekrari;
  bool _kopyaIcinArkaPlanaGitti = false;
  bool _isTransitioning = false;
  int _kalanGuvenlikSaniyesi = 30;
  List<int> botTurBasariOranlari = [];
  List<String> kullanilanHarfler = [];
  List<String> yasakliKelimeler = [];

  int _kalanSure = 90;
  Timer? _timer;
  Timer? _guvenlikTimer;
  Timer? _kopyaTimer;
  bool isLoading = false;
  int hazirOyuncuSayisi = 0;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _odaSubscription;

  bool erkenBitirmeBonusuKazandiMi = false;
  String odadakiErkenBitirenKisi = "";
  int _seciliRakipIndex = 1;
  bool _hukmenGalibiyetGosterildi = false;
  bool _elenmeGosterildi = false;

  // --- 1.2. Alt Başlık: Kategori ve Alfabe Tanımlamaları ---
  final List<Map<String, dynamic>> kategoriler = [
    {"id": 1, "isim": "İsim", "renk": Colors.blue, "icon": Icons.person},
    {"id": 2, "isim": "Şehir", "renk": Colors.green, "icon": Icons.location_city},
    {"id": 3, "isim": "Hayvan", "renk": Colors.orange, "icon": Icons.pets},
    {"id": 4, "isim": "Bitki", "renk": Colors.teal, "icon": Icons.local_florist},
    {"id": 5, "isim": "Eşya", "renk": Colors.brown, "icon": Icons.chair},
    {"id": 6, "isim": "Ülke", "renk": Colors.purple, "icon": Icons.public},
  ];

  List<String> _getAlfabe() {
    return ["A", "B", "C", "Ç", "D", "E", "F", "G", "H", "I", "İ", "J", "K", "L", "M", "N", "O", "Ö", "P", "R", "S", "Ş", "T", "U", "Ü", "V", "Y", "Z"];
  }
// ---------------- BÖLÜM 1 SONU ----------------


// ============================================================================
// BÖLÜM 2: METİN İŞLEME VE DİL YARDIMCILARI
// ============================================================================
  String trToLowerCase(String text) {
    return text
        .replaceAll('İ', 'i')
        .replaceAll('I', 'ı')
        .replaceAll('Ğ', 'ğ')
        .replaceAll('Ü', 'ü')
        .replaceAll('Ş', 'ş')
        .replaceAll('Ö', 'ö')
        .replaceAll('Ç', 'ç')
        .toLowerCase();
  }

  String trToUpperCase(String text) {
    return text
        .replaceAll('i', 'İ')
        .replaceAll('ı', 'I')
        .replaceAll('ğ', 'Ğ')
        .replaceAll('ü', 'Ü')
        .replaceAll('ş', 'Ş')
        .replaceAll('ö', 'Ö')
        .replaceAll('ç', 'Ç')
        .toUpperCase();
  }

  String _kategoriIsmi(int id, AppLocalizations l10n) => switch (id) {
        1 => l10n.catName,
        2 => l10n.catCity,
        3 => l10n.catAnimal,
        4 => l10n.catPlant,
        5 => l10n.catObject,
        6 => l10n.catCountry,
        _ => '',
      };
// ---------------- BÖLÜM 2 SONU ----------------


// ============================================================================
// BÖLÜM 3: YAŞAM DÖNGÜSÜ (LIFECYCLE) METOTLARI
// ============================================================================
  // --- 3.1. Alt Başlık: Başlangıç (InitState) İşlemleri ---
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _guncelMevcutTur = widget.mevcutTur;

    String geciciBen = (widget.oyuncuAdi != null && widget.oyuncuAdi!.trim().isNotEmpty)
        ? widget.oyuncuAdi!
        : (widget.isim != null && widget.isim!.trim().isNotEmpty ? widget.isim! : "Oyuncu");
    ben = geciciBen.trim();

    List<String> rakipler = [];
    if (widget.rakipAdi != null && widget.rakipAdi!.trim().isNotEmpty) {
      rakipler = widget.rakipAdi!.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    }
    if (rakipler.isEmpty) rakipler = ["Rakip"];

    masadakiHerkes = [ben, ...rakipler];
    final stilRng = Random();

    for (var p in masadakiHerkes) {
      tumCevaplar[p] = {};
      tumKategoriPuanlari[p] = {};
      tumTurPuanlari[p] = 0;
      macSkorlari[p] = 0;
      genelKumulatifSkorlar[p] = (p == ben) ? widget.oyuncuKumulatifSkor : widget.rakip1KumulatifSkor;
      if (p != ben) {
        _botYazimStilleri[p] = stilRng.nextInt(3);
      }
    }

    _gercekSkorlariYukle();
    final roomCode = widget.odaKodu;
    if (roomCode != null && roomCode.isNotEmpty) {
      final match = IsimSehirMatch(roomCode);
      _match = match;
      _presence = RoomPresence(match.room, ben);
      _canliOdaDinle();
    } else {
      _localMatchId = FirebaseFirestore.instance.collection('odalar').doc().id;
    }
    _yeniTurBaslat(ilkBaslangic: true);
  }

  // --- 3.2. Alt Başlık: Uygulama Arka Plana Geçiş (Kopya Kontrolü) ---
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    if (kIsWeb) return;

    if (state == AppLifecycleState.paused &&
        _kalanSure > 0 &&
        !turBittiMi &&
        !isLoading &&
        !rakipBekleniyor) {

      _kopyaTimer?.cancel();
      _kopyaTimer = Timer(const Duration(seconds: 5), () {
        if (!mounted) return;

        setState(() {
          _kopyaIcinArkaPlanaGitti = true;
          for (var kat in kategoriler) {
            tumCevaplar.putIfAbsent(ben, () => {})[kat["id"]] = "-";
          }
          _inputController.clear();
          _timer?.cancel();
        });

        _cevaplariFirebaseeGonderAndDegerlendir();
      });
    }
    else if (state == AppLifecycleState.resumed) {
      if (_kopyaTimer != null && _kopyaTimer!.isActive) {
        _kopyaTimer!.cancel();
      }
      else if (_kopyaIcinArkaPlanaGitti) {
        _kopyaIcinArkaPlanaGitti = false;

        final l10n = AppLocalizations.of(context);
        if (l10n != null && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(l10n.cheatingWarning),
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 4),
          ));
        }
      }
    }
  }

  // --- 3.3. Alt Başlık: Bellek Temizliği (Dispose) ---
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _guvenlikTimer?.cancel();
    _odaSubscription?.cancel();
    _kopyaTimer?.cancel();
    _puanlamaTimer?.cancel();
    _gonderimTekrari?.cancel();
    _presence?.dispose();
    _inputFocus.dispose();
    _inputController.dispose();
    super.dispose();
  }
// ---------------- BÖLÜM 3 SONU ----------------


// ============================================================================
// BÖLÜM 4: DİYALOGLAR VE BİLGİLENDİRMELER
// ============================================================================
  // --- 4.1. Alt Başlık: Hükmen Galibiyet Bilgilendirmesi ---
  Future<void> _hukmenGalibiyetIsleminiBaslat() async {
    if (!mounted || _hukmenGalibiyetGosterildi) return;
    _hukmenGalibiyetGosterildi = true;
    _isTransitioning = true;

    _timer?.cancel();
    _guvenlikTimer?.cancel();
    _kopyaTimer?.cancel();

    setState(() {
      isLoading = false;
      rakipBekleniyor = false;
    });

    final l10n = AppLocalizations.of(context)!;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.purple.shade900,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Column(
          children: [
            const Icon(Icons.emoji_events, color: Colors.amber, size: 50),
            const SizedBox(height: 10),
            Text(l10n.winByForfeitTitle, style: const TextStyle(color: Colors.amber)),
          ],
        ),
        content: Text(l10n.winByForfeitDesc, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 16)),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.greenAccent.shade700,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              Navigator.pop(context);
              _isTransitioning = false;
              _sonrakiTuraGec(forfeit: true);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Text(l10n.goToResultsButton, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          )
        ],
      ),
    );
  }

  // --- 4.3. Alt Başlık: Oyundan Elenme Uyarısı ---
  Future<void> _oyundanElendimIsleminiBaslat() async {
    if (!mounted || _elenmeGosterildi) return;
    _elenmeGosterildi = true;
    _isTransitioning = true;

    _timer?.cancel();
    _guvenlikTimer?.cancel();
    _kopyaTimer?.cancel();

    final l10n = AppLocalizations.of(context)!;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.red.shade900,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Column(
          children: [
            const Icon(Icons.sentiment_very_dissatisfied, color: Colors.white, size: 50),
            const SizedBox(height: 10),
            Text(l10n.eliminatedTitle, style: const TextStyle(color: Colors.white)),
          ],
        ),
        content: Text(l10n.eliminatedDesc, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 16)),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.red.shade900,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Text(l10n.returnToMainMenuButton, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          )
        ],
      ),
    );
  }
// ---------------- BÖLÜM 4 SONU ----------------


// ============================================================================
// BÖLÜM 5: FİREBASE VERİ ÇEKME VE DİNLEME
// ============================================================================
  // --- 5.1. Alt Başlık: Skoru Yükleme ---
  Future<void> _gercekSkorlariYukle() async {
    int benimGuncelSkorum = await DatabaseHelper.instance.getOyuncuSkor(oyuncuAdi: ben);
    if (mounted) {
      setState(() { genelKumulatifSkorlar[ben] = benimGuncelSkorum; });
    }

    final db = await DatabaseHelper.instance.database;

    for (var p in List.of(masadakiHerkes)) {
      if (p != ben) {
        int rakipSkor = widget.rakip1KumulatifSkor;

        if (widget.odaKodu != null && widget.odaKodu!.isNotEmpty) {
          try {
            var doc = await FirebaseFirestore.instance.collection('liderlik_tablosu').doc(p).get();
            if (doc.exists) rakipSkor = doc.data()?['skor'] ?? 0;
          } catch (e) {
            print("Rakip skoru çekilemedi: $e");
          }
        } else {
          var res = await db.query('botlar', where: 'bot_adi = ?', whereArgs: [p]);
          if (res.isNotEmpty) rakipSkor = res.first['skor'] as int;
        }

        if (mounted) {
          setState(() { genelKumulatifSkorlar[p] = rakipSkor; });
        }
      }
    }
  }

  // --- 5.2. Alt Başlık: Canlı Oda Akışını Dinleme ---
  void _canliOdaDinle() {
    final match = _match;
    if (match == null) return;
    _odaSubscription = match.room.snapshots(includeMetadataChanges: true).listen((snapshot) {
      final data = snapshot.data();
      if (!mounted || data == null || snapshot.metadata.hasPendingWrites) return;
      final active = IsimSehirMatch.activePlayers(data);
      _presence?.updateParticipants(active);
      final round = IsimSehirMatch.roundNumber(data);
      if (round < _guncelMevcutTur) return;
      final initial = _roomData == null;
      _roomData = data;

      if (!active.contains(ben)) {
        if (data['durum'] == 'BASLADI') _oyundanElendimIsleminiBaslat();
        return;
      }
      if (active.length == 1 && data['durum'] == 'BASLADI') {
        _hukmenGalibiyetIsleminiBaslat();
        return;
      }
      if (_hukmenGalibiyetGosterildi || _elenmeGosterildi) return;

      final answers = IsimSehirMatch.field(data, 'cevaplar');
      final categoryPoints = IsimSehirMatch.field(data, 'puanlar');
      final ready = List<String>.from(data['hazirOyuncular'] ?? []);
      final nextRound = round > _guncelMevcutTur;
      final newResult = categoryPoints.isNotEmpty && (nextRound || !turBittiMi);

      setState(() {
        masadakiHerkes = [ben, ...active.where((player) => player != ben)];
        final matchTotals = IsimSehirMatch.field(data, 'macSkorlari');
        if (matchTotals.isNotEmpty) {
          macSkorlari = Map<String, int>.from(matchTotals);
        } else if (nextRound) {
          for (final player in masadakiHerkes) {
            macSkorlari[player] = (macSkorlari[player] ?? 0) + (tumTurPuanlari[player] ?? 0);
          }
        }
        IsimSehirMatch.field(data, 'gecmisTurPuanlari').forEach((key, value) {
          final turn = int.tryParse(key);
          if (turn != null) gecmisTurPuanlari[turn] = Map<String, int>.from(value as Map);
        });
        if (nextRound) {
          _guncelMevcutTur = round;
          aktifKategoriIndex = 0;
          _seciliRakipIndex = 1;
          _yeniTurBaslat(firebaseHarfi: (data['secilenHarf'] ?? secilenHarf).toString());
        }
        odadakiErkenBitirenKisi = (data['erkenBitiren'] ?? '').toString();
        erkenBitirmeBonusuKazandiMi = odadakiErkenBitirenKisi.isNotEmpty;
        _roundDeadline = isimSehirDeadline(data) ?? _roundDeadline;
        hazirOyuncuSayisi = ready.where(active.contains).length;
        if (hazirOyuncuSayisi > 0 && ready.contains(ben)) benHazirMiyim = true;
        if (newResult) {
          answers.forEach((player, values) {
            if (values is Map) {
              tumCevaplar[player] = values.map((key, value) =>
                  MapEntry(int.parse(key.toString()), value.toString()));
            }
          });
          categoryPoints.forEach((player, values) {
            if (values is Map) {
              tumKategoriPuanlari[player] = values.map((key, value) =>
                  MapEntry(int.parse(key.toString()), (value as num).toInt()));
            }
          });
          final totals = IsimSehirMatch.field(data, 'turPuanToplamlari');
          tumTurPuanlari = totals.isEmpty
              ? isimSehirTotals(categoryPoints, odadakiErkenBitirenKisi)
              : Map<String, int>.from(totals);
          gecmisTurPuanlari[round] = Map.of(tumTurPuanlari);
          turBittiMi = true;
          rakipBekleniyor = false;
        } else if (answers.containsKey(ben) && !turBittiMi) {
          rakipBekleniyor = true;
        }
      });
      if (newResult) {
        _timer?.cancel();
        _guvenlikSayaciniBaslat();
      } else if (!turBittiMi && !rakipBekleniyor && (initial || nextRound || _timer == null)) {
        _zamanlayiciyiBaslat();
      }

      if (rakipBekleniyor && !turBittiMi) {
        _baslatPuanlamaKontrolu();
      }
      if (turBittiMi && hazirOyuncuSayisi >= active.length &&
          round < widget.toplamTurSayisi && data['kurucu'] == ben) {
        _sonrakiTuraGec();
      }
    }, onError: (Object error) => debugPrint('Oyun odası dinlenemedi: $error'));
  }
// ---------------- BÖLÜM 5 SONU ----------------


// ============================================================================
// BÖLÜM 6: ZAMANLAYICILAR VE GÜVENLİK
// ============================================================================
  // --- 6.1. Alt Başlık: Ana Oyun Geri Sayımı ---
  void _zamanlayiciyiBaslat() {
    _timer?.cancel();
    void updateTimer() {
      if (!mounted || turBittiMi) {
        _timer?.cancel();
        return;
      }
      final deadline = _roundDeadline;
      if (_match != null && deadline == null && _roomData?.containsKey('turBaslangici') == true) {
        return;
      }
      final remaining = deadline == null
          ? _kalanSure - 1
          : (deadline.difference(_roomNow).inMilliseconds / 1000).ceil();
      setState(() => _kalanSure = remaining.clamp(0, 90));
      if (_kalanSure == 0) {
        _timer?.cancel();
        _cevaplariFirebaseeGonderAndDegerlendir();
      }
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => updateTimer());
    if (_roundDeadline != null) updateTimer();
  }

  // --- 6.2. Alt Başlık: Zombi Koruması (Zaman Aşımı) ---
  void _guvenlikSayaciniBaslat() {
    _guvenlikTimer?.cancel();
    _kalanGuvenlikSaniyesi = 30;
    _guvenlikTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) { timer.cancel(); return; }
      setState(() {
        if (_kalanGuvenlikSaniyesi > 1) {
          _kalanGuvenlikSaniyesi--;
        } else {
          timer.cancel();
          _zamanAsimiKurtarmaOperasyonu();
        }
      });
    });
  }

  Future<void> _zamanAsimiKurtarmaOperasyonu() async {
    await _zorlaTuruAtlatKontrolu();
  }

  Future<void> _zorlaTuruAtlatKontrolu() async {
    if (_match == null || _guncelMevcutTur >= widget.toplamTurSayisi ||
        _roomData?['kurucu'] == ben) {
      await _sonrakiTuraGec();
    } else if (mounted && !benHazirMiyim) {
      await _hazirButonunaBasildi();
    }
  }
// ---------------- BÖLÜM 6 SONU ----------------


// ============================================================================
// BÖLÜM 7: OYUN AKIŞI VE BOT İŞLEMLERİ
// ============================================================================
  // --- 7.1. Alt Başlık: Yeni Tur Başlatma Algoritması ---
  void _yeniTurBaslat({bool ilkBaslangic = false, String? firebaseHarfi}) {
    _isTransitioning = false;
    _timer?.cancel();
    _guvenlikTimer?.cancel();
    _kopyaTimer?.cancel();
    _inputController.clear();
    _puanlamaTimer?.cancel();
    _puanlamaTimer = null;
    _gonderimTekrari?.cancel();
    _roundDeadline = null;
    _submissionTime = null;

    if (ilkBaslangic) kullanilanHarfler.clear();

    if (firebaseHarfi != null && firebaseHarfi.isNotEmpty) {
      secilenHarf = firebaseHarfi;
      if (!kullanilanHarfler.contains(secilenHarf)) kullanilanHarfler.add(secilenHarf);
    } else if (widget.secilenHarf != null && widget.secilenHarf!.isNotEmpty && ilkBaslangic) {
      secilenHarf = widget.secilenHarf!;
      if (!kullanilanHarfler.contains(secilenHarf)) kullanilanHarfler.add(secilenHarf);
    } else {
      final tumHarfler = _getAlfabe();
      List<String> kullanilabilirHarfler = tumHarfler.where((h) => !kullanilanHarfler.contains(h)).toList();
      if (kullanilabilirHarfler.isEmpty) {
        kullanilabilirHarfler = List.from(tumHarfler);
        kullanilanHarfler.clear();
      }
      kullanilabilirHarfler.shuffle();
      secilenHarf = kullanilabilirHarfler.first;
      kullanilanHarfler.add(secilenHarf);
    }

    if (ilkBaslangic || botTurBasariOranlari.isEmpty) {
      botTurBasariOranlari = List<int>.filled(widget.toplamTurSayisi, 90, growable: true);
    }

    for (var p in masadakiHerkes) {
      tumCevaplar[p] = {};
      tumKategoriPuanlari[p] = {};
      tumTurPuanlari[p] = 0;
    }

    turBittiMi = false;
    erkenBitirmeBonusuKazandiMi = false;
    rakipBekleniyor = false;
    benHazirMiyim = false;
    hazirOyuncuSayisi = 0;
    _kalanSure = 90;
    odadakiErkenBitirenKisi = "";

    if (_match == null) {
      _zamanlayiciyiBaslat();
      _botCevaplariniHazirla();
    }
  }

  // --- 7.2. Alt Başlık: Hazır Butonu ---
  Future<void> _hazirButonunaBasildi() async {
    if (benHazirMiyim) return;
    setState(() => benHazirMiyim = true);
    final match = _match;
    if (_guncelMevcutTur >= widget.toplamTurSayisi || match == null) {
      await _sonrakiTuraGec();
      return;
    }
    try {
      await match.ready(_guncelMevcutTur, ben);
    } catch (e) {
      if (mounted) setState(() => benHazirMiyim = false);
    }
  }

  // --- 7.3. Alt Başlık: Sonraki Tura / Sonuca Geçiş ---
  Future<void> _sonrakiTuraGec({bool forfeit = false}) async {
    if (_isTransitioning || !mounted) return;
    _isTransitioning = true;
    final round = _guncelMevcutTur;
    _guvenlikTimer?.cancel();
    final match = _match;
    try {
      if (match != null) {
        if (!forfeit && round < widget.toplamTurSayisi) {
          final alphabet = _getAlfabe();
          final unused = alphabet.where((letter) => !kullanilanHarfler.contains(letter)).toList();
          final pool = unused.isEmpty ? alphabet : unused;
          pool.shuffle();
          await match.advance(round, ben, pool.first);
          return;
        }
        final result = await match.finish(
          round: round, player: ben, totalRounds: widget.toplamTurSayisi, forfeit: forfeit,
        );
        if (result == null) {
          if (forfeit && mounted) _hukmenGalibiyetGosterildi = false;
          return;
        }
        await _sonucuGoster(result.scores, result.bonus, result.id);
        return;
      }

      if (round < widget.toplamTurSayisi && ModalRoute.of(context)?.isCurrent == true) {
        await PlayTimeAdGate.instance.beforeContinue();
        if (!mounted) return;
      }
      final totals = Map<String, int>.of(macSkorlari);
      for (final name in masadakiHerkes) {
        totals[name] = (totals[name] ?? 0) + (tumTurPuanlari[name] ?? 0);
      }
      if (round < widget.toplamTurSayisi) {
        setState(() {
          macSkorlari = totals;
          _guncelMevcutTur++;
          aktifKategoriIndex = 0;
          _seciliRakipIndex = 1;
          _yeniTurBaslat();
        });
      } else {
        final bonus = isimSehirWinBonus(
          totals[ben] ?? 0,
          totals.entries.where((item) => item.key != ben).map((item) => item.value),
        );
        await _sonucuGoster(totals, bonus, _localMatchId);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => benHazirMiyim = false);
      if (forfeit) _hukmenGalibiyetGosterildi = false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.connectionError)),
      );
      if (turBittiMi) _guvenlikSayaciniBaslat();
      if (forfeit) _hukmenGalibiyetIsleminiBaslat();
    } finally {
      _isTransitioning = false;
    }
  }

  Future<void> _sonucuGoster(Map<String, int> totals, int bonus, String id) async {
    final database = DatabaseHelper.instance;
    final previous = await database.getOyuncuSkor(oyuncuAdi: ben);
    final oldRank = await database.getHizliSiralamaVeToplamOyuncu(previous);
    final updated = await database.saveOyuncuSkor(
      ben, (totals[ben] ?? 0) + bonus, macId: id, onlineMatch: _match != null,
    );
    final newRank = await database.getHizliSiralamaVeToplamOyuncu(updated);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => ResultPage(
        oyuncuAdi: ben,
        tumMacSkorlari: totals,
        eskiGenelPuan: previous,
        yeniGenelPuan: updated,
        eskiSiralama: oldRank['sira'] ?? 1000,
        yeniSiralama: newRank['sira'] ?? 1000,
      )),
    );
  }

  // --- 7.4. Alt Başlık: Bot Yapay Zeka Cevapları ---
  final Map<String, int> _botYazimStilleri = {};

  String _botBasHarfBuyuk(String kelime) {
    final trimmed = kelime.trim();
    if (trimmed.isEmpty) return trimmed;
    final lower = trToLowerCase(trimmed);
    final ilk = lower[0];
    final buyukIlk = switch (ilk) {
      'i' => 'İ',
      'ı' => 'I',
      'ğ' => 'Ğ',
      'ü' => 'Ü',
      'ş' => 'Ş',
      'ö' => 'Ö',
      'ç' => 'Ç',
      _ => ilk.toUpperCase(),
    };
    return '$buyukIlk${lower.substring(1)}';
  }

  String _botStiliUygula(String kelime, int stil) {
    if (kelime == '-' || kelime.trim().isEmpty) return kelime;
    return switch (stil) {
      0 => trToLowerCase(kelime), // hepsi küçük harf yazan oyuncu
      1 => _botBasHarfBuyuk(kelime), // baş harfi büyük yazan oyuncu
      _ => kelime, // doğal liste biçimi
    };
  }

  Future<void> _botCevaplariniHazirla() async {
    final random = Random();
    int basariYuzdesi = 90;

    for (var botName in masadakiHerkes) {
      if (botName == ben) continue;
      final stil = _botYazimStilleri[botName] ?? 2;
      Map<int, String> geciciCevaplar = {};

      for (var kat in kategoriler) {
        int catId = kat["id"];
        if (random.nextInt(100) < basariYuzdesi) {
          String? botKelime = await DatabaseHelper.instance.getBotKelime(catId, secilenHarf);
          geciciCevaplar[catId] = botKelime == null ? "-" : _botStiliUygula(botKelime, stil);
        } else {
          geciciCevaplar[catId] = "-";
        }
      }
      if (mounted) setState(() { tumCevaplar[botName] = geciciCevaplar; });
    }
  }
// ---------------- BÖLÜM 7 SONU ----------------


// ============================================================================
// BÖLÜM 8: GİRDİ DOĞRULAMA VE CEVAP İŞLEMLERİ
// ============================================================================
  // --- 8.1. Alt Başlık: Kural ve Kelime Kontrolü ---
  bool _harfDogruMu(String kelime) {
    if (kelime.isEmpty || kelime == "-") return true;
    return trToLowerCase(kelime[0]) == trToLowerCase(secilenHarf);
  }

  void _harfUyarisiGoster(AppLocalizations l10n) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(l10n.wrongLetterWarning(secilenHarf)),
      backgroundColor: Colors.orange.shade800,
      duration: const Duration(seconds: 2),
    ));
  }

  bool _girdiGecerliMi() {
    final l10n = AppLocalizations.of(context)!;
    String metin = trToLowerCase(_inputController.text.trim());
    int currentCatId = kategoriler[aktifKategoriIndex]["id"];

    if (metin.isEmpty) return true;

    List<String> istisnalar = ["sikke", "siklamen"];
    if (!istisnalar.contains(metin)) {
      String noktalamaBozuk = metin.replaceAll(RegExp(r'[.,!?*/\-_]'), '');
      List<String> girilenKelimeler = noktalamaBozuk.split(' ');

      for (var yasakli in yasakliKelimeler) {
        String kucukYasakli = trToLowerCase(yasakli);
        for (var kelime in girilenKelimeler) {
          if (kelime == kucukYasakli || kelime.startsWith(kucukYasakli)) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(l10n.inappropriateWordWarning),
                backgroundColor: Colors.red,
                duration: const Duration(seconds: 2)));
            return false;
          }
        }
      }
    }

    if (!_harfDogruMu(metin)) {
      _harfUyarisiGoster(l10n);
      return false;
    }

    if (currentCatId == 1 && metin.contains(" ")) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(l10n.singleNameWarning),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 2)));
      return false;
    }
    return true;
  }

  // --- 8.2. Alt Başlık: Erken Bitirme İstegi ---
  bool turuBitirAktifMi() {
    if (erkenBitirmeBonusuKazandiMi || rakipBekleniyor || _kalanSure < 20) return false;
    String anlikKelime = _inputController.text.trim();
    int mevcutCatId = kategoriler[aktifKategoriIndex]["id"];
    int bosKutuSayisi = 0;

    for (var kat in kategoriler) {
      int id = kat["id"];
      String cevap = (id == mevcutCatId) ? anlikKelime : (tumCevaplar[ben]?[id] ?? "-");
      if (cevap == "-" || cevap.trim().isEmpty || cevap.trim().length < 2) bosKutuSayisi++;
    }
    return bosKutuSayisi <= 1;
  }

  void turuErkenBitirIstegi() async {
    if (erkenBitirmeBonusuKazandiMi) return;
    if (!_girdiGecerliMi()) return;
    _mevcutKelimeyiKaydet();

    final match = _match;
    if (match != null) {
      try {
        if (!await match.endEarly(_guncelMevcutTur, ben) || !mounted) return;
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(AppLocalizations.of(context)!.connectionError)),
          );
        }
        return;
      }
    } else {
      setState(() {
        odadakiErkenBitirenKisi = ben;
        erkenBitirmeBonusuKazandiMi = true;
        if (_kalanSure > 20) _kalanSure = 20;
      });
    }

    _inputFocus.unfocus();
  }

  // --- 8.3. Alt Başlık: Kelime Kaydetme ve Doğrulama ---
  void _arkaplanTdkKontrol(int catId, String kelime) {
    if (kelime.length >= 2 && kelime != "-") {
      DatabaseHelper.instance.checkWordWithToleranceAndTdk(catId, secilenHarf, kelime);
    }
  }

  void _mevcutKelimeyiKaydet() {
    if (!_girdiGecerliMi()) _inputController.clear();

    String girilenKelime = _inputController.text.trim();
    int currentCatId = kategoriler[aktifKategoriIndex]["id"];

    if (girilenKelime.isEmpty || girilenKelime.length < 2) {
      tumCevaplar.putIfAbsent(ben, () => {})[currentCatId] = "-";
    } else {
      tumCevaplar.putIfAbsent(ben, () => {})[currentCatId] = girilenKelime;
      _arkaplanTdkKontrol(currentCatId, girilenKelime);
    }
  }

  // --- 8.4. Alt Başlık: Kategori Geçişleri ---
  void kategoriDegistir(int yeniIndex) {
    if (_kalanSure <= 0) return;
    _inputFocus.requestFocus();
    if (yeniIndex == aktifKategoriIndex || !_girdiGecerliMi()) return;
    _mevcutKelimeyiKaydet();
    setState(() {
      aktifKategoriIndex = yeniIndex;
      final yeniCatId = kategoriler[yeniIndex]["id"] as int;
      final eskiCevap = tumCevaplar[ben]?[yeniCatId] ?? '';
      final cevap = eskiCevap == '-' ? '' : eskiCevap;
      _inputController.value = TextEditingValue(
        text: cevap,
        selection: TextSelection.collapsed(offset: cevap.length),
      );
    });
  }

  void _cevapAlaniniIlerle() {
    if (aktifKategoriIndex < kategoriler.length - 1) {
      kategoriDegistir(aktifKategoriIndex + 1);
    } else if (_girdiGecerliMi()) {
      _mevcutKelimeyiKaydet();
      setState(() {});
    }
  }

  Widget _buildFinishTurnButton(AppLocalizations l10n, bool enabled) {
    final viewport = MediaQuery.of(context);
    final availableHeight = viewport.size.height - viewport.viewInsets.bottom;
    final height = (availableHeight * 0.20).clamp(44.0, 150.0);
    final label = _kalanSure < 20
        ? l10n.last20SecondsNoBonus
        : (enabled ? l10n.finishTurnWithBonus : l10n.finishTurnMinWords);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: enabled ? turuErkenBitirIstegi : null,
          icon: const Icon(Icons.flag_rounded),
          label: Text(label, textAlign: TextAlign.center),
          style: ElevatedButton.styleFrom(
            minimumSize: Size(0, height),
            backgroundColor: Colors.amber,
            foregroundColor: Colors.black87,
            disabledForegroundColor: Colors.black54,
            disabledBackgroundColor: Colors.grey.shade300,
            textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
      ),
    );
  }
// ---------------- BÖLÜM 8 SONU ----------------


// ============================================================================
// BÖLÜM 9: PUAN HESAPLAMA (DEĞERLENDİRME MOTORU)
// ============================================================================
  // --- 9.1. Alt Başlık: Host'un Puanları Kaydetmesi ---
  void _baslatPuanlamaKontrolu() {
    _puanlamaTimer ??= Timer.periodic(const Duration(seconds: 3), (_) => _odaPuanlamasiniKontrolEt());
    _odaPuanlamasiniKontrolEt();
  }

  Future<void> _odaPuanlamasiniKontrolEt() async {
    final match = _match;
    final data = _roomData;
    if (!mounted || match == null || data == null || !rakipBekleniyor ||
        _puanlamaSuruyor || turBittiMi || _hukmenGalibiyetGosterildi ||
        data['durum'] != 'BASLADI') return;
    final round = _guncelMevcutTur;
    final active = IsimSehirMatch.activePlayers(data);
    final submissions = IsimSehirMatch.field(data, 'cevaplar');
    final allSubmitted = active.every(submissions.containsKey);
    final deadline = _roundDeadline ?? _submissionTime;
    final grace = data['kurucu'] == ben
        ? isimSehirSubmissionGrace
        : isimSehirSubmissionGrace + const Duration(seconds: 6);
    if ((!allSubmitted || data['kurucu'] != ben) &&
        (deadline == null || _roomNow.isBefore(deadline.add(grace)))) return;

    _puanlamaSuruyor = true;
    try {
      final answers = submissions.map((name, raw) => MapEntry(
        name,
        (raw as Map).map((key, value) => MapEntry(int.parse(key.toString()), value.toString())),
      ));
      final letter = (data['secilenHarf'] ?? secilenHarf).toString();
      final scores = await _kategoriPuanlariniHesapla(active, answers, letter);
      final written = scores.map((name, categoryScores) => MapEntry(
        name, categoryScores.map((category, score) => MapEntry('$category', score)),
      ));
      await match.publish(round, ben, data, written);
    } catch (e) {
      debugPrint('Tur puanlama işlemi: $e');
    } finally {
      _puanlamaSuruyor = false;
    }
  }

  // --- 9.2. Alt Başlık: Tur Bitimi Veri Gönderimi ---
  Future<void> _cevaplariFirebaseeGonderAndDegerlendir() async {
    if (!mounted || _gonderiliyor || turBittiMi || _hukmenGalibiyetGosterildi) return;
    _timer?.cancel();
    _mevcutKelimeyiKaydet();
    final match = _match;
    if (match != null) {
      final round = _guncelMevcutTur;
      _gonderiliyor = true;
      _submissionTime ??= _roomNow;
      setState(() => rakipBekleniyor = true);
      try {
        final answers = {
          for (final category in kategoriler)
            category['id'].toString(): tumCevaplar[ben]?[category['id']] ?? '-',
        };
        await match.submit(round, ben, answers);
        if (mounted && round == _guncelMevcutTur) _baslatPuanlamaKontrolu();
      } catch (e) {
        if (mounted && round == _guncelMevcutTur && !turBittiMi) {
          _gonderimTekrari?.cancel();
          _gonderimTekrari = Timer(const Duration(seconds: 2), _cevaplariFirebaseeGonderAndDegerlendir);
        }
      } finally {
        _gonderiliyor = false;
      }
    } else {
      int oyuncuDoluKelime = 0;
      tumCevaplar[ben]?.forEach((key, value) { if (value != "-") oyuncuDoluKelime++; });
      final random = Random();
      int gecenSure = 90 - _kalanSure;

      int zamanaGoreMaxKelime = (gecenSure ~/ 7) + 1;
      int performansaGoreMaxKelime = oyuncuDoluKelime == 0 ? (random.nextInt(3) + 1) : (oyuncuDoluKelime + random.nextInt(2));
      int izinVerilenKelimeSayisi = zamanaGoreMaxKelime < performansaGoreMaxKelime ? zamanaGoreMaxKelime : performansaGoreMaxKelime;

      for (var botName in masadakiHerkes) {
        if (botName != ben) {
          // Her bot için ayrı ±1 insanî hız farkı ve doğal kategori kırpma sırası
          final botFark = random.nextInt(3) - 1; // -1, 0 veya +1
          final botHedef = (izinVerilenKelimeSayisi + botFark)
              .clamp(1, kategoriler.length);
          int botDoluKelime = 0;
          tumCevaplar[botName]?.forEach((key, value) { if (value != "-") botDoluKelime++; });
          if (botDoluKelime > botHedef) {
            int silinmesiGereken = botDoluKelime - botHedef;
            // Zor kategoriler (Bitki, Eşya, Ülke, Hayvan) biraz daha sık,
            // ama her bot farklı kategorileri boş bırakacak şekilde karıştırılır.
            final zorAdaylar = List<Map<String, dynamic>>.from(
              kategoriler.where((k) => k["id"] != 1 && k["id"] != 2),
            )..shuffle(random);
            final kolayAdaylar = List<Map<String, dynamic>>.from(
              kategoriler.where((k) => k["id"] == 1 || k["id"] == 2),
            )..shuffle(random);
            final kirpmaSirasi = [...zorAdaylar, ...kolayAdaylar];
            for (var kat in kirpmaSirasi) {
              if (silinmesiGereken <= 0) break;
              int catId = kat["id"];
              if (tumCevaplar[botName] != null && tumCevaplar[botName]?[catId] != "-") {
                tumCevaplar[botName]![catId] = "-";
                silinmesiGereken--;
              }
            }
          }
        }
      }
      await topluDegerlendir();
    }
  }

  // --- 9.3. Alt Başlık: Sözlükle Toplu Değerlendirme ---
  Future<void> topluDegerlendir() async {
    _timer?.cancel();
    if (!mounted) return;
    setState(() => isLoading = true);
    final answers = tumCevaplar[ben] ?? const <int, String>{};
    if (answers.values.any((word) => word.isNotEmpty && word != '-')) {
      unawaited(IsimSehirWords.recordSolo(
        language: Localizations.localeOf(context).languageCode,
        letter: secilenHarf,
        matchId: _localMatchId,
        round: _guncelMevcutTur,
        answers: answers.map((category, word) => MapEntry('$category', word)),
      ));
    }
    try {
      final points = await _kategoriPuanlariniHesapla(masadakiHerkes, tumCevaplar, secilenHarf);
      if (!mounted) return;
      setState(() {
        tumKategoriPuanlari = points;
        tumTurPuanlari = points.map((name, scores) => MapEntry(
          name,
          scores.values.fold(name == odadakiErkenBitirenKisi ? 10 : 0, (sum, score) => sum + score),
        ));
        turBittiMi = true;
        rakipBekleniyor = false;
        gecmisTurPuanlari[_guncelMevcutTur] = Map.of(tumTurPuanlari);
      });
      _guvenlikSayaciniBaslat();
    } catch (e) {
      debugPrint('Toplu değerlendirme hatası: $e');
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<Map<String, Map<int, int>>> _kategoriPuanlariniHesapla(
    List<String> players, Map<String, Map<int, String>> answers, String letter,
  ) async {
    final ids = kategoriler.map((category) => category['id'] as int).toList();
    final queries = [
      for (final id in ids)
        for (final player in players) {'id': id, 'cvp': answers[player]?[id] ?? '-'},
    ];
    final correct = await DatabaseHelper.instance.topluDegerlendirmeMotoru(queries, letter);
    final points = {for (final player in players) player: <int, int>{}};
    for (var i = 0; i < ids.length; i++) {
      final id = ids[i];
      final accepted = <String, String>{};
      for (var j = 0; j < players.length; j++) {
        if (correct[i * players.length + j] > 0) {
          accepted[players[j]] = answers[players[j]]![id]!;
        }
      }
      final longest = accepted.values.fold(0, (length, answer) => max(length, answer.length));
      for (final player in players) {
        final answer = accepted[player];
        if (answer == null) {
          points[player]![id] = 0;
          continue;
        }
        final same = accepted.values.where((word) => trToLowerCase(word) == trToLowerCase(answer)).length;
        final base = accepted.length == 1 ? 20 : (same > 1 ? 5 : 10);
        points[player]![id] = base + (answer.length == longest ? 2 : 0);
      }
    }
    return points;
  }
// ---------------- BÖLÜM 9 SONU ----------------


// ============================================================================
// BÖLÜM 10: GÖRSEL TASARIM VE KULLANICI ARAYÜZÜ (UI)
// ============================================================================
  // --- 10.1. Alt Başlık: Yardımcı Gösterge Hapı Widgeti ---
  Widget _buildPillIndicator(String label, Color bgColor, {bool highlight = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0,2))],
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: TextStyle(color: highlight ? Colors.amber : Colors.white, fontSize: 14, fontWeight: FontWeight.w900),
      ),
    );
  }

  // --- 10.2. Alt Başlık: Ana Build Metodu ve Yükleme Ekranı ---
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final sWidth = MediaQuery.of(context).size.width;

    // 🚀 YENİ: Başlık ve Kategori Dili İçin Kod Tanımlaması
    String dilCode = Localizations.localeOf(context).languageCode;
    String appTitle = l10n.appTitle;
    List<String> titleWords = appTitle.trim().split(' ');
    String topTitle = titleWords.length > 1 ? titleWords.sublist(0, titleWords.length - 1).join(' ') : appTitle;
    String bottomTitle = titleWords.length > 1 ? titleWords.last : "";

    if (isLoading) {
      return Scaffold(
        backgroundColor: Colors.purple.shade900,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(color: Colors.white, strokeWidth: 5),
              const SizedBox(height: 25),
              Text(l10n.checkingWords, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      );
    }

    var mevcutKategori = kategoriler[aktifKategoriIndex];

    // --- 10.3. Alt Başlık: Rakip Bekleme Ekranı ---
    if (rakipBekleniyor) {
      return Scaffold(
        backgroundColor: Colors.purple.shade800,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(color: Colors.white),
              const SizedBox(height: 20),
              Text(l10n.answersSavedWaiting, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
        bottomNavigationBar: const SafeArea(child: BottomBannerAdWidget()),
      );
    }

    // --- 10.4. Alt Başlık: Tur Bitişi Skorbord Ekranı (YENİ MODERN TASARIM) ---
    if (turBittiMi) {
      bool sonTurMu = (_guncelMevcutTur >= widget.toplamTurSayisi);
      List<String> rakipler = masadakiHerkes.where((p) => p != ben).toList();
      String seciliRakip = rakipler.isNotEmpty ? rakipler[(_seciliRakipIndex - 1) % rakipler.length] : l10n.noOpponent;

      int benimSkorum = (macSkorlari[ben] ?? 0) + (tumTurPuanlari[ben] ?? 0);
      int rakipSkorum = (macSkorlari[seciliRakip] ?? 0) + (tumTurPuanlari[seciliRakip] ?? 0);

      return Scaffold(
        backgroundColor: const Color(0xFFFAF9FF), // 🚀 YENİ AÇIK LAVANTA ARKA PLAN
        body: SafeArea(
          child: Column(
            children: [
              // 🚀 1. 3D VS SKOR TABLOSU (Üst Kısım)
              Container(
                margin: const EdgeInsets.only(top: 10, left: 16, right: 16, bottom: 8),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [BoxShadow(color: Colors.purple.shade100, blurRadius: 15, offset: const Offset(0, 5))],
                ),
                child: Row(
                  children: [
                    // Sizin Tarafınız (Gradient Mor-Pembe)
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFF9C27B0), Color(0xFFE040FB)]),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          children: [
                            Text("$benimSkorum", style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
                            Text(trToUpperCase(ben), overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1)),
                          ],
                        ),
                      ),
                    ),

                    // VS İkonu
                    Container(
                      width: 45, height: 45,
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.purple.shade100, width: 2),
                        boxShadow: [BoxShadow(color: Colors.purple.shade100, blurRadius: 8, offset: const Offset(0, 3))],
                      ),
                      alignment: Alignment.center,
                      child: const Text("VS", style: TextStyle(color: Color(0xFF310062), fontWeight: FontWeight.w900, fontSize: 15)),
                    ),

                    // Rakip Tarafı (Gradient Mavi-Turkuaz)
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFF00B0FF), Color(0xFF00E676)]),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Column(
                              children: [
                                Text("$rakipSkorum", style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 20),
                                  child: Text(trToUpperCase(seciliRakip), textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1)),
                                ),
                              ],
                            ),
                            // Çoklu Rakip Okları
                            if (rakipler.length > 1) ...[
                              Positioned(left: 0, child: IconButton(padding: EdgeInsets.zero, constraints: const BoxConstraints(), icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white70, size: 16), onPressed: () { setState(() { _seciliRakipIndex = _seciliRakipIndex - 1 < 1 ? rakipler.length : _seciliRakipIndex - 1; }); })),
                              Positioned(right: 0, child: IconButton(padding: EdgeInsets.zero, constraints: const BoxConstraints(), icon: const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white70, size: 16), onPressed: () { setState(() { _seciliRakipIndex = _seciliRakipIndex + 1 > rakipler.length ? 1 : _seciliRakipIndex + 1; }); })),
                            ]
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // 🚀 2. GEÇMİŞ TURLARIN HAP GÖSTERGELERİ
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: List.generate(_guncelMevcutTur, (index) {
                        int turNo = index + 1;
                        int benimOturkiPuanim = gecmisTurPuanlari[turNo]?[ben] ?? 0;
                        int rakipOturkiPuani = gecmisTurPuanlari[turNo]?[seciliRakip] ?? 0;

                        return Container(
                          margin: const EdgeInsets.only(right: 12),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.purple.shade100, width: 1.5),
                            boxShadow: [BoxShadow(color: Colors.purple.shade50, blurRadius: 4, offset: const Offset(0, 2))],
                          ),
                          child: Column(
                            children: [
                              Text(l10n.roundNumberLabel(turNo), style: const TextStyle(color: Colors.black54, fontSize: 10, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 2),
                              Text("$benimOturkiPuanim - $rakipOturkiPuani", style: const TextStyle(color: Colors.purple, fontSize: 13, fontWeight: FontWeight.w900)),
                            ],
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              ),

              // 🚀 3. KATEGORİ VE KELİME KARTLARI (Liste)
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  physics: const BouncingScrollPhysics(),
                  itemCount: kategoriler.length + 1,
                  itemBuilder: (context, index) {
                    if (index == kategoriler.length) {
                      int benimBonus = (odadakiErkenBitirenKisi == ben) ? 10 : 0;
                      int rakipBonus = (odadakiErkenBitirenKisi == seciliRakip) ? 10 : 0;

                      if (benimBonus == 0 && rakipBonus == 0) return const SizedBox.shrink();

                      return Container(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: Colors.amber.shade50, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.amber.shade200, width: 2)),
                        child: Row(children: [
                          Expanded(child: Column(
                            children: [
                              Text(l10n.timeBonus, style: const TextStyle(color: Colors.black54, fontSize: 10, fontWeight: FontWeight.bold)),
                              Text("+$benimBonus", style: TextStyle(color: benimBonus > 0 ? Colors.green : Colors.grey, fontSize: 16, fontWeight: FontWeight.w900)),
                            ],
                          )),
                          Container(width: 40, height: 40, decoration: const BoxDecoration(color: Colors.amber, shape: BoxShape.circle), child: const Icon(Icons.timer_rounded, color: Colors.white, size: 20)),
                          Expanded(child: Column(
                            children: [
                              Text(l10n.timeBonus, style: const TextStyle(color: Colors.black54, fontSize: 10, fontWeight: FontWeight.bold)),
                              Text("+$rakipBonus", style: TextStyle(color: rakipBonus > 0 ? Colors.green : Colors.grey, fontSize: 16, fontWeight: FontWeight.w900)),
                            ],
                          )),
                        ]),
                      );
                    }

                    int id = kategoriler[index]["id"];
                    String benimKelime = trToUpperCase(tumCevaplar[ben]?[id] ?? "-");
                    int benimPuan = tumKategoriPuanlari[ben]?[id] ?? 0;
                    String rakipKelime = trToUpperCase(tumCevaplar[seciliRakip]?[id] ?? "-");
                    int rakipPuan = tumKategoriPuanlari[seciliRakip]?[id] ?? 0;

                    return Container(
                      margin: const EdgeInsets.symmetric(vertical: 6.0),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.purple.shade50, width: 2),
                        boxShadow: [BoxShadow(color: Colors.purple.shade50, blurRadius: 8, offset: const Offset(0, 3))],
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Benim Cevabım
                          Expanded(
                            child: Column(
                              children: [
                                Text(benimKelime, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black87, fontSize: 14, fontWeight: FontWeight.w900)),
                                const SizedBox(height: 2),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(color: benimPuan > 0 ? Colors.green.shade50 : Colors.red.shade50, borderRadius: BorderRadius.circular(8)),
                                  child: Text("+$benimPuan", style: TextStyle(color: benimPuan > 0 ? Colors.green : Colors.red, fontSize: 13, fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ),
                          ),

                          // Orta İkon ve Kategori Adı
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8.0),
                            child: Column(
                              children: [
                                Container(
                                  width: 42, height: 42,
                                  decoration: BoxDecoration(color: Colors.purple.shade50, shape: BoxShape.circle, border: Border.all(color: Colors.purple.shade200, width: 1.5)),
                                  child: Icon(kategoriler[index]["icon"], color: Colors.purple, size: 20),
                                ),
                                const SizedBox(height: 4),
                                SizedBox(
                                  width: 75,
                                  child: Text(dilCode == 'tr'
                                      ? trToUpperCase(_kategoriIsmi(id, l10n))
                                      : _kategoriIsmi(id, l10n).toUpperCase(),
                                    textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.grey, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
                                ),
                              ],
                            ),
                          ),

                          // Rakip Cevabı
                          Expanded(
                            child: Column(
                              children: [
                                Text(rakipKelime, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black87, fontSize: 14, fontWeight: FontWeight.w900)),
                                const SizedBox(height: 2),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(color: rakipPuan > 0 ? Colors.green.shade50 : Colors.red.shade50, borderRadius: BorderRadius.circular(8)),
                                  child: Text("+$rakipPuan", style: TextStyle(color: rakipPuan > 0 ? Colors.green : Colors.red, fontSize: 13, fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              // 🚀 4. SONRAKİ TURA GEÇİŞ BUTONU (3D Gradient)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
                child: Column(
                  children: [
                    if (widget.odaKodu != null && widget.odaKodu!.isNotEmpty && !sonTurMu)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Text(
                          hazirOyuncuSayisi >= masadakiHerkes.length ? l10n.everyoneReady : l10n.playersReady(hazirOyuncuSayisi, masadakiHerkes.length),
                          style: const TextStyle(color: Colors.purple, fontSize: 12, fontWeight: FontWeight.w900),
                        ),
                      ),
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: benHazirMiyim ? [Colors.green.shade600, Colors.green.shade400] : [const Color(0xFF9C27B0), const Color(0xFFE040FB)]),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [BoxShadow(color: benHazirMiyim ? Colors.green.withOpacity(0.4) : Colors.purple.withOpacity(0.4), blurRadius: 10, offset: const Offset(0, 4))],
                      ),
                      child: ElevatedButton.icon(
                        onPressed: benHazirMiyim ? null : () => _hazirButonunaBasildi(),
                        icon: Icon(benHazirMiyim ? Icons.check_circle_rounded : (sonTurMu ? Icons.emoji_events_rounded : Icons.play_arrow_rounded), color: Colors.white, size: 24),
                        label: Text(
                          benHazirMiyim ? l10n.waitingReady : (sonTurMu ? l10n.seeResultsWithTimer(_kalanGuvenlikSaniyesi) : l10n.readyWithTimer(_kalanGuvenlikSaniyesi)),
                          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 1),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: const SafeArea(child: BottomBannerAdWidget()),
      );
    }

    bool turuBitirBtnAktif = turuBitirAktifMi();

    // --- 10.5. Alt Başlık: Ana Oyun Ekranı (Yeni Açık Lavanta Tasarım) ---
    final answerForm = SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
      child: Column(
        children: [

          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 10, bottom: 20),
                width: sWidth * 0.95,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Image.asset('assets/bos_ust_pano.webp', fit: BoxFit.contain),
                    Positioned(
                      top: sWidth > 400 ? 80 : 80, // 🚀 YAZI HİZASI DÜZELTİLDİ
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Stack(
                            children: [
                              Text(topTitle, style: TextStyle(fontSize: sWidth > 400 ? 22 : 18, fontWeight: FontWeight.w900, letterSpacing: 1.0, foreground: Paint()..style = PaintingStyle.stroke..strokeWidth = 4..color = const Color(0xFF310062))),
                              Text(topTitle, style: TextStyle(fontSize: sWidth > 400 ? 22 : 18, fontWeight: FontWeight.w900, letterSpacing: 1.0, color: Colors.white)),
                            ],
                          ),
                          if (bottomTitle.isNotEmpty)
                            Transform.translate(
                              offset: const Offset(0, -4),
                              child: Stack(
                                children: [
                                  Text(bottomTitle, style: TextStyle(fontSize: sWidth > 400 ? 26 : 22, fontWeight: FontWeight.w900, letterSpacing: 1.5, foreground: Paint()..style = PaintingStyle.stroke..strokeWidth = 5..color = const Color(0xFF990000))),
                                  Text(bottomTitle, style: TextStyle(fontSize: sWidth > 400 ? 26 : 22, fontWeight: FontWeight.w900, letterSpacing: 1.5, color: const Color(0xFFFFD500))),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                top: 10,
                child: InkWell(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                        color: const Color(0xFF310062),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 4)]
                    ),
                    child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 24),
                  ),
                ),
              ),
            ],
          ),

          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildPillIndicator(l10n.tourProgress(_guncelMevcutTur, widget.toplamTurSayisi), const Color(0xFF6A1B9A)),
              _buildPillIndicator('⏱ ${l10n.secondsLeft(_kalanSure)}', _kalanSure <= 20 ? Colors.red.shade700 : const Color(0xFF6A1B9A)),
              _buildPillIndicator(l10n.currentLetterLabel(secilenHarf), const Color(0xFF6A1B9A), highlight: true),
            ],
          ),
          const SizedBox(height: 25),

          Container(
            width: 90, height: 90,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const RadialGradient(colors: [Color(0xFFFFE000), Color(0xFFFF9900)]),
              border: Border.all(color: Colors.white, width: 5),
              boxShadow: const [BoxShadow(color: Colors.orangeAccent, blurRadius: 20)],
            ),
            alignment: Alignment.center,
            child: Text(secilenHarf, style: const TextStyle(fontSize: 50, fontWeight: FontWeight.w900, color: Color(0xFF310062))),
          ),

          const SizedBox(height: 25),

          TextFieldTapRegion(child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.purple.shade100, width: 1.5), boxShadow: [BoxShadow(color: Colors.purple.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 5))]),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(kategoriler.length, (index) {
                String cevap = tumCevaplar[ben]?[kategoriler[index]["id"]] ?? "";
                bool dolumu = (cevap.isNotEmpty && cevap != "-" && cevap.length >= 2);
                return Expanded(child: InkWell(
                  onTap: _kalanSure > 0 ? () => kategoriDegistir(index) : null,
                  borderRadius: BorderRadius.circular(15),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: index == aktifKategoriIndex ? Colors.purple.shade50 : Colors.transparent,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(kategoriler[index]["icon"], size: 30, color: index == aktifKategoriIndex ? Colors.purple : (dolumu ? Colors.blue.shade400 : Colors.grey.shade300)),
                  ),
                ));
              }),
            ),
          )),

          const SizedBox(height: 20),
          // 🚀 YENİ: Kategori İsimleri Otomatik Çevriliyor
          Text(l10n.categoryLabel(_kategoriIsmi(mevcutKategori["id"], l10n)), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.purple)),
          const SizedBox(height: 10),

          TextField(
            controller: _inputController,
            focusNode: _inputFocus,
            autocorrect: false,
            enableSuggestions: false,
            textCapitalization: TextCapitalization.words,
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.next,
            onEditingComplete: _cevapAlaniniIlerle,
            enabled: _kalanSure > 0,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
                labelText: l10n.typeYourWordHint,
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.purple.shade200, width: 1.5)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.purple.shade100, width: 1.5)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.purple, width: 2)),
                prefixIcon: Icon(mevcutKategori["icon"], color: Colors.purple)
            ),
          ),
          const SizedBox(height: 20),

          if (erkenBitirmeBonusuKazandiMi)
            Container(
              width: double.infinity, padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.purple.shade900, borderRadius: BorderRadius.circular(20)),
              child: Column(
                children: [
                  Text(l10n.twentySecondsRule, style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 12),
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(width: 75, height: 75, child: CircularProgressIndicator(value: _kalanSure / 20, strokeWidth: 6, color: Colors.amber, backgroundColor: Colors.purple.shade700)),
                      Text("$_kalanSure", style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          TextFieldTapRegion(child: Row(
            children: [
              Expanded(child: SizedBox(height: 48, child: ElevatedButton(onPressed: (aktifKategoriIndex > 0 && _kalanSure > 0) ? () => kategoriDegistir(aktifKategoriIndex - 1) : null, style: ElevatedButton.styleFrom(backgroundColor: Colors.white, side: BorderSide(color: Colors.purple.shade100, width: 2), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))), child: Text(l10n.previousButton, style: const TextStyle(color: Colors.purple, fontWeight: FontWeight.w900))))),
              const SizedBox(width: 12),
              Expanded(child: SizedBox(height: 48, child: ElevatedButton(onPressed: (aktifKategoriIndex < kategoriler.length - 1 && _kalanSure > 0) ? () => kategoriDegistir(aktifKategoriIndex + 1) : null, style: ElevatedButton.styleFrom(backgroundColor: Colors.purple, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))), child: Text(l10n.nextButton, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900))))),
            ],
          )),
        ],
      ),
    );

    return Scaffold(
      backgroundColor: const Color(0xFFFAF9FF),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: answerForm),
            if (!erkenBitirmeBonusuKazandiMi)
              _buildFinishTurnButton(l10n, turuBitirBtnAktif),
          ],
        ),
      ),
      bottomNavigationBar: erkenBitirmeBonusuKazandiMi
          ? null
          : const SafeArea(child: BottomBannerAdWidget()),
    );
  }
}
