// ============================================================================
// BÖLÜM 1: KÜTÜPHANELER, SINIF TANIMI VE BAŞLANGIÇ AYARLARI
// ============================================================================
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'l10n/app_localizations.dart';
import 'ad_service.dart';
import 'services/play_time_ad_gate.dart';

class ResultPage extends StatefulWidget {
  final String oyuncuAdi;
  final Map<String, int> tumMacSkorlari;
  final int eskiGenelPuan;
  final int yeniGenelPuan;
  final int eskiSiralama;
  final int yeniSiralama;

  const ResultPage({
    super.key,
    required this.oyuncuAdi,
    required this.tumMacSkorlari,
    required this.eskiGenelPuan,
    required this.yeniGenelPuan,
    required this.eskiSiralama,
    required this.yeniSiralama,
  });

  @override
  State<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage> {
  // --- 1.1. Alt Başlık: Değişkenler ---
  List<String> _engellenenKullanicilar = [];

  // --- 1.2. Alt Başlık: Başlangıç (Init) Ayarları ---
  @override
  void initState() {
    super.initState();
    _engellenenleriYukle();
  }

  Future<void> _engellenenleriYukle() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _engellenenKullanicilar = prefs.getStringList('engellenen_kisiler') ?? [];
    });
  }
// ---------------- BÖLÜM 1 SONU ----------------


// ============================================================================
// BÖLÜM 2: ŞİKAYET VE ENGELLEME
// ============================================================================


  void _sikayetEtDialogGoster(BuildContext context, String sikayetEdilenKullanici) {

    showDialog(
      context: context,
      builder: (dialogContext) {
        final l10n = AppLocalizations.of(dialogContext)!;
        return AlertDialog(
          backgroundColor: Colors.white, // 🚀 AÇIK TEMA UYUMU
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              const Icon(Icons.report_problem, color: Colors.redAccent),
              const SizedBox(width: 10),
              Flexible(child: Text(l10n.reportPlayerTitle, style: const TextStyle(color: Colors.redAccent, fontSize: 18, fontWeight: FontWeight.bold))),
            ],
          ),
          content: Text(l10n.reportPlayerDescription(sikayetEdilenKullanici), style: const TextStyle(fontSize: 14, color: Colors.black87)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(l10n.cancelButton, style: const TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
              onPressed: () async {
                Navigator.pop(dialogContext);

                final prefs = await SharedPreferences.getInstance();
                _engellenenKullanicilar.add(sikayetEdilenKullanici);
                await prefs.setStringList('engellenen_kisiler', _engellenenKullanicilar);

                setState(() {});

                try {
                  await FirebaseFirestore.instance.collection('sikayetler').add({
                    'sikayetEden': widget.oyuncuAdi,
                    'sikayetEdilen': sikayetEdilenKullanici,
                    'tarih': FieldValue.serverTimestamp(),
                    'durum': 'İncelenecek',
                    'sebep': 'Kullanıcı Tarafından Bildirildi (UGC Kural İhlali)'
                  });

                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(l10n.reportPlayerSuccess),
                        backgroundColor: Colors.green.shade700,
                        duration: const Duration(seconds: 4),
                      ),
                    );
                  }
                } catch (e) {
                  debugPrint("Şikayet kaydedilemedi: $e");
                }
              },
              child: Text(l10n.reportPlayerBlock, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }
// ---------------- BÖLÜM 2 SONU ----------------


// ============================================================================
// BÖLÜM 3: EKRAN ÇİZİMİ (BUILD) VE MATEMATİKSEL HESAPLAMALAR
// ============================================================================
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final sWidth = MediaQuery.of(context).size.width;


    List<MapEntry<String, int>> siraliSkorlar = widget.tumMacSkorlari.entries
        .where((entry) => !_engellenenKullanicilar.contains(entry.key))
        .toList();

    siraliSkorlar.sort((a, b) => b.value.compareTo(a.value));

    int enYuksekSkor = siraliSkorlar.isNotEmpty ? siraliSkorlar.first.value : 0;
    bool kazandi = (widget.tumMacSkorlari[widget.oyuncuAdi] == enYuksekSkor && enYuksekSkor > 0);
    bool berabere = kazandi && siraliSkorlar.where((e) => e.value == enYuksekSkor).length > 1;
    int siralamaFarki = widget.eskiSiralama - widget.yeniSiralama;

// ============================================================================
// BÖLÜM 4: MODERN AÇIK TEMA (LAVANTA) UI TASARIMI
// ============================================================================
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFFFAF9FF), // 🚀 AÇIK LAVANTA ZEMİN EKLENDİ

      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 15.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [

              // --- 4.1. Alt Başlık: Dinamik 3D Sonuç İkonu ve Başlığı ---
              Column(
                children: [
                  const SizedBox(height: 10),

                  // 🚀 YENİ: ÖZEL TASARIM SONUÇ GRAFİKLERİNİZ
                  Image.asset(
                    kazandi && !berabere
                        ? 'assets/sonuc_kazandin.webp'
                        : (berabere ? 'assets/sonuc_berabere.webp' : 'assets/sonuc_kaybettin.webp'),
                    height: 130, // 🚀 Grafiklerinizin ekrandaki büyüklüğünü bu rakamı değiştirerek ayarlayabilirsiniz
                    fit: BoxFit.contain,
                  ),

                  const SizedBox(height: 15),
                  Text(
                    kazandi && !berabere ? l10n.matchWinnerTitle : (berabere ? l10n.matchTieTitle : l10n.matchLoserTitle),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                      color: kazandi && !berabere ? Colors.amber.shade700 : (berabere ? Colors.orange.shade700 : Colors.redAccent),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
// BÖLÜM 5: SIRALAMA PANELİ (3D Gradient Kartlar)
// ============================================================================
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white, // 🚀 PANEL RENGİ BEYAZ
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(color: Colors.purple.withOpacity(0.08), blurRadius: 15, offset: const Offset(0, 5)),
                  ],
                  border: Border.all(color: Colors.purple.shade100, width: 2),
                ),
                child: Column(
                  children: [
                    Text(
                        l10n.matchRankingTitle,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF310062), // 🚀 KOYU MOR
                          fontSize: 18,
                          letterSpacing: 1.5,
                        )
                    ),
                    const SizedBox(height: 15),

                    // --- 5.1. Alt Başlık: Oyuncuları Çizdirme ---
                    ...siraliSkorlar.asMap().entries.map((entry) {
                      int index = entry.key;
                      String isim = entry.value.key;
                      int skor = entry.value.value;
                      bool benMiyim = isim == widget.oyuncuAdi;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                        decoration: BoxDecoration(
                          gradient: benMiyim ? const LinearGradient(colors: [Color(0xFF9C27B0), Color(0xFFE040FB)]) : null,
                          color: benMiyim ? null : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: benMiyim ? Colors.transparent : Colors.purple.shade100,
                              width: benMiyim ? 0 : 1.5),
                          boxShadow: benMiyim
                              ? [BoxShadow(color: Colors.purple.withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 4))]
                              : [BoxShadow(color: Colors.purple.shade50, blurRadius: 4, offset: const Offset(0, 2))],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: index == 0
                                    ? Colors.amber
                                    : (index == 1
                                    ? Colors.grey.shade400
                                    : (index == 2
                                    ? Colors.orange.shade300
                                    : Colors.grey.shade300)),
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2),
                                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                "${index + 1}",
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 16),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: Text(
                                benMiyim ? "$isim ${l10n.youLabel}" : isim,
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: benMiyim ? Colors.white : Colors.black87, // 🚀 İSİMLER DURUMA GÖRE
                                  fontSize: 16,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (!benMiyim)
                              IconButton(
                                icon: const Icon(Icons.report_problem_rounded, color: Colors.redAccent, size: 22),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                tooltip: l10n.reportPlayerTooltip,
                                onPressed: () => _sikayetEtDialogGoster(context, isim),
                              ),
                            if (!benMiyim) const SizedBox(width: 8),
                            Flexible(
                              flex: 3,
                              child: Text(
                                l10n.scoreWithPoints(skor),
                                textAlign: TextAlign.end,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: benMiyim ? Colors.white : Colors.purple,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ],
                ),
              ),
              const SizedBox(height: 20),

// ============================================================================
// BÖLÜM 6: İSTATİSTİK PANELİ (Modern Kart)
// ============================================================================
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(color: Colors.purple.withOpacity(0.08), blurRadius: 15, offset: const Offset(0, 5)),
                  ],
                  border: Border.all(color: Colors.purple.shade100, width: 2),
                ),
                child: Column(
                  children: [
                    Text(
                        l10n.overallStatsTitle,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF310062),
                          fontSize: 16,
                          letterSpacing: 1.5,
                        )
                    ),
                    const SizedBox(height: 20),

                    // --- 6.1. Alt Başlık: Genel Puan ---
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      runSpacing: 4,
                      spacing: 8,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.stars_rounded, color: Colors.amber, size: 26),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(l10n.overallScoreLabel,
                                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: Colors.black87)),
                            ),
                          ],
                        ),
                        Wrap(
                          spacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(l10n.scoreWithPoints(widget.yeniGenelPuan),
                                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.purple)),
                            Text(
                              (widget.yeniGenelPuan - widget.eskiGenelPuan) >= 0
                                  ? "(+${widget.yeniGenelPuan - widget.eskiGenelPuan})"
                                  : "(${widget.yeniGenelPuan - widget.eskiGenelPuan})",
                              style: TextStyle(
                                color: (widget.yeniGenelPuan - widget.eskiGenelPuan) >= 0 ? Colors.green : Colors.red,
                                fontWeight: FontWeight.w900,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(height: 1, color: Colors.black12, thickness: 1),
                    ),

                    // --- 6.2. Alt Başlık: Sıralama ---
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.leaderboard_rounded, color: Colors.purpleAccent, size: 26),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(l10n.rankingLabel,
                                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: Colors.black87)),
                            ),
                          ],
                        ),
                        Wrap(
                          spacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text("#${widget.yeniSiralama}",
                                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.purple)),
                            if (siralamaFarki > 0)
                              Text(l10n.wentUpLabel(siralamaFarki),
                                  style: const TextStyle(color: Colors.green, fontWeight: FontWeight.w900, fontSize: 14))
                            else if (siralamaFarki < 0)
                              Text(l10n.wentDownLabel(siralamaFarki.abs()),
                                  style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w900, fontSize: 14))
                            else
                              Text(l10n.noChangeLabel,
                                  style: const TextStyle(color: Colors.black54, fontWeight: FontWeight.w900, fontSize: 14)),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 25),

// ============================================================================
// BÖLÜM 7: ANA SAYFAYA DÖN BUTONU VE REKLAM ALANI
// ============================================================================
              // 🚀 YENİ: 3D GRADIENT ANA SAYFAYA DÖN BUTONU
              Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF9C27B0), Color(0xFFE91E63)]), // Mor'dan Pembeye Şık Geçiş
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(color: Colors.pinkAccent.withOpacity(0.4), blurRadius: 10, offset: const Offset(0, 4)),
                  ],
                ),
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    minimumSize: Size(sWidth * 0.90, 55),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  icon: const Icon(Icons.home_rounded, size: 26, color: Colors.white),
                  label: Text(l10n.returnToHomeButton, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 0.5)),
                  onPressed: () async {
                    if (!await waitForAdBreak(context) || !context.mounted) return;
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  },
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),

      // --- 7.1. Alt Başlık: Alt Banner Reklam ---
      bottomNavigationBar: const SafeArea(
        child: BottomBannerAdWidget(),
      ),
    );
  }
}
// ============================================================================
// SAYFA SONU
// ============================================================================
