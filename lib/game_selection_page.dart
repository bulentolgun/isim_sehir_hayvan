import 'package:flutter/material.dart';
import 'crystal_flow/crystal_flow_page.dart';
import 'crystal_flow/crystal_flow_strings.dart';
import 'dx_ball/dx_ball_page.dart';
import 'dx_ball/dx_ball_strings.dart';
import 'game_mode_page.dart';
import 'hangman/hangman_menu_page.dart';
import 'kelime_avi/kelime_avi_menu_page.dart';
import 'kelime_avi/kelime_avi_strings.dart';
import 'kelime_islem/kelime_islem_menu_page.dart';
import 'l10n/app_localizations.dart';
import 'wordle/wordle_menu_page.dart';
import 'harf_al/harf_al_menu_page.dart';
import 'son_harf/son_harf_menu_page.dart';
import 'screens/tabu_oyunu.dart';
import 'services/play_time_ad_gate.dart';
import 'widgets/app_language_menu.dart';

// ============================================================================
// BÖLÜM 1: OYUN SEÇİMİ EKRANI - ANA SINIF
// ============================================================================

class GameSelectionPage extends StatefulWidget {
  final String oyuncuAdi;
  final int yuzIndex;
  final int aksesuarIndex;
  final int renkIndex;

  const GameSelectionPage({
    super.key,
    required this.oyuncuAdi,
    required this.yuzIndex,
    required this.aksesuarIndex,
    required this.renkIndex,
  });

  @override
  State<GameSelectionPage> createState() => _GameSelectionPageState();
}

class _GameSelectionPageState extends State<GameSelectionPage> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  // --------------------------------------------------------------------------
  // ALT BÖLÜM 1.2: OYUNLARA GEÇİŞ
  // --------------------------------------------------------------------------

  void _isimSehirAc(BuildContext context) {
    pushAfterAdBreak(
      context,
      MaterialPageRoute(
        builder: (_) => GameModePage(
          oyuncuAdi: widget.oyuncuAdi,
          yuzIndex: widget.yuzIndex,
          aksesuarIndex: widget.aksesuarIndex,
          renkIndex: widget.renkIndex,
        ),
      ),
    );
  }

  void _adamAsmacaAc(BuildContext context) {
    pushAfterAdBreak(
      context,
      MaterialPageRoute(
        builder: (_) => HangmanMenuPage(
          oyuncuAdi: widget.oyuncuAdi,
          yuzIndex: widget.yuzIndex,
          aksesuarIndex: widget.aksesuarIndex,
          renkIndex: widget.renkIndex,
        ),
      ),
    );
  }

  void _kelimeIslemAc(BuildContext context) {
    pushAfterAdBreak(
      context,
      MaterialPageRoute(
        builder: (_) => KelimeIslemMenuPage(
          oyuncuAdi: widget.oyuncuAdi,
          yuzIndex: widget.yuzIndex,
          aksesuarIndex: widget.aksesuarIndex,
          renkIndex: widget.renkIndex,
        ),
      ),
    );
  }

  void _wordleAc(BuildContext context) {
    pushAfterAdBreak(
      context,
      MaterialPageRoute(
        builder: (_) => WordleMenuPage(
          oyuncuAdi: widget.oyuncuAdi,
          yuzIndex: widget.yuzIndex,
          aksesuarIndex: widget.aksesuarIndex,
          renkIndex: widget.renkIndex,
        ),
      ),
    );
  }

  void _harfAlAc(BuildContext context) {
    pushAfterAdBreak(
      context,
      MaterialPageRoute(
        builder: (_) => HarfAlMenuPage(
          oyuncuAdi: widget.oyuncuAdi,
          yuzIndex: widget.yuzIndex,
          aksesuarIndex: widget.aksesuarIndex,
          renkIndex: widget.renkIndex,
        ),
      ),
    );
  }

  void _sonHarfAc(BuildContext context) {
    pushAfterAdBreak(
      context,
      MaterialPageRoute(
        builder: (_) => SonHarfMenuPage(
          oyuncuAdi: widget.oyuncuAdi,
          yuzIndex: widget.yuzIndex,
          aksesuarIndex: widget.aksesuarIndex,
          renkIndex: widget.renkIndex,
        ),
      ),
    );
  }

  void _tabuAc(BuildContext context) {
    pushAfterAdBreak(
      context,
      MaterialPageRoute(
        builder: (_) => const TabuOyunuEkrani(),
      ),
    );
  }

  void _kelimeAviAc(BuildContext context) {
    pushAfterAdBreak(
      context,
      MaterialPageRoute(
        builder: (_) => KelimeAviMenuPage(
          oyuncuAdi: widget.oyuncuAdi,
          yuzIndex: widget.yuzIndex,
          aksesuarIndex: widget.aksesuarIndex,
          renkIndex: widget.renkIndex,
        ),
      ),
    );
  }

  // ==========================================================================
  // BÖLÜM 2: ANA SAYFA TASARIMI
  // ==========================================================================

  @override
  Widget build(BuildContext context) {
    final dil = Localizations.localeOf(context).languageCode;

    final l10n = AppLocalizations.of(context) ??
        lookupAppLocalizations(Locale(dil));
    final baslik = l10n.gameSelectionTitle;
    final aciklama = l10n.gameSelectionPrompt;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F3FF),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final genisEkran = constraints.maxWidth >= 900;
          final yatayBosluk = genisEkran ? 36.0 : 14.0;

          final kartlar = [
            _isimSehirKarti(context, l10n, genisEkran),
            _adamAsmacaKarti(context, l10n, genisEkran),
            _kelimeIslemKarti(context, l10n, genisEkran),
            _kristalAkisiKarti(context, l10n, genisEkran),
            _wordleKarti(context, l10n, genisEkran),
            _harfAlKarti(context, l10n, genisEkran),
            _sonHarfKarti(context, l10n, genisEkran),
            _tabuKarti(context, l10n, genisEkran),
            _kelimeAviKarti(context, l10n, genisEkran),
            _tuglaKiriciKarti(context, l10n, genisEkran),
          ];

          return Stack(
            children: [
              // --------------------------------------------------------------
              // ALT BÖLÜM 2.1: ARKA PLAN
              // --------------------------------------------------------------
              const Positioned.fill(
                child: _OyunArkaPlani(),
              ),

              // --------------------------------------------------------------
              // ALT BÖLÜM 2.2: SAYFA İÇERİĞİ
              // --------------------------------------------------------------
              SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        yatayBosluk,
                        genisEkran ? 12 : 6,
                        yatayBosluk,
                        genisEkran ? 8 : 4,
                      ),
                      child: Row(
                        children: [
                          _YuvarlakButon(
                            icon: Icons.arrow_back_rounded,
                            boyut: genisEkran ? 50 : 40,
                            onTap: () => Navigator.maybePop(context),
                          ),
                          if (!genisEkran) ...[
                            const SizedBox(width: 12),
                            Expanded(
                              child: _KompaktMobilBaslik(
                                baslik: baslik,
                                aciklama: aciklama,
                                logoAsset: 'assets/logo_game_zone.webp',
                              ),
                            ),
                          ] else ...[
                            const Spacer(),
                            const _UstEtiket(),
                          ],
                          const AppLanguageMenu(),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Scrollbar(
                        controller: _scrollController,
                        thumbVisibility: true,
                        trackVisibility: true,
                        thickness: 8,
                        radius: const Radius.circular(8),
                        child: SingleChildScrollView(
                          controller: _scrollController,
                          padding: EdgeInsets.fromLTRB(
                            yatayBosluk,
                            genisEkran ? 10 : 8,
                            yatayBosluk,
                            genisEkran ? 32 : 18,
                          ),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                maxWidth: 1150,
                              ),
                              child: Column(
                                children: [
                                  // ------------------------------------------
                                  // ALT BÖLÜM 2.3: GENİŞ EKRAN BAŞLIĞI
                                  // ------------------------------------------
                                  if (genisEkran) ...[
                                    _OyunBasligi(
                                      baslik: baslik,
                                      aciklama: aciklama,
                                      logoAsset: 'assets/logo_game_zone.webp',
                                    ),
                                    const SizedBox(height: 30),
                                  ],

                                  // ------------------------------------------
                                  // ALT BÖLÜM 2.4: OYUN KARTLARI
                                  // ------------------------------------------
                                  if (genisEkran)
                                    Wrap(
                                      spacing: 18,
                                      runSpacing: 18,
                                      alignment: WrapAlignment.center,
                                      children: kartlar
                                          .map((k) =>
                                          SizedBox(width: 360, child: k))
                                          .toList(),
                                    )
                                  else
                                    Column(
                                      children: [
                                        for (int i = 0;
                                        i < kartlar.length;
                                        i++) ...[
                                          kartlar[i],
                                          if (i != kartlar.length - 1)
                                            const SizedBox(height: 10),
                                        ],
                                      ],
                                    ),

                                  if (genisEkran) ...[
                                    const SizedBox(height: 28),
                                    const _AltDekorasyon(),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ==========================================================================
  // BÖLÜM 3: OYUN KARTLARININ OLUŞTURULMASI
  // ==========================================================================

  // --------------------------------------------------------------------------
  // ALT BÖLÜM 3.1: İSİM ŞEHİR HAYVAN
  // --------------------------------------------------------------------------
  Widget _isimSehirKarti(BuildContext context, AppLocalizations l10n, bool genisEkran) {
    return _OyunKarti(
      icon: Icons.pets_rounded,
      logoAsset: 'assets/logo_isim_sehir.webp',
      baslik: l10n.gameTitle,
      altBaslik: l10n.categoriesCardDescription,
      butonYazisi: l10n.playGameButton,
      anaRenk: const Color(0xFF8736DB),
      koyuRenk: const Color(0xFF5420A5),
      acikRenk: const Color(0xFFF3E5FF),
      genisEkran: genisEkran,
      onTap: () => _isimSehirAc(context),
    );
  }

  // --------------------------------------------------------------------------
  // ALT BÖLÜM 3.2: ADAM ASMACA
  // --------------------------------------------------------------------------
  Widget _adamAsmacaKarti(BuildContext context, AppLocalizations l10n, bool genisEkran) {
    return _OyunKarti(
      icon: Icons.extension_rounded,
      logoAsset: 'assets/logo_adam_asmaca.webp',
      baslik: l10n.hangmanTitle,
      altBaslik: l10n.hangmanCardDescription,
      butonYazisi: l10n.playGameButton,
      anaRenk: const Color(0xFFFFA726),
      koyuRenk: const Color(0xFFD65B12),
      acikRenk: const Color(0xFFFFF0D9),
      genisEkran: genisEkran,
      onTap: () => _adamAsmacaAc(context),
    );
  }

  // --------------------------------------------------------------------------
  // ALT BÖLÜM 3.3: BİR KELİME BİR İŞLEM
  // --------------------------------------------------------------------------
  Widget _kelimeIslemKarti(BuildContext context, AppLocalizations l10n, bool genisEkran) {
    return _OyunKarti(
      icon: Icons.calculate_rounded,
      logoAsset: 'assets/logo_kelime_islem.webp',
      baslik: l10n.kelimeIslemTitle,
      altBaslik: l10n.kelimeIslemCardSubtitle,
      butonYazisi: l10n.playGameButton,
      anaRenk: const Color(0xFF00A884),
      koyuRenk: const Color(0xFF00695C),
      acikRenk: const Color(0xFFE0F7F1),
      genisEkran: genisEkran,
      onTap: () => _kelimeIslemAc(context),
    );
  }

  // --------------------------------------------------------------------------
  // ALT BÖLÜM 3.4: KELİME BUL (WORDLE)
  // --------------------------------------------------------------------------
  Widget _wordleKarti(BuildContext context, AppLocalizations l10n, bool genisEkran) {
    return _OyunKarti(
      icon: Icons.grid_on_rounded,
      logoAsset: null,
      baslik: l10n.wordleTitle,
      altBaslik: l10n.wordleCardDescription,
      butonYazisi: l10n.playGameButton,
      anaRenk: const Color(0xFF2E7D32),
      koyuRenk: const Color(0xFF1B5E20),
      acikRenk: const Color(0xFFE8F5E9),
      genisEkran: genisEkran,
      onTap: () => _wordleAc(context),
    );
  }

  // --------------------------------------------------------------------------
  // ALT BÖLÜM 3.5: HARF AL
  // --------------------------------------------------------------------------
  Widget _harfAlKarti(BuildContext context, AppLocalizations l10n, bool genisEkran) {
    return _OyunKarti(
      icon: Icons.spellcheck_rounded,
      logoAsset: null,
      baslik: l10n.harfAlTitle,
      altBaslik: l10n.harfAlCardDescription,
      butonYazisi: l10n.playGameButton,
      anaRenk: const Color(0xFF1E88E5),
      koyuRenk: const Color(0xFF0D47A1),
      acikRenk: const Color(0xFFE3F2FD),
      genisEkran: genisEkran,
      onTap: () => _harfAlAc(context),
    );
  }

  // --------------------------------------------------------------------------
  // ALT BÖLÜM 3.6: SON HARF ZİNCİRİ
  // --------------------------------------------------------------------------
  Widget _sonHarfKarti(BuildContext context, AppLocalizations l10n, bool genisEkran) {
    return _OyunKarti(
      icon: Icons.link_rounded,
      logoAsset: null,
      baslik: l10n.sonHarfTitle,
      altBaslik: l10n.sonHarfCardDescription,
      butonYazisi: l10n.playGameButton,
      anaRenk: const Color(0xFFE53935),
      koyuRenk: const Color(0xFFB71C1C),
      acikRenk: const Color(0xFFFFEBEE),
      genisEkran: genisEkran,
      onTap: () => _sonHarfAc(context),
    );
  }

  // --------------------------------------------------------------------------
  // ALT BÖLÜM 3.7: TABU
  // --------------------------------------------------------------------------
  Widget _tabuKarti(BuildContext context, AppLocalizations l10n, bool genisEkran) {
    return _OyunKarti(
      icon: Icons.record_voice_over_rounded,
      logoAsset: null,
      baslik: l10n.tabooTitle,
      altBaslik: l10n.tabooCardDescription,
      butonYazisi: l10n.playGameButton,
      anaRenk: const Color(0xFFD81B60),
      koyuRenk: const Color(0xFF880E4F),
      acikRenk: const Color(0xFFFCE4EC),
      genisEkran: genisEkran,
      onTap: () => _tabuAc(context),
    );
  }

  Widget _kristalAkisiKarti(BuildContext context, AppLocalizations l10n, bool genisEkran) {
    final metin = CrystalStrings(l10n.localeName);
    return _OyunKarti(
      icon: Icons.diamond_rounded,
      baslik: metin.title,
      altBaslik: metin.cardDescription,
      butonYazisi: l10n.playGameButton,
      anaRenk: const Color(0xFF347D8D),
      koyuRenk: const Color(0xFF1A405D),
      acikRenk: const Color(0xFFE2F6F5),
      genisEkran: genisEkran,
      onTap: () => pushAfterAdBreak(
        context,
        MaterialPageRoute(
          builder: (_) => CrystalFlowPage(oyuncuAdi: widget.oyuncuAdi),
        ),
      ),
    );
  }

  // --------------------------------------------------------------------------
  // ALT BÖLÜM 3.8: KELİME AVI 4×4 (9. OYUN)
  // --------------------------------------------------------------------------
  Widget _kelimeAviKarti(BuildContext context, AppLocalizations l10n, bool genisEkran) {
    final metin = KelimeAviStrings.fromCode(l10n.localeName);
    return _OyunKarti(
      icon: Icons.grid_4x4_rounded,
      logoAsset: null,
      baslik: metin.title,
      altBaslik: metin.cardDescription,
      butonYazisi: l10n.playGameButton,
      anaRenk: const Color(0xFF009688),
      koyuRenk: const Color(0xFF005B52),
      acikRenk: const Color(0xFFE0F7F4),
      genisEkran: genisEkran,
      onTap: () => _kelimeAviAc(context),
    );
  }

  // --------------------------------------------------------------------------
  // ALT BÖLÜM 3.9: TUĞLA KIRICI (10. OYUN)
  // --------------------------------------------------------------------------
  Widget _tuglaKiriciKarti(BuildContext context, AppLocalizations l10n, bool genisEkran) {
    final metin = DxBallStrings.fromCode(l10n.localeName);
    return _OyunKarti(
      icon: Icons.view_module_rounded,
      logoAsset: null,
      baslik: metin.title,
      altBaslik: metin.cardDescription,
      butonYazisi: l10n.playGameButton,
      anaRenk: const Color(0xFF0284C7),
      koyuRenk: const Color(0xFF1E3A8A),
      acikRenk: const Color(0xFFE0F2FE),
      genisEkran: genisEkran,
      onTap: () => pushAfterAdBreak(
        context,
        MaterialPageRoute(
          builder: (_) => DxBallPage(oyuncuAdi: widget.oyuncuAdi),
        ),
      ),
    );
  }
}

// ============================================================================
// BÖLÜM 4: ARKA PLAN TASARIMI
// ============================================================================

class _OyunArkaPlani extends StatelessWidget {
  const _OyunArkaPlani();

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: Stack(
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFE9D9FF),
                    Color(0xFFFDF7FF),
                    Color(0xFFE7F5FF),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: -110,
            left: -110,
            child: _DekorDaire(
              boyut: 330,
              renk: const Color(0xFFBCA2FF).withValues(alpha: 0.23),
            ),
          ),
          Positioned(
            top: 40,
            right: -130,
            child: _DekorDaire(
              boyut: 350,
              renk: const Color(0xFFF3B8E9).withValues(alpha: 0.30),
            ),
          ),
          Positioned(
            bottom: -190,
            left: -100,
            child: _DekorDaire(
              boyut: 400,
              renk: const Color(0xFFB4E8C2).withValues(alpha: 0.30),
            ),
          ),
          Positioned(
            bottom: -160,
            right: -100,
            child: _DekorDaire(
              boyut: 360,
              renk: const Color(0xFFC3B6FF).withValues(alpha: 0.23),
            ),
          ),
        ],
      ),
    );
  }
}

class _DekorDaire extends StatelessWidget {
  final double boyut;
  final Color renk;

  const _DekorDaire({
    required this.boyut,
    required this.renk,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: boyut,
      height: boyut,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: renk,
      ),
    );
  }
}

// ============================================================================
// BÖLÜM 5: ÜST KISIM
// ============================================================================

class _YuvarlakButon extends StatelessWidget {
  final IconData icon;
  final double boyut;
  final VoidCallback onTap;

  const _YuvarlakButon({
    required this.icon,
    this.boyut = 44,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 4,
      shadowColor: const Color(0xFF8A52D1).withValues(alpha: 0.18),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: boyut,
          height: boyut,
          child: Icon(
            icon,
            size: boyut * 0.56,
            color: const Color(0xFF6C2DB2),
          ),
        ),
      ),
    );
  }
}

class _UstEtiket extends StatelessWidget {
  const _UstEtiket();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: const Color(0xFFB58CE8).withValues(alpha: 0.30),
        ),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.sports_esports_rounded,
            color: Color(0xFF8736DB),
          ),
          SizedBox(width: 8),
          Text(
            'GAME ZONE',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
              color: Color(0xFF6B30B4),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// BÖLÜM 6: ANA BAŞLIK (MOBİL KOMPAKT + GENİŞ EKRAN)
// ============================================================================

class _KompaktMobilBaslik extends StatelessWidget {
  final String baslik;
  final String aciklama;
  final String logoAsset;

  const _KompaktMobilBaslik({
    required this.baslik,
    required this.aciklama,
    required this.logoAsset,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFB35BFA), Color(0xFF7023C3)],
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.asset(
              logoAsset,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.sports_esports_rounded,
                color: Colors.white,
                size: 26,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                baslik,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF54209B),
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                aciklama,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF63349B),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OyunBasligi extends StatelessWidget {
  final String baslik;
  final String aciklama;
  final String? logoAsset;

  const _OyunBasligi({
    required this.baslik,
    required this.aciklama,
    this.logoAsset,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFB35BFA), Color(0xFF7023C3)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF8736DB).withValues(alpha: 0.25),
                blurRadius: 18,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: logoAsset != null
              ? ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: Image.asset(
              logoAsset!,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.sports_esports_rounded,
                color: Colors.white,
                size: 50,
              ),
            ),
          )
              : const Icon(
            Icons.sports_esports_rounded,
            color: Colors.white,
            size: 50,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          baslik,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.6,
            color: Color(0xFF54209B),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          aciklama,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Color(0xFF63349B),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// BÖLÜM 7: KOMPAKT YATAY OYUN KARTI TASARIMI
// ============================================================================

class _OyunKarti extends StatefulWidget {
  final IconData icon;
  final String? logoAsset;
  final String baslik;
  final String altBaslik;
  final String butonYazisi;
  final Color anaRenk;
  final Color koyuRenk;
  final Color acikRenk;
  final bool genisEkran;
  final VoidCallback onTap;

  const _OyunKarti({
    required this.icon,
    this.logoAsset,
    required this.baslik,
    required this.altBaslik,
    required this.butonYazisi,
    required this.anaRenk,
    required this.koyuRenk,
    required this.acikRenk,
    required this.genisEkran,
    required this.onTap,
  });

  @override
  State<_OyunKarti> createState() => _OyunKartiState();
}

class _OyunKartiState extends State<_OyunKarti> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final double ikonBoyut = widget.genisEkran ? 62 : 52;

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      cursor: SystemMouseCursors.click,
      child: AnimatedScale(
        scale: _hover ? 1.02 : 1,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: widget.onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                horizontal: widget.genisEkran ? 18 : 13,
                vertical: widget.genisEkran ? 16 : 11,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Colors.white,
                    widget.acikRenk,
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: widget.anaRenk.withValues(alpha: _hover ? 0.85 : 0.55),
                  width: _hover ? 2.5 : 1.7,
                ),
                boxShadow: [
                  BoxShadow(
                    color:
                    widget.anaRenk.withValues(alpha: _hover ? 0.22 : 0.12),
                    blurRadius: _hover ? 20 : 10,
                    offset: Offset(0, _hover ? 8 : 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: ikonBoyut,
                    height: ikonBoyut,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [widget.anaRenk, widget.koyuRenk],
                      ),
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [
                        BoxShadow(
                          color: widget.anaRenk.withValues(alpha: 0.24),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: widget.logoAsset != null
                        ? ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: Image.asset(
                        widget.logoAsset!,
                        width: ikonBoyut,
                        height: ikonBoyut,
                        fit: BoxFit.cover,
                        cacheWidth: 160,
                        cacheHeight: 160,
                        errorBuilder: (_, __, ___) => Icon(
                          widget.icon,
                          color: Colors.white,
                          size: ikonBoyut * 0.56,
                        ),
                      ),
                    )
                        : Icon(
                      widget.icon,
                      color: Colors.white,
                      size: ikonBoyut * 0.56,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.baslik,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: widget.genisEkran ? 19 : 16.5,
                            fontWeight: FontWeight.w900,
                            color: widget.koyuRenk,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          widget.altBaslik,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF665C78),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [widget.anaRenk, widget.koyuRenk],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.butonYazisi,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          color: Colors.white,
                          size: 16,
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
    );
  }
}

// ============================================================================
// BÖLÜM 8: ALT DEKORASYON
// ============================================================================

class _AltDekorasyon extends StatelessWidget {
  const _AltDekorasyon();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 22,
      runSpacing: 12,
      children: [
        Icon(Icons.star_rounded, color: Colors.amber.shade400, size: 25),
        const Icon(Icons.sports_esports_rounded,
            color: Color(0xFF9B6AD8), size: 34),
        const Icon(Icons.auto_awesome_rounded,
            color: Color(0xFFE5A846), size: 25),
        const Icon(Icons.menu_book_rounded,
            color: Color(0xFF73B7A0), size: 32),
        Icon(Icons.star_rounded, color: Colors.amber.shade400, size: 25),
      ],
    );
  }
}

// ============================================================================
// BÖLÜM 9: DOSYA SONU
// ============================================================================
