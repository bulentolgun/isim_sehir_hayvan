// ============================================================================
// BÖLÜM 1: KÜTÜPHANELER VE İÇE AKTARMALAR (IMPORTS)
// ============================================================================
import 'dart:io';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:device_info_plus/device_info_plus.dart';

import 'game_selection_page.dart';
import 'widgets/app_language_menu.dart';
import 'rules_page.dart';
import 'contact_us_page.dart';
import 'l10n/app_localizations.dart';
import 'main.dart';
import 'privacy_policy_page.dart';
import 'multiplayer_navigation.dart';
import 'services/global_social_service.dart';
import 'services/multiplayer_rooms.dart';
import 'dart:ui';
// ---------------- BÖLÜM 1 SONU ----------------


// ============================================================================
// BÖLÜM 2: SINIF TANIMLAMALARI VE DEĞİŞKENLER (STATE & VARIABLES)
// ============================================================================
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  // --- 2.1. Alt Başlık: UI Kontrolcüleri ve Değişkenler ---
  final TextEditingController _nameController = TextEditingController();

  int secilenYuzIndex = 0;
  int secilenAksesuarIndex = 0;
  int secilenRenkIndex = 0;

  String? savedOyuncuAdi;
  int? savedYuzIndex;
  int? savedAksesuarIndex;
  int? savedRenkIndex;
  bool hasSavedUser = false;

  bool _isLoading = false;
  bool _kullanimSartlariKabulEdildi = false;

  // --- 2.3. Alt Başlık: Avatar Özelleştirme Listeleri ---
  final List<String> yuzler = ["😀", "😎", "🦊", "🐱", "🦁", "🐻"];
  final List<String> aksesuarlar = ["👑", "🕶️", "🎧", "🎩", "🎀", "⭐"];
  final List<Color> renkler = [
    Colors.blue,
    Colors.orange,
    Colors.green,
    Colors.indigo,
    Colors.pink,
    Colors.red
  ];

  // --- 2.4. Alt Başlık: Yasaklı Kelimeler Filtresi ---
  final List<String> yasakliKelimeler = [
    "amk", "sik", "piç", "orospu", "oç", "sg", "yarrak", "göt",
    "meme", "dalyarak", "pezevenk", "kaltak", "fahişe", "amq",
    "aq", "mk", "sürtük", "yavşak", "ibne", "kahpe", "gay",
    "porno", "sex", "bok"
  ];
// ---------------- BÖLÜM 2 SONU ----------------


// ============================================================================
// BÖLÜM 3: YARDIMCI FONKSİYONLAR VE KONTROLLER (HELPER METHODS)
// ============================================================================
  // --- 3.1. Alt Başlık: Türkçe Karakter Küçültme ---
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

  // --- 3.2. Alt Başlık: İsim Uygunluk ve Küfür Kontrolü ---
  bool _isimUygunMu(String isim) {
    String temizIsim = isim.trim();

    String sadeceHarfler = temizIsim.replaceAll(RegExp(r'[\d\W_]'), '');
    if (sadeceHarfler.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(AppLocalizations.of(context)!.nameTooShortError),
            backgroundColor: Colors.red),
      );
      return false;
    }

    String kucukIsim = trToLowerCase(temizIsim);
    String hileCozulmus = kucukIsim
        .replaceAll('1', 'i')
        .replaceAll('0', 'o')
        .replaceAll('3', 'e')
        .replaceAll('@', 'a')
        .replaceAll('5', 's');

    String sadeceHarflerVeBosluk =
    hileCozulmus.replaceAll(RegExp(r'[^a-zçğıöşü\s]'), '');
    String bitisikKelime = sadeceHarflerVeBosluk.replaceAll(RegExp(r'\s+'), '');

    if (yasakliKelimeler.contains(bitisikKelime)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(AppLocalizations.of(context)!.profanityNameError),
            backgroundColor: Colors.red),
      );
      return false;
    }

    List<String> kelimeler = sadeceHarflerVeBosluk.split(RegExp(r'\s+'));
    for (var kelime in kelimeler) {
      if (yasakliKelimeler.contains(kelime)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(AppLocalizations.of(context)!.profanityNameError),
              backgroundColor: Colors.red),
        );
        return false;
      }
    }

    return true;
  }
// ---------------- BÖLÜM 3 SONU ----------------


// ============================================================================
// BÖLÜM 4: CİHAZ, KAYIT VE FİREBASE İŞLEMLERİ (BACKEND & STORAGE)
// ============================================================================
  // --- 4.1. Alt Başlık: Başlangıç (Init) ve Bitiş (Dispose) ---
  @override
  void initState() {
    super.initState();
    _loadSavedUser();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  // --- 4.2. Alt Başlık: Kayıtlı Kullanıcıyı Cihazdan Çekme ---
  Future<void> _loadSavedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString('saved_oyuncu_adi');

    if (name != null && name.isNotEmpty && mounted) {
      setState(() {
        savedOyuncuAdi = name;
        savedYuzIndex = (prefs.getInt('saved_yuz_index') ?? 0).clamp(0, yuzler.length - 1);
        savedAksesuarIndex = (prefs.getInt('saved_aksesuar_index') ?? 0).clamp(0, aksesuarlar.length - 1);
        savedRenkIndex = (prefs.getInt('saved_renk_index') ?? 0).clamp(0, renkler.length - 1);
        hasSavedUser = true;
      });

      // Davet kodu varsa otomatik odaya giriş yap
      if (globalBekleyenOdaKodu != null && globalBekleyenOdaKodu!.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.roomInviteDetected),
            backgroundColor: Colors.green.shade700,
            duration: const Duration(seconds: 2),
          ),
        );

        setState(() {
          _isLoading = true;
        });

        _girisYap(savedOyuncuAdi!, savedYuzIndex!, savedAksesuarIndex!, savedRenkIndex!);
      }
    }
  }

  // --- 4.3. Alt Başlık: Benzersiz Cihaz ID Üretimi ---
  Future<String> _getDeviceId() async {
    final DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
    try {
      if (kIsWeb) {
        return "web_device_${DateTime.now().millisecondsSinceEpoch}";
      }

      if (Platform.isAndroid) {
        AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
        return androidInfo.id;
      } else if (Platform.isIOS) {
        IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
        return iosInfo.identifierForVendor ?? "ios_unknown_device";
      }
    } catch (e) {
      debugPrint("Cihaz ID alma hatası: $e");
    }
    return "unknown_device_${DateTime.now().millisecondsSinceEpoch}";
  }

  // --- 4.4. Alt Başlık: Kullanıcı Bilgilerini Cihaza Kaydetme ---
  Future<void> _saveUser(String name, int yuz, int aksesuar, int renk) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('saved_oyuncu_adi', name);
    await prefs.setInt('saved_yuz_index', yuz);
    await prefs.setInt('saved_aksesuar_index', aksesuar);
    await prefs.setInt('saved_renk_index', renk);
  }

  // --- 4.5. Alt Başlık: Firebase Kayıt ve Oyuna Yönlendirme ---
  Future<void> _girisYap(String name, int yuz, int aksesuar, int renk) async {
    try {
      await _saveUser(name, yuz, aksesuar, renk);
      String deviceId = await _getDeviceId();
      String safeName = trToLowerCase(name).replaceAll(RegExp(r'\s+'), '_');
      final userDoc = FirebaseFirestore.instance
          .collection('kullanicilar')
          .doc("${deviceId}_$safeName");

      await userDoc.set({
        'deviceId': deviceId,
        'oyuncuAdi': name,
        'yuzIndex': yuz,
        'aksesuarIndex': aksesuar,
        'renkIndex': renk,
        'sonGirisTarihi': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)).timeout(const Duration(seconds: 10));

      if (mounted) {
        unawaited(GlobalSocialService.instance.start(name));
        final code = globalBekleyenOdaKodu;
        if (code != null && code.isNotEmpty) {
          globalBekleyenOdaKodu = null;
          try {
            final room = await MultiplayerRooms.join(
              code: code,
              player: name,
              language: appLocale.value.languageCode,
            );
            if (!mounted) return;
            await Navigator.of(context).push(multiplayerLobbyRoute(
              room: room,
              name: name,
              face: yuz,
              accessory: aksesuar,
              color: renk,
            ));
            if (mounted) _loadSavedUser();
            return;
          } catch (e) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(e is RoomException
                  ? e.message
                  : AppLocalizations.of(context)!.roomInviteFailed)),
            );
          }
        }

        // Normal giriş yapıldıysa önce oyun seçimine yönlendir
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => GameSelectionPage(
              oyuncuAdi: name,
              yuzIndex: yuz,
              aksesuarIndex: aksesuar,
              renkIndex: renk,
            ),
          ),
        );

        if (mounted) _loadSavedUser();
      }
    } on TimeoutException catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(AppLocalizations.of(context)!.connectionTimeoutError),
              backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      debugPrint("Firebase Kullanıcı Kayıt Hatası: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(AppLocalizations.of(context)!.serverConnectionError),
              backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
// ---------------- BÖLÜM 4 SONU ----------------


/// ============================================================================
// BÖLÜM 5: KULLANICI ARAYÜZÜ (YENİ KOMPAKT TASARIM & UI BİLDİRİMİ)
// ============================================================================
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    String dil = Localizations.localeOf(context).languageCode;


    final Color activeColor = renkler[(savedRenkIndex ?? 0).clamp(0, renkler.length - 1)];
    final String mevcutOyuncu = savedOyuncuAdi ??
        (_nameController.text.trim().isEmpty ? AppLocalizations.of(context)!.defaultPlayerName : _nameController.text.trim());

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFFFAF9FF), // 🚀 AÇIK LAVANTA ZEMİN EKLENDİ

      // --- 5.1. Alt Başlık: Üst Menü (AppBar) ---
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: const AppLanguageMenu(),
        actions: [
          if (hasSavedUser && savedOyuncuAdi != null)
            Builder(
              builder: (context) => IconButton(
                icon: const Icon(Icons.menu_rounded, color: Color(0xFF4A148C), size: 30),
                tooltip: AppLocalizations.of(context)!.menuTooltip,
                onPressed: () => Scaffold.of(context).openEndDrawer(),
              ),
            ),
          if (hasSavedUser && savedOyuncuAdi != null) const SizedBox(width: 4),
        ],
      ),

      // --- 5.2. Alt Başlık: Yan Menü (EndDrawer) ---
      endDrawer: Drawer(
        child: Column(
          children: [
            UserAccountsDrawerHeader(
              decoration: const BoxDecoration(color: Color(0xFF7B1FA2)),
              currentAccountPicture: CircleAvatar(
                backgroundColor: Colors.white,
                child: Icon(Icons.person, size: 45, color: Colors.purple.shade700),
              ),
              accountName: Text(mevcutOyuncu, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              accountEmail: Text(AppLocalizations.of(context)!.welcomeContestant),
            ),
            ListTile(
              leading: const Icon(Icons.menu_book_rounded, color: Colors.purple),
              title: Text(AppLocalizations.of(context)!.gameRules, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(AppLocalizations.of(context)!.gameRulesSubtitle),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (context) => const RulesPage()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined, color: Colors.purple),
              title: Text(AppLocalizations.of(context)!.privacyPolicy, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              subtitle: Text(AppLocalizations.of(context)!.privacyPolicySubtitle),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const PrivacyPolicyPage()),
                );
              },
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.mark_email_unread_rounded, color: Colors.purple),
              title: Text(AppLocalizations.of(context)!.contactUs, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(AppLocalizations.of(context)!.contactUsSubtitle),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => ContactUsPage(oyuncuAdi: mevcutOyuncu)));
              },
            ),
            const Divider(height: 1),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(AppLocalizations.of(context)!.versionText, style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
            ),
          ],
        ),
      ),

      // --- 5.3. Alt Başlık: Arka Plan ve Ana İçerik ---
      body: Container(
        width: double.infinity,
        height: double.infinity,
        // 🚀 ARKA PLAN RESMİ (DecorationImage bloğu) BURADAN TAMAMEN SİLİNDİ

        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 5.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [

                // --- 5.4. Alt Başlık: Logo ve Slogan ---
                // 🚀 GÜNCELLEME: Logo boyutu 0.75'ten 0.60'a küçültüldü
                Image.asset(
                  dil == 'de'
                      ? 'assets/ana_logo_de.webp'
                      : dil == 'en'
                      ? 'assets/ana_logo_en.webp'
                      : dil == 'es'
                      ? 'assets/ana_logo_es.webp'
                      : 'assets/ana_logo_tr.webp',
                  width: MediaQuery.of(context).size.width * 0.60,
                ),
                const SizedBox(height: 8),

                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4ECF7),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    AppLocalizations.of(context)!.gameSubtitle,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF6A1B9A)),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 10),

                // --- 5.5. Alt Başlık: Kayıtlı Kullanıcı Oturum Yönetimi ---
                if (hasSavedUser && savedOyuncuAdi != null) ...[
                  Card(
                    elevation: 5,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          Text(AppLocalizations.of(context)!.lastLoggedInPlayer,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black54)),
                          const SizedBox(height: 10),
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              CircleAvatar(
                                radius: 40,
                                backgroundColor: activeColor.withOpacity(0.2),
                                child: Text(yuzler[savedYuzIndex!], style: const TextStyle(fontSize: 35)),
                              ),
                              Positioned(
                                top: 0,
                                right: 0,
                                child: Text(aksesuarlar[savedAksesuarIndex!], style: const TextStyle(fontSize: 24)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(savedOyuncuAdi!,
                              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: activeColor)),
                          const SizedBox(height: 15),
                          ElevatedButton.icon(
                            onPressed: _isLoading
                                ? null
                                : () => _girisYap(savedOyuncuAdi!, savedYuzIndex!, savedAksesuarIndex!, savedRenkIndex!),
                            icon: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 24),
                            label: Text(AppLocalizations.of(context)!.continueWithSamePlayer,
                                style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF7B1FA2),
                              disabledBackgroundColor: Colors.grey.shade400,
                              minimumSize: const Size(double.infinity, 45),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextButton.icon(
                    onPressed: () {
                      setState(() {
                        _nameController.clear();
                        hasSavedUser = false;
                        secilenYuzIndex = 0;
                        secilenAksesuarIndex = 0;
                        secilenRenkIndex = 0;
                      });
                    },
                    icon: const Icon(Icons.swap_horiz, color: Color(0xFF7B1FA2)),
                    label: Text(AppLocalizations.of(context)!.loginWithDifferentName,
                        style: const TextStyle(color: Color(0xFF7B1FA2), fontSize: 14, fontWeight: FontWeight.bold)),
                  ),
                ] else ...[
                  // --- 5.6. Alt Başlık: Yeni Oyuncu Kayıt Formu ---
                  if (savedOyuncuAdi != null) ...[
                    InkWell(
                      onTap: () => setState(() => hasSavedUser = true),
                      borderRadius: BorderRadius.circular(30),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF4ECF7),
                          border: Border.all(color: const Color(0xFFD2B4DE), width: 1.5),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: Colors.white,
                              child: Text(
                                yuzler[(savedYuzIndex ?? 0).clamp(0, yuzler.length - 1)],
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 180),
                              child: Text(
                                "${savedOyuncuAdi!} ${AppLocalizations.of(context)!.returnToProfile}",
                                style: const TextStyle(color: Color(0xFF6A1B9A), fontWeight: FontWeight.w700, fontSize: 12),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFF6A1B9A), size: 12),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],

                  // --- 5.7. Alt Başlık: Kullanıcı Adı Girişi ---
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.purple.withOpacity(0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: TextField(
                      controller: _nameController,
                      maxLength: 15,
                      autocorrect: false,
                      enableSuggestions: false,
                      keyboardType: TextInputType.name,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        hintText: AppLocalizations.of(context)!.playerNameLabel,
                        prefixIcon: const Icon(Icons.person, color: Color(0xFF7B1FA2), size: 24),
                        contentPadding: const EdgeInsets.symmetric(vertical: 12),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                            borderSide: const BorderSide(color: Color(0xFF8A2BE2), width: 1.5)
                        ),
                        enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                            borderSide: const BorderSide(color: Color(0xFFD2B4DE), width: 1.5)
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderSide: const BorderSide(color: Color(0xFF8A2BE2), width: 2.0),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        counterText: "",
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // --- 5.8. Alt Başlık: Avatar Özelleştirme Paneli ---
                  // 🚀 GÜNCELLEME: İç boşluklar (padding) 14'ten 10'a düşürüldü
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9F1FA),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(AppLocalizations.of(context)!.customizeAvatar,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF4A148C))),
                        const SizedBox(height: 6),

                        Text(AppLocalizations.of(context)!.chooseExpression, style: TextStyle(color: Colors.grey.shade700, fontSize: 12)),
                        const SizedBox(height: 4),
                        SizedBox(
                          height: 50,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: yuzler.length,
                            itemBuilder: (context, index) {
                              return GestureDetector(
                                onTap: () => setState(() => secilenYuzIndex = index),
                                child: Container(
                                  margin: const EdgeInsets.only(right: 10),
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    border: Border.all(
                                        color: secilenYuzIndex == index ? const Color(0xFF8A2BE2) : Colors.transparent,
                                        width: 2),
                                    borderRadius: BorderRadius.circular(14),
                                    boxShadow: [
                                      if (secilenYuzIndex != index)
                                        BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 4, offset: const Offset(0, 2))
                                    ],
                                  ),
                                  child: Center(child: Text(yuzler[index], style: const TextStyle(fontSize: 22))),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 10),

                        Text(AppLocalizations.of(context)!.chooseAccessory, style: TextStyle(color: Colors.grey.shade700, fontSize: 12)),
                        const SizedBox(height: 4),
                        SizedBox(
                          height: 50,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: aksesuarlar.length,
                            itemBuilder: (context, index) {
                              return GestureDetector(
                                onTap: () => setState(() => secilenAksesuarIndex = index),
                                child: Container(
                                  margin: const EdgeInsets.only(right: 10),
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    border: Border.all(
                                        color: secilenAksesuarIndex == index ? const Color(0xFF8A2BE2) : Colors.transparent,
                                        width: 2),
                                    borderRadius: BorderRadius.circular(14),
                                    boxShadow: [
                                      if (secilenAksesuarIndex != index)
                                        BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 4, offset: const Offset(0, 2))
                                    ],
                                  ),
                                  child: Center(child: Text(aksesuarlar[index], style: const TextStyle(fontSize: 22))),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 10),

                        Text(AppLocalizations.of(context)!.chooseThemeColor, style: TextStyle(color: Colors.grey.shade700, fontSize: 12)),
                        const SizedBox(height: 4),
                        SizedBox(
                          height: 35,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: renkler.length,
                            itemBuilder: (context, index) {
                              return GestureDetector(
                                onTap: () => setState(() => secilenRenkIndex = index),
                                child: Container(
                                  width: 35,
                                  margin: const EdgeInsets.only(right: 10),
                                  decoration: BoxDecoration(
                                    color: renkler[index],
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: secilenRenkIndex == index ? Colors.black87 : Colors.transparent, width: 2),
                                    boxShadow: [
                                      BoxShadow(color: renkler[index].withOpacity(0.4), blurRadius: 4, offset: const Offset(0, 2))
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  // --- 5.9. Alt Başlık: EULA (Kullanım Şartları) Onay Kutusu ---
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: 20,
                        width: 20,
                        child: Checkbox(
                          value: _kullanimSartlariKabulEdildi,
                          activeColor: const Color(0xFF7B1FA2),
                          checkColor: Colors.white,
                          // 🚀 ÇERÇEVE RENGİ KOYULAŞTIRILDI (Açık zeminde görünmesi için)
                          side: const BorderSide(color: Colors.black54, width: 1.5),
                          onChanged: (bool? value) {
                            setState(() {
                              _kullanimSartlariKabulEdildi = value ?? false;
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              _kullanimSartlariKabulEdildi = !_kullanimSartlariKabulEdildi;
                            });
                          },
                          child: Text(
                            l10n.userAgreementText,
                            // 🚀 BEYAZ YAZI SİYAH/KOYU GRİ YAPILDI
                            style: const TextStyle(fontSize: 11, color: Colors.black87, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),

                  // 🚀🚀🚀 YENİ EKLENDİ: EKSİK OLAN GİRİŞ YAP BUTONU 🚀🚀🚀
                  // --- 5.10. Alt Başlık: Yeni Oyuncu Giriş Butonu ---
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : () {
                        // 1. Sözleşme kontrolü
                        if (!_kullanimSartlariKabulEdildi) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(l10n.userAgreementRequired),
                              backgroundColor: Colors.red,
                            ),
                          );
                          return;
                        }
                        // 2. İsim küfür ve uzunluk kontrolü
                        if (_isimUygunMu(_nameController.text)) {
                          setState(() => _isLoading = true);
                          // 3. Her şey tamamsa Firebase'e kaydet ve Lobiye geç
                          _girisYap(
                            _nameController.text.trim(),
                            secilenYuzIndex,
                            secilenAksesuarIndex,
                            secilenRenkIndex,
                          );
                        }
                      },
                      icon: _isLoading
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 28),
                      label: Text(
                        l10n.loginAndStart,
                        style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF7B1FA2),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                        elevation: 5,
                      ),
                    ),
                  ),
                  // En alt kısma ekstra nefes boşluğu
                  const SizedBox(height: 30),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
// ============================================================================
// SAYFA SONU
// ===============================================================================================================================================
