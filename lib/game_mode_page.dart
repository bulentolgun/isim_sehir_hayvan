
import 'package:flutter/material.dart';
import 'l10n/app_localizations.dart';
import 'lobby_page.dart';
import 'ad_service.dart';
import 'services/play_time_ad_gate.dart';


// ============================================================================
// BÖLÜM 1: KÜTÜPHANELER VE SINIF TANIMI
// ============================================================================

class GameModePage extends StatelessWidget {
  final String oyuncuAdi;
  final int yuzIndex;
  final int aksesuarIndex;
  final int renkIndex;

  const GameModePage({
    super.key,
    required this.oyuncuAdi,
    required this.yuzIndex,
    required this.aksesuarIndex,
    required this.renkIndex,
  });

  // ==========================================================================
  // BÖLÜM 2: EKRAN ÇİZİMİ, DİL KONTROLÜ VE RESPONSIVE TASARIM
  // ==========================================================================

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    final String mevcutOyuncu = oyuncuAdi.isEmpty
        ? l10n.defaultPlayerName
        : oyuncuAdi;

    final ekran = MediaQuery.sizeOf(context);
    final double sWidth = ekran.width;

    // Telefon tasarımını koru.
    // Tablet ve masaüstünde görsellerin aşırı büyümesini önle.
    final double icerikGenisligi =
    sWidth < 600 ? sWidth * 0.85 : 720.0;

    final double geriButonuGenisligi =
        icerikGenisligi * (0.70 / 0.85);

    // Cihaz diline uygun görseller.
    String dil = Localizations.localeOf(context).languageCode;

    if (!['tr', 'en', 'de', 'es'].contains(dil)) {
      dil = 'tr';
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFFFAF9FF),

      // ======================================================================
      // BÖLÜM 3: KAYDIRILABİLİR SAYFA
      // ======================================================================

      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const SizedBox(height: 5),

                      // Oyun modu başlığı
                      Image.asset(
                        'assets/baslik_mod_$dil.webp',
                        semanticLabel: l10n.chooseGameMode,
                        width: icerikGenisligi,
                        fit: BoxFit.contain,
                      ),

                      const SizedBox(height: 5),

                      Text(
                        '${l10n.welcomePlayer} $mevcutOyuncu!\n'
                            '${l10n.howToPlay}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.black87,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),

                      const SizedBox(height: 5),

                      // ======================================================
                      // BÖLÜM 4: ARKADAŞLARINLA OYNA
                      // ======================================================

                      _OzelOyunButonu(
                        imagePath: 'assets/btn_arkadas_$dil.webp',
                        label: l10n.playWithFriends,
                        width: icerikGenisligi,
                        onTap: () {
                          pushAfterAdBreak(
                            context,
                            MaterialPageRoute(
                              builder: (context) => LobbyPage(
                                oyuncuAdi: mevcutOyuncu,
                                yuzIndex: yuzIndex,
                                aksesuarIndex: aksesuarIndex,
                                renkIndex: renkIndex,
                                isFriendMode: true,
                              ),
                            ),
                          );
                        },
                      ),

                      // ======================================================
                      // BÖLÜM 5: RAKİP BUL
                      // ======================================================

                      _OzelOyunButonu(
                        imagePath: 'assets/btn_rakip_$dil.webp',
                        label: l10n.findOpponent,
                        width: icerikGenisligi,
                        onTap: () {
                          pushAfterAdBreak(
                            context,
                            MaterialPageRoute(
                              builder: (context) => LobbyPage(
                                oyuncuAdi: mevcutOyuncu,
                                yuzIndex: yuzIndex,
                                aksesuarIndex: aksesuarIndex,
                                renkIndex: renkIndex,
                                isFriendMode: false,
                              ),
                            ),
                          );
                        },
                      ),



                      // ======================================================
                      // BÖLÜM 6: GERİ DÖN BUTONU
                      // ======================================================

                      _OzelOyunButonu(
                        imagePath: 'assets/btn_geri_$dil.webp',
                        label: l10n.goBackButton,
                        width: geriButonuGenisligi,
                        onTap: () {
                          Navigator.pop(context);
                        },
                      ),

                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),

      // ======================================================================
      // BÖLÜM 7: ALT BANNER REKLAM ALANI
      // ======================================================================

      bottomNavigationBar: const SafeArea(
        child: BottomBannerAdWidget(),
      ),
    );
  }
}

// ============================================================================
// BÖLÜM 8: ANİMASYONLU PHOTOSHOP BUTONU
// ============================================================================

class _OzelOyunButonu extends StatefulWidget {
  final String imagePath;
  final String label;
  final double width;
  final VoidCallback onTap;

  const _OzelOyunButonu({
    required this.imagePath,
    required this.label,
    required this.width,
    required this.onTap,
  });

  @override
  State<_OzelOyunButonu> createState() =>
      _OzelOyunButonuState();
}

class _OzelOyunButonuState extends State<_OzelOyunButonu> {
  bool _basildiMi = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        setState(() => _basildiMi = true);
      },
      onTapUp: (_) {
        setState(() => _basildiMi = false);
        widget.onTap();
      },
      onTapCancel: () {
        setState(() => _basildiMi = false);
      },
      child: AnimatedScale(
        scale: _basildiMi ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeInOut,
        child: Image.asset(
          widget.imagePath,
          semanticLabel: widget.label,
          width: widget.width,
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}

// ============================================================================
// SAYFA SONU
// ============================================================================
