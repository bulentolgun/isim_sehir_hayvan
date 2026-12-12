// ==========================================
// BÖLÜM 1: Kütüphaneler ve Sınıf Tanımlaması (Singleton Yapısı)
// ==========================================
import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart' show rootBundle;
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'database/database_manifest.dart';
import 'main.dart';
import 'services/game_leaderboard.dart';
import 'services/isim_sehir_package_dictionary.dart';
import 'services/isim_sehir_words.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();
// ---------------- BÖLÜM 1 SONU ----------------

// ==========================================
// BÖLÜM 2: Veritabanı Oluşturma ve Bağlantı (WEB DESTEKLİ) 🌐
// ==========================================
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('isim_sehir.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    if (kIsWeb) {
      var factory = databaseFactoryFfiWeb;
      return await factory.openDatabase(
        filePath,
        options: OpenDatabaseOptions(
          version: 35,
          onCreate: _createDB,
          onUpgrade: _onUpgrade,
        ),
      );
    } else {
      final dbPath = await getDatabasesPath();
      final path = join(dbPath, filePath);

      return await openDatabase(
        path,
        version: 35,
        onCreate: _createDB,
        onUpgrade: _onUpgrade,
      );
    }
  }
// ---------------- BÖLÜM 2 SONU ----------------

// ==========================================
// BÖLÜM 3: Tabloların Kurulumu ve Güncellenmesi (Create & Upgrade)
// ==========================================
  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE oyuncu (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        skor INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE botlar (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        bot_adi TEXT NOT NULL UNIQUE,
        skor INTEGER NOT NULL,
        lang TEXT DEFAULT 'tr' 
      )
    ''');

    await db.execute('''
      CREATE TABLE words (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category_id INTEGER NOT NULL,
        first_letter TEXT NOT NULL,
        word_value TEXT NOT NULL,
        lang TEXT DEFAULT 'tr'
      )
    ''');

    await db.insert('oyuncu', {'id': 1, 'skor': 0},
        conflictAlgorithm: ConflictAlgorithm.ignore);
    await _bekleyenPuanTablosunuOlustur(db);
    await _1000BotuVeritabaninaEkle(db);
    await _sqlDosyasindanKelimeleriYukle(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 34) await _bekleyenPuanTablosunuOlustur(db);
    if (oldVersion < 33) {
      await db.execute('DROP TABLE IF EXISTS botlar');
      await db.execute('''
        CREATE TABLE botlar (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          bot_adi TEXT NOT NULL UNIQUE,
          skor INTEGER NOT NULL,
          lang TEXT DEFAULT 'tr'
        )
      ''');
      await _1000BotuVeritabaninaEkle(db);
    }
    if (oldVersion < 35) {
      await db.execute('DROP TABLE IF EXISTS words');
      await db.execute('''
        CREATE TABLE words (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          category_id INTEGER NOT NULL,
          first_letter TEXT NOT NULL,
          word_value TEXT NOT NULL,
          lang TEXT DEFAULT 'tr'
        )
      ''');
      await _sqlDosyasindanKelimeleriYukle(db);
    }
  }

  Future<void> _bekleyenPuanTablosunuOlustur(Database db) {
    return db.execute('''
      CREATE TABLE IF NOT EXISTS bekleyen_mac_puanlari (
        oyuncu_adi TEXT NOT NULL,
        mac_id TEXT NOT NULL,
        puan INTEGER NOT NULL,
        PRIMARY KEY (oyuncu_adi, mac_id)
      )
    ''');
  }
// ---------------- BÖLÜM 3 SONU ----------------

// ==========================================
// BÖLÜM 4: SQL Dosyasından Başlangıç Kelimelerini Yükleme
// ==========================================
  static Future<void> _sqlDosyasindanKelimeleriYukle(Database db) async {
    try {
      String sqlContent = await rootBundle.loadString('assets/game_data.sql');
      List<String> statements = sqlContent.split(';');

      Batch batch = db.batch();
      for (String statement in statements) {
        String trimmed = statement.trim();
        if (trimmed.isNotEmpty) {
          batch.execute(trimmed);
        }
      }

      await batch.commit(continueOnError: true);
    } catch (e) {
      debugPrint("game_data.sql yükleme hatası: $e");
    }
  }
// ---------------- BÖLÜM 4 SONU ----------------

// ==========================================
// BÖLÜM 5: ÇOK DİLLİ 1000 BOT JENERATÖRÜ 🚀🌍
// ==========================================
  static Future<void> _1000BotuVeritabaninaEkle(Database db) async {
    Random random = Random(42);
    final List botListesi = [];
    final Set<String> eklenenIsimler = {};
    int genelIndex = 0;

    void botUret(String lang, List<String> isimler, List<String> ekler, int count) {
      for (int i = 0; i < count; i++) {
        String isim = isimler[i % isimler.length];
        String ek = ekler[random.nextInt(ekler.length)];
        String botAdi = "${isim}_$ek";

        if (eklenenIsimler.contains(botAdi)) {
          botAdi = "${isim}_${ek}_$i";
        }
        eklenenIsimler.add(botAdi);

        int skor = 3000 - ((genelIndex * 2700) ~/ 999);
        genelIndex++;

        botListesi.add({'bot_adi': botAdi, 'skor': skor, 'lang': lang});
      }
    }

    botUret('tr',
        ["Ahmet", "Mehmet", "Ayse", "Fatma", "Burak", "Zeynep", "Elif", "Can", "Ece", "Kaan"],
        ["Pro", "Kral", "Efsane", "TR", "Uzman", "34", "35", "06"], 250);

    botUret('en',
        ["John", "Emma", "Michael", "Sarah", "James", "Emily", "David", "Olivia", "Daniel", "Sophia"],
        ["Pro", "Star", "Master", "Hero", "Gamer", "X", "Alpha"], 250);

    botUret('de',
        ["Hans", "Klaus", "Julia", "Anna", "Lukas", "Laura", "Felix", "Mia", "Leon", "Lea"],
        ["Pro", "Meister", "Chef", "Kaiser", "Blitz", "DE"], 250);

    botUret('es',
        ["Carlos", "Maria", "Alejandro", "Sofia", "Diego", "Lucia", "Mateo", "Valentina", "Hugo", "Isabella"],
        ["Pro", "Maestro", "Jefe", "Rey", "Lider", "ES"], 250);

    Batch batch = db.batch();
    for (var bot in botListesi) {
      batch.insert('botlar', Map<String, Object?>.from(bot),
          conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    await batch.commit(noResult: true);
  }
// ---------------- BÖLÜM 5 SONU ----------------

// ==========================================
// BÖLÜM 6: AKILLI HARF DÖNÜŞTÜRÜCÜ (Dile Göre) 🌍
// ==========================================
  String smartToLowerCase(String text) {
    if (text.isEmpty) return "";
    String lang = appLocale.value.languageCode;

    if (lang == 'tr') {
      return text.trim()
          .replaceAll('İ', 'i')
          .replaceAll('I', 'ı')
          .replaceAll('Ğ', 'ğ')
          .replaceAll('Ü', 'ü')
          .replaceAll('Ş', 'ş')
          .replaceAll('Ö', 'ö')
          .replaceAll('Ç', 'ç')
          .toLowerCase();
    } else {
      return text.trim().toLowerCase();
    }
  }
// ---------------- BÖLÜM 6 SONU ----------------

// ==========================================
// BÖLÜM 7: Kelime Doğruluk Kontrolü (Veritabanı Araması)
// ==========================================
  Future<int> checkWordWithToleranceAndTdk(int catId, String harf, String kelime) async {
    String temizKelime = kelime.trim();
    if (temizKelime.isEmpty || temizKelime == "-") return 0;

    String girilenIlkharf = smartToLowerCase(temizKelime[0]);
    String secilenHarf = smartToLowerCase(harf);

    if (girilenIlkharf != secilenHarf) {
      return 0;
    }

    final language = DatabaseLanguage.fromCode(appLocale.value.languageCode);
    final catalog = await IsimSehirWords.catalog(language.name);
    bool tamDogru = catalog.accepts(catId, temizKelime) ||
        await _checkWordInDb(catId, harf, temizKelime) ||
        await IsimSehirPackageDictionary.accepts(
          categoryId: catId,
          word: temizKelime,
          language: language,
        );
    return tamDogru ? 1 : 0;
  }

  Future<bool> _checkWordInDb(int catId, String harf, String kelime) async {
    final db = await instance.database;
    String lang = appLocale.value.languageCode;

    if (lang.length > 2) {
      lang = lang.substring(0, 2);
    }

    String arananKelime = smartToLowerCase(kelime.trim());
    String arananHarf = smartToLowerCase(harf.trim()[0]);
    String arananHarfBuyuk = arananHarf.toUpperCase();

    if (lang == 'tr') {
      if (arananHarf == 'ı') arananHarfBuyuk = 'I';
      else if (arananHarf == 'i') arananHarfBuyuk = 'İ';
      else if (arananHarf == 'ğ') arananHarfBuyuk = 'Ğ';
      else if (arananHarf == 'ü') arananHarfBuyuk = 'Ü';
      else if (arananHarf == 'ş') arananHarfBuyuk = 'Ş';
      else if (arananHarf == 'ö') arananHarfBuyuk = 'Ö';
      else if (arananHarf == 'ç') arananHarfBuyuk = 'Ç';
    }

    List<String> harfIhtimalleri = [arananHarf, arananHarfBuyuk];
    String placeholders = List.filled(harfIhtimalleri.length, '?').join(', ');

    List res;

    if (catId == 2 || catId == 6) {
      res = await db.query(
        'words',
        where: 'category_id = ? AND first_letter IN ($placeholders)',
        whereArgs: [catId, ...harfIhtimalleri],
      );
    } else {
      res = await db.query(
        'words',
        where: 'category_id = ? AND first_letter IN ($placeholders) AND lang = ?',
        whereArgs: [catId, ...harfIhtimalleri, lang],
      );
    }

    for (var row in res) {
      String dbKelime = smartToLowerCase(row['word_value'].toString().trim());
      if (dbKelime == arananKelime ||
          dbKelime.replaceAll(' ', '') == arananKelime.replaceAll(' ', '')) {
        return true;
      }
    }

    if (lang == 'tr' && _ozelIsimKontrolEt(catId, arananKelime)) return true;

    return false;
  }

  bool _ozelIsimKontrolEt(int catId, String kelime) {
    List<String> yedekOzelIsimler = [
      "ısparta", "ığdır", "içel", "iskenderun", "izmir", "istanbul",
      "isveç", "isviçre", "ispanya", "italya", "irlanda", "israil", "izlanda", "ingiltere"
    ];
    return yedekOzelIsimler.contains(kelime);
  }
// ---------------- BÖLÜM 7 SONU ----------------

// ==========================================
// BÖLÜM 8: Toplu Sözlük Değerlendirmesi
// ==========================================
  Future<List<int>> topluDegerlendirmeMotoru(
      List sorgular, String secilenHarf) async {
    final language = DatabaseLanguage.fromCode(appLocale.value.languageCode);
    final catalog = await IsimSehirWords.catalog(language.name);
    final sonuclar = List<int>.filled(sorgular.length, 0);
    final paketAdaylari = <({int index, int catId, String kelime})>[];
    final arananHarf = smartToLowerCase(secilenHarf);

    for (int i = 0; i < sorgular.length; i++) {
      int catId = sorgular[i]["id"];
      String kelime = sorgular[i]["cvp"].toString().trim();
      if (kelime.isEmpty || kelime == "-") continue;

      if (smartToLowerCase(kelime[0]) != arananHarf) continue;

      if (catalog.accepts(catId, kelime) ||
          await _checkWordInDb(catId, secilenHarf, kelime)) {
        sonuclar[i] = 1;
      } else if (IsimSehirPackageDictionary.supportsCategory(catId)) {
        paketAdaylari.add((index: i, catId: catId, kelime: kelime));
      }
    }

    if (paketAdaylari.isNotEmpty) {
      final paketOnaylari = await IsimSehirPackageDictionary.acceptsBatch(
        queries: [
          for (final aday in paketAdaylari)
            (categoryId: aday.catId, word: aday.kelime),
        ],
        language: language,
      );

      for (final aday in paketAdaylari) {
        final key = IsimSehirPackageDictionary.normalize(aday.kelime, language);
        if (paketOnaylari.contains((aday.catId, key))) {
          sonuclar[aday.index] = 1;
        }
      }
    }

    // Doğru harfle başlayıp sözlüklerde bulunamadığı için 0 alan kelimeleri
    // inceleme paneli için arka planda `reddedilen_kelimeler` koleksiyonuna yaz.
    final reddedilenler = <({int categoryId, String word})>[];
    for (int i = 0; i < sorgular.length; i++) {
      if (sonuclar[i] != 0) continue;
      final catId = sorgular[i]["id"];
      final kelime = sorgular[i]["cvp"].toString().trim();
      if (catId is! int || kelime.isEmpty || kelime == "-") continue;
      if (smartToLowerCase(kelime[0]) != arananHarf) continue;
      reddedilenler.add((categoryId: catId, word: kelime));
    }
    if (reddedilenler.isNotEmpty) {
      unawaited(IsimSehirWords.recordRejectedWords(
        language: language,
        letter: secilenHarf,
        rejected: reddedilenler,
      ));
    }

    return sonuclar;
  }
// ---------------- BÖLÜM 8 SONU ----------------

// ==========================================
// BÖLÜM 9: Botlar İçin Rastgele Kelime Seçme Motoru
// ==========================================
  static const _botKategoriKelimeSiniri = 20;
  static final _botRandom = Random();

  Future<String?> getBotKelime(int catId, String harf) async {
    final lang = appLocale.value.languageCode;
    final kucukHarf = smartToLowerCase(harf);
    final havuz = await rootBundle.loadStructuredData(
      'assets/data/isim_sehir_bot_words.txt',
      _botKelimeleriniOku,
    );
    final catalog = await IsimSehirWords.catalog(lang);
    return catalog.botWord(
        catId, kucukHarf, havuz[(lang, kucukHarf, catId)] ?? const [], _botRandom);
  }

  static Future<Map<(String, String, int), List<String>>> _botKelimeleriniOku(
    String icerik,
  ) async {
    final havuz = <(String, String, int), List<String>>{};
    for (final satir in const LineSplitter().convert(icerik).skip(1)) {
      if (satir.isEmpty) continue;
      final sutunlar = satir.split('|');
      final dil = sutunlar[0];
      final harf = sutunlar[1];
      // İlk iki sütun dil ve harf, sonraki sütunlar kategori 1–6.
      for (var sutun = 2; sutun < sutunlar.length; sutun++) {
        final liste = sutunlar[sutun];
        if (liste.isEmpty) continue;
        havuz[(dil, harf, sutun - 1)] = liste
            .split(',')
            .take(_botKategoriKelimeSiniri)
            .toList(growable: false);
      }
    }
    return havuz;
  }
// ---------------- BÖLÜM 9 SONU ----------------

// ============================================================
// BÖLÜM 9.5: ADAM ASMACA KELİME ÇEKME MOTORU
// ============================================================
  Future<List> getHangmanWords({
    String lang = 'tr',
    int perCategory = 2,
  }) async {
    final db = await instance.database;

    // ALT BÖLÜM 9.5.1: İsim hariç mevcut kategorileri bul
    final categoryRows = await db.rawQuery('''
      SELECT DISTINCT category_id
      FROM words
      WHERE lang = ?
        AND category_id != 1
      ORDER BY category_id
    ''', [lang]);

    final List combined = [];

    // ALT BÖLÜM 9.5.2: Her kategoriden farklı harfli kelimeler seç
    for (final categoryRow in categoryRows) {
      final rawId = categoryRow['category_id'];
      final int? catId = rawId is int
          ? rawId
          : int.tryParse(rawId?.toString() ?? '');

      if (catId == null) continue;

      final rows = await db.rawQuery('''
        SELECT DISTINCT category_id, first_letter, word_value
        FROM words
        WHERE lang = ?
          AND category_id = ?
          AND word_value NOT LIKE '% %'
          AND LENGTH(word_value) BETWEEN 4 AND 11
        ORDER BY RANDOM()
      ''', [lang, catId]);

      final Set<String> usedLetters = {};
      int added = 0;

      for (final row in rows) {
        final String word = (row['word_value'] ?? '').toString().trim();
        if (word.isEmpty) continue;

        final String firstLetter = word.substring(0, 1).toUpperCase();

        if (usedLetters.add(firstLetter)) {
          combined.add(row);
          added++;
          if (added >= perCategory) break;
        }
      }
    }

    // ALT BÖLÜM 9.5.3: Kelimeleri karıştır
    combined.shuffle();
    return combined;
  }
// ================= BÖLÜM 9.5 SONU =================

// ============================================================
// BÖLÜM 9.6: ADAM ASMACA BAĞIMSIZ FIRESTORE PUANLARI
// ============================================================
  Future<void> saveHangmanScore({
    required String oyuncuAdi,
    required String macId,
    required int puan,
    required bool isPvp,
    bool? kazandi,
    DatabaseLanguage? language,
  }) async {
    final isim = oyuncuAdi.trim();
    if (isim.isEmpty || isim == 'Misafir' || macId.trim().isEmpty) return;
    final safePoints = max(0, puan);
    final firestore = FirebaseFirestore.instance;
    final playerRef = GameLeaderboard.hangman.scores(language).doc(isim);
    final markerRef = playerRef.collection('kaydedilen_maclar').doc(macId);

    await firestore.runTransaction((transaction) async {
      final marker = await transaction.get(markerRef);
      if (marker.exists) return;
      final player = await transaction.get(playerRef);
      final data = player.data() ?? {};
      int previous(String key) => (data[key] as num?)?.toInt() ?? 0;
      final modeKey = isPvp ? 'pvpPuan' : 'soloPuan';
      final updates = {
        'kullanici_adi': isim,
        'is_bot': false,
        'toplamPuan': previous('toplamPuan') + safePoints,
        modeKey: previous(modeKey) + safePoints,
        'macSayisi': previous('macSayisi') + 1,
        'son_guncelleme': FieldValue.serverTimestamp(),
      };
      if (isPvp && kazandi != null) {
        final resultKey = kazandi ? 'kazanilanMac' : 'kaybedilenMac';
        updates[resultKey] = previous(resultKey) + 1;
      } else if (isPvp) {
        updates['beraberlik'] = previous('beraberlik') + 1;
      }
      transaction.set(playerRef, updates, SetOptions(merge: true));
      transaction.set(markerRef, {
        'puan': safePoints,
        'tur': isPvp ? 'pvp' : 'solo',
        'kayit_zamani': FieldValue.serverTimestamp(),
      });
    });
  }
// ====================== BÖLÜM 9.6 SONU ======================

// ============================================================
// BÖLÜM 9.7: BİR KELİME BİR İŞLEM BAĞIMSIZ FIRESTORE PUANLARI
// ============================================================
  Future<void> saveKelimeIslemScore({
    required String oyuncuAdi,
    required String macId,
    required int puan,
    required bool isPvp,
    bool? kazandi,
    DatabaseLanguage? language,
  }) async {
    final isim = oyuncuAdi.trim();
    if (isim.isEmpty || isim == 'Misafir' || macId.trim().isEmpty) return;
    final safePoints = max(0, puan);
    final firestore = FirebaseFirestore.instance;
    final playerRef = GameLeaderboard.kelimeIslem.scores(language).doc(isim);
    final markerRef = playerRef.collection('kaydedilen_maclar').doc(macId);

    await firestore.runTransaction((transaction) async {
      final marker = await transaction.get(markerRef);
      if (marker.exists) return;
      final player = await transaction.get(playerRef);
      final data = player.data() ?? {};
      int previous(String key) => (data[key] as num?)?.toInt() ?? 0;
      final modeKey = isPvp ? 'pvpPuan' : 'soloPuan';
      final updates = {
        'kullanici_adi': isim,
        'is_bot': false,
        'toplamPuan': previous('toplamPuan') + safePoints,
        modeKey: previous(modeKey) + safePoints,
        'macSayisi': previous('macSayisi') + 1,
        'son_guncelleme': FieldValue.serverTimestamp(),
      };
      if (isPvp && kazandi != null) {
        final resultKey = kazandi ? 'kazanilanMac' : 'kaybedilenMac';
        updates[resultKey] = previous(resultKey) + 1;
      } else if (isPvp) {
        updates['beraberlik'] = previous('beraberlik') + 1;
      }
      transaction.set(playerRef, updates, SetOptions(merge: true));
      transaction.set(markerRef, {
        'puan': safePoints,
        'tur': isPvp ? 'pvp' : 'solo',
        'kayit_zamani': FieldValue.serverTimestamp(),
      });
    });
  }

  Future getKelimeIslemScoreSummary(
    String oyuncuAdi, {
    DatabaseLanguage? language,
  }) async {
    final isim = oyuncuAdi.trim();
    if (isim.isEmpty || isim == 'Misafir') {
      return {'soloPuan': 0, 'pvpPuan': 0, 'toplamPuan': 0};
    }
    try {
      final doc = await GameLeaderboard.kelimeIslem
          .scores(language)
          .doc(isim)
          .get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        final solo = (data['soloPuan'] as num?)?.toInt() ?? 0;
        final pvp = (data['pvpPuan'] as num?)?.toInt() ?? 0;
        final toplam = (data['toplamPuan'] as num?)?.toInt() ?? (solo + pvp);
        return {
          'soloPuan': solo,
          'pvpPuan': pvp,
          'toplamPuan': toplam,
        };
      }
    } catch (e) {
      debugPrint('Bir Kelime Bir İşlem skor okuma hatası: $e');
    }
    return {'soloPuan': 0, 'pvpPuan': 0, 'toplamPuan': 0};
  }
// ====================== BÖLÜM 9.7 SONU ======================

// ==========================================
// BÖLÜM 10 & 11: Skor İşlemleri
// ==========================================
  Future<int> getOyuncuSkor({String? oyuncuAdi}) async {
    if (oyuncuAdi != null && oyuncuAdi.isNotEmpty && oyuncuAdi != 'Misafir') {
      try {
        final profile = await FirebaseFirestore.instance
            .collection('liderlik_tablosu').doc(oyuncuAdi).get();
        final score = (profile.data()?['skor'] as num?)?.toInt();
        if (score != null) return score;
      } catch (e) {
        debugPrint('Çevrimiçi puan okunamadı: $e');
      }
    }
    final db = await instance.database;
    List res = await db.query('oyuncu');
    if (res.isNotEmpty) return res.first['skor'] as int;
    return 0;
  }

  Future<int> saveOyuncuSkor(
    String oyuncuAdi,
    int eklenecekSkor, {
    required String macId,
    required bool onlineMatch,
  }) async {
    final isim = oyuncuAdi.trim();
    final db = await instance.database;
    final hasProfile = isim.isNotEmpty && isim != 'Misafir';
    final pending = {
      if (hasProfile)
        for (final row in await db.query('bekleyen_mac_puanlari',
            where: 'oyuncu_adi = ?', whereArgs: [isim], limit: 50))
          row['mac_id'] as String: row['puan'] as int,
      macId: eklenecekSkor,
    };
    int? cloudTotal;
    if (hasProfile) {
      final firestore = FirebaseFirestore.instance;
      final player = firestore.collection('liderlik_tablosu').doc(isim);
      try {
        cloudTotal = await firestore.runTransaction((tx) async {
          final profile = await tx.get(player);
          final previous = (profile.data()?['skor'] as num?)?.toInt() ?? 0;
          final unsaved = <DocumentReference<Map<String, dynamic>>, int>{};
          for (final entry in pending.entries) {
            final marker = player.collection('kaydedilen_maclar').doc(entry.key);
            if (!(await tx.get(marker)).exists) unsaved[marker] = entry.value;
          }
          if (unsaved.isEmpty) return previous;

          final total = unsaved.values.fold(previous, (total, points) => total + points);
          tx.set(player, {
            'kullanici_adi': isim,
            'skor': total,
            'is_bot': false,
            'son_guncelleme': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
          for (final entry in unsaved.entries) {
            tx.set(entry.key, {'puan': entry.value, 'tarih': FieldValue.serverTimestamp()});
          }
          return total;
        });
      } catch (e) {
        if (onlineMatch) rethrow;
        debugPrint('Çevrimiçi puan kaydedilemedi: $e');
      }
    }

    return db.transaction((tx) async {
      final rows = await tx.query('oyuncu', where: 'id = ?', whereArgs: [1]);
      final existing = rows.isEmpty ? 0 : (rows.first['skor'] as int);
      int total = cloudTotal ?? (existing + eklenecekSkor);
      if (cloudTotal != null) {
        await tx.delete('bekleyen_mac_puanlari',
          where: 'oyuncu_adi = ? AND mac_id IN (${List.filled(pending.length, '?').join(',')})',
          whereArgs: [isim, ...pending.keys],
        );
      } else if (hasProfile) {
        final saved = await tx.query('bekleyen_mac_puanlari',
            where: 'oyuncu_adi = ? AND mac_id = ?', whereArgs: [isim, macId]);
        if (saved.isEmpty) {
          await tx.insert('bekleyen_mac_puanlari', {
            'oyuncu_adi': isim, 'mac_id': macId, 'puan': eklenecekSkor,
          });
        } else {
          total = existing;
        }
      }
      await tx.insert('oyuncu', {'id': 1, 'skor': total},
          conflictAlgorithm: ConflictAlgorithm.replace);
      return total;
    });
  }

  Future<void> saveBotSkor(String botAdi, int eklenecekSkor) async {
    final db = await instance.database;
    List res = await db.query('botlar', where: 'bot_adi = ?', whereArgs: [botAdi]);

    if (res.isEmpty) return;
    int mevcut = res.first['skor'] as int;
    int yeniBotSkor = mevcut + eklenecekSkor;

    await db.update('botlar', {'skor': yeniBotSkor}, where: 'bot_adi = ?', whereArgs: [botAdi]);

    try {
      await FirebaseFirestore.instance.collection('liderlik_tablosu').doc(botAdi).set({
        'kullanici_adi': botAdi,
        'skor': yeniBotSkor,
        'is_bot': true,
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint("Firebase bot skor güncelleme hatası: $e");
    }
  }
// ---------------- BÖLÜM 10 & 11 SONU ----------------

// ==========================================
// BÖLÜM 12: KÜLTÜREL BOT SEÇİMİ 🌍
// ==========================================
  Future getRandomBot([List<String>? haricTutulacakBotlar]) async {
    final db = await instance.database;
    String lang = appLocale.value.languageCode;

    List botlar = await db.query('botlar', where: 'lang = ?', whereArgs: [lang]);

    if (botlar.isEmpty) {
      botlar = await db.query('botlar', where: 'lang = ?', whereArgs: ['tr']);
    }

    if (botlar.isNotEmpty) {
      List secilebilirBotlar = List.from(botlar);

      if (haricTutulacakBotlar != null && haricTutulacakBotlar.isNotEmpty) {
        secilebilirBotlar.removeWhere((b) => haricTutulacakBotlar.contains(b['bot_adi']));
      }

      if (secilebilirBotlar.isEmpty) {
        secilebilirBotlar = List.from(botlar);
      }

      secilebilirBotlar.shuffle();
      return Map<String, dynamic>.from(secilebilirBotlar.first);
    }
    return {'bot_adi': 'Ahmet_34', 'skor': 3000};
  }
// ---------------- BÖLÜM 12 SONU ----------------

// ==========================================
// BÖLÜM 13: Hızlı Sıralama Sayacı
// ==========================================
  Future getHizliSiralamaVeToplamOyuncu(int benimSkorum) async {
    final db = await instance.database;
    var botResult = await db.rawQuery('SELECT COUNT(*) FROM botlar WHERE skor > ?', [benimSkorum]);
    int ustumdekiBotSayisi = Sqflite.firstIntValue(botResult) ?? 0;

    int ustumdekiGercekOyuncuSayisi = 0;
    int toplamGercekOyuncuSayisi = 0;

    try {
      var ustumdekilerSnapshot = await FirebaseFirestore.instance
          .collection('liderlik_tablosu').where('is_bot', isEqualTo: false)
          .where('skor', isGreaterThan: benimSkorum).count().get().timeout(const Duration(seconds: 5));
      ustumdekiGercekOyuncuSayisi = ustumdekilerSnapshot.count ?? 0;

      var toplamGercekSnapshot = await FirebaseFirestore.instance
          .collection('liderlik_tablosu').where('is_bot', isEqualTo: false)
          .count().get().timeout(const Duration(seconds: 5));
      toplamGercekOyuncuSayisi = toplamGercekSnapshot.count ?? 0;
    } catch (e) {
      debugPrint("Sıralama sayılırken Firebase hatası: $e");
    }

    int benimSiralamam = ustumdekiBotSayisi + ustumdekiGercekOyuncuSayisi + 1;
    int gercekKisiSayisi = max(1, toplamGercekOyuncuSayisi);
    int toplamOyuncu = 1000 + gercekKisiSayisi;

    return {'sira': benimSiralamam, 'toplam': toplamOyuncu};
  }
// ---------------- BÖLÜM 13 SONU ----------------
}
// ============================================================================
// DOSYA SONU
// ============================================================================
