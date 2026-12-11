// ============================================================================
// BÖLÜM 1: KÜTÜPHANELER VE SINIF TANIMLAMASI
// ============================================================================
import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'widgets/online_friend_invite_picker.dart';
import 'widgets/game_ui_text.dart';
import 'l10n/app_localizations.dart';
import 'database_helper.dart';
import 'game_page.dart';
import 'ad_service.dart';
import 'main.dart';
import 'services/global_social_service.dart';
import 'services/multiplayer_rooms.dart';
import 'services/play_time_ad_gate.dart';
import 'services/room_invites.dart';
import 'services/room_presence.dart';

typedef OyuncuBilgiHaritasi = Map<String, dynamic>;

class LobbyPage extends StatefulWidget {
  final String oyuncuAdi;
  final int yuzIndex;
  final int aksesuarIndex;
  final int renkIndex;
  final bool isFriendMode;
  final RoomMembership? initialRoom;

  const LobbyPage({
    super.key,
    required this.oyuncuAdi,
    required this.yuzIndex,
    required this.aksesuarIndex,
    required this.renkIndex,
    this.isFriendMode = false,
    this.initialRoom,
  });

  @override
  State<LobbyPage> createState() => _LobbyPageState();
}

class _LobbyPageState extends State<LobbyPage> {
  bool _eslesmeSuruyor = false;
  bool _odaOlusturuluyor = false;
  late String _mevcutOyuncu;

// ============================================================================
// BÖLÜM 1 SONU
// ============================================================================

// ============================================================================
// BÖLÜM 2: BAŞLANGIÇ (INIT) VE DİNLEYİCİLER
// ============================================================================
  @override
  void initState() {
    super.initState();
    _mevcutOyuncu = widget.oyuncuAdi.isEmpty ? "Misafir" : widget.oyuncuAdi;

    final room = widget.initialRoom;
    if (room != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _canliOdaLobiEkraniGoster(context, _mevcutOyuncu, room.code);
        }
      });
    }

    GlobalSocialService.instance.start(_mevcutOyuncu);
  }

  @override
  void dispose() {
    super.dispose();
  }
// ==========================================================================
// BÖLÜM 2 SONU
// ==========================================================================

// ============================================================================
// BÖLÜM 3: ANA ARAYÜZ İNŞASI (BUILD METODU)
// ============================================================================
  @override
  Widget build(BuildContext mainContext) {
    final l10n = AppLocalizations.of(mainContext)!;
    final double sWidth = MediaQuery.of(mainContext).size.width;

    String dil = Localizations.localeOf(mainContext).languageCode;
    if (!['tr', 'en', 'de', 'es'].contains(dil)) dil = 'tr';

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFFFAF9FF),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFE91E63), Color(0xFF9C27B0), Color(0xFF651FFF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Colors.white, width: 2.5),
          boxShadow: [
            BoxShadow(
                color: Colors.pinkAccent.withValues(alpha: 0.5),
                blurRadius: 12,
                offset: const Offset(0, 4)),
            BoxShadow(
                color: Colors.deepPurpleAccent.withValues(alpha: 0.5),
                blurRadius: 12,
                offset: const Offset(0, 4)),
          ],
        ),
        child: FloatingActionButton.extended(
          onPressed: () => _arkadasPaneliniAc(mainContext),
          backgroundColor: Colors.transparent,
          elevation: 0,
          icon: const Icon(Icons.people_alt_rounded,
              color: Colors.white, size: 24),
          label: Text(l10n.friendsButton,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                  letterSpacing: 0.5)),
        ),
      ),
      body: SizedBox(
        width: double.infinity,
        height: double.infinity,
        child: SafeArea(
          bottom: false,
          child: Stack(
            children: [
              Positioned(
                top: 12,
                left: 16,
                child: FutureBuilder<OyuncuBilgiHaritasi>(
                  future: _oyuncuBilgileriniGetir(_mevcutOyuncu),
                  builder: (context, snapshot) {
                    int puan = snapshot.data?['puan'] ?? 0;
                    int siralama = snapshot.data?['siralama'] ?? 1000;
                    int toplamYarismaci =
                        snapshot.data?['toplamYarismaci'] ?? 1000;
                    if (siralama > toplamYarismaci) {
                      toplamYarismaci = siralama;
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("${l10n.scoreText}: $puan",
                            style: const TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.w900,
                                fontSize: 15)),
                        const SizedBox(height: 2),
                        Text("${l10n.rankText}: $siralama/$toplamYarismaci",
                            style: const TextStyle(
                                color: Colors.black87,
                                fontWeight: FontWeight.bold,
                                fontSize: 13)),
                      ],
                    );
                  },
                ),
              ),
              SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                    horizontal: 20.0, vertical: 10.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const SizedBox(height: 10),
                    if (widget.isFriendMode) ...[
                      Image.asset('assets/baslik_arkadas_$dil.webp',
                          semanticLabel: l10n.friendRoomTitle,
                          width: sWidth * 0.90),
                      const SizedBox(height: 6),
                      Text(l10n.friendRoomSubtitle(_mevcutOyuncu),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Colors.black87,
                              fontSize: 14,
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 20),
                      _OzelOyunButonu(
                        imagePath: 'assets/btn_oda_olustur_$dil.webp',
                        label: l10n.createRoomButton,
                        width: sWidth * 0.90,
                        onTap: () =>
                            _canliOdaOlustur(mainContext, _mevcutOyuncu),
                      ),
                      const SizedBox(height: 10),
                      _OzelOyunButonu(
                        imagePath: 'assets/btn_kod_katil_$dil.webp',
                        label: l10n.joinWithCodeButton,
                        width: sWidth * 0.90,
                        onTap: () =>
                            _odaKoduGirDiyalogu(mainContext, _mevcutOyuncu),
                      ),
                    ] else ...[
                      Image.asset('assets/baslik_turnuva_$dil.webp',
                          semanticLabel: l10n.tournamentRoundsTitle,
                          width: sWidth * 0.90),
                      Text(l10n.tournamentRoundsSubtitle(_mevcutOyuncu),
                          textAlign: TextAlign.center),
                      const SizedBox(height: 15),
                      _OzelOyunButonu(
                          imagePath: 'assets/btn_1tur_$dil.webp',
                          label: l10n.quickMatch,
                          width: sWidth * 0.90,
                          onTap: () => _eslesmeVeBaslat(mainContext, 1)),
                      _OzelOyunButonu(
                          imagePath: 'assets/btn_3tur_$dil.webp',
                          label: l10n.standardLeague,
                          width: sWidth * 0.90,
                          onTap: () => _eslesmeVeBaslat(mainContext, 3)),
                      _OzelOyunButonu(
                          imagePath: 'assets/btn_5tur_$dil.webp',
                          label: l10n.marathonGiants,
                          width: sWidth * 0.90,
                          onTap: () => _eslesmeVeBaslat(mainContext, 5)),
                    ],
                    const SizedBox(height: 15),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.pop(mainContext),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.black, width: 1.5),
                        minimumSize: const Size(double.infinity, 45),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15)),
                      ),
                      icon: const Icon(Icons.arrow_back,
                          color: Colors.black, size: 20),
                      label: Text(l10n.goBackButton,
                          style: const TextStyle(
                              color: Colors.black,
                              fontSize: 15,
                              fontWeight: FontWeight.bold)),
                    ),
                    if (!kIsWeb) ...[
                      const SizedBox(height: 15),
                      Container(
                        width: 300,
                        height: 250,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.white24)),
                        child: const ClipRRect(
                            borderRadius: BorderRadius.all(Radius.circular(16)),
                            child: MediumRectangleAdWidget()),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
// ============================================================================
// BÖLÜM 3 SONU
// ============================================================================

// ============================================================================
// BÖLÜM 4: ARKADAŞLAR PENCERESİ (SEKMELİ YAPI)
// ============================================================================
  Future<void> _arkadasPaneliniAc(BuildContext mainContext) async {
    final l10n = AppLocalizations.of(mainContext)!;

    final davetliler = await showModalBottomSheet<List<String>>(
      context: mainContext,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          height: MediaQuery.of(sheetContext).size.height * 0.85,
          decoration: BoxDecoration(
            color: const Color(0xFFFAF9FF),
            borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(35), topRight: Radius.circular(35)),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 20,
                  offset: const Offset(0, -5))
            ],
            border: Border.all(color: Colors.purple.shade100, width: 2),
          ),
          child: DefaultTabController(
            length: 3,
            initialIndex: 0,
            child: Column(
              children: [
                const SizedBox(height: 12),
                Container(
                    width: 60,
                    height: 6,
                    decoration: BoxDecoration(
                        gradient: const LinearGradient(
                            colors: [Color(0xFFE91E63), Color(0xFF9C27B0)]),
                        borderRadius: BorderRadius.circular(10))),
                const SizedBox(height: 10),
                TabBar(
                  indicatorColor: Colors.purple,
                  indicatorWeight: 4,
                  labelColor: const Color(0xFF310062),
                  unselectedLabelColor: Colors.grey.shade400,
                  labelStyle: const TextStyle(
                      fontWeight: FontWeight.w900, fontSize: 13),
                  tabs: [
                    Tab(
                        icon: const Icon(Icons.people_alt_rounded),
                        text: l10n.tabMyList),
                    Tab(
                        icon: const Icon(Icons.person_add_alt_1_rounded),
                        text: l10n.tabRequests),
                    Tab(
                        icon: const Icon(Icons.search_rounded),
                        text: l10n.tabSearch),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      OnlineFriendInvitePicker(
                        player: _mevcutOyuncu,
                        accent: Colors.purple,
                        onInvite: (recipients) => Navigator.pop(sheetContext, recipients),
                      ),
                      _IsteklerSekmesi(mevcutOyuncu: _mevcutOyuncu),
                      _KullaniciAraSekmesi(mevcutOyuncu: _mevcutOyuncu),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (!mainContext.mounted || davetliler == null) return;
    await _canliOdaOlustur(mainContext, _mevcutOyuncu, davetliler: davetliler);
  }

// ============================================================================
// BÖLÜM 4 SONU
// ============================================================================

// ============================================================================
// BÖLÜM 5: OYUN LOBİSİ VE VERİTABANI İŞLEMLERİ (MANTIK)
// ============================================================================
  Future<OyuncuBilgiHaritasi> _oyuncuBilgileriniGetir(String oyuncuAdi) async {
    int dbSkor = await DatabaseHelper.instance.getOyuncuSkor(oyuncuAdi: oyuncuAdi);
    Map<String, int> hizliVeri = await DatabaseHelper.instance
        .getHizliSiralamaVeToplamOyuncu(dbSkor);
    return {
      'puan': dbSkor,
      'siralama': hizliVeri['sira'] ?? 1000,
      'toplamYarismaci': hizliVeri['toplam'] ?? 1000
    };
  }

  List<String> _getAlfabe(String lang) {
    if (lang == 'en') {
      return ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M", "N", "O", "P", "Q", "R", "S", "T", "U", "V", "W", "X", "Y", "Z"];
    }
    if (lang == 'de') {
      return ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M", "N", "O", "P", "Q", "R", "S", "T", "U", "V", "W", "X", "Y", "Z", "Ä", "Ö", "Ü"];
    }
    if (lang == 'es') {
      return ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M", "N", "O", "P", "Q", "R", "S", "T", "U", "V", "W", "X", "Y", "Z", "Ñ"];
    }
    return ["A", "B", "C", "Ç", "D", "E", "F", "G", "H", "I", "İ", "J", "K", "L", "M", "N", "O", "Ö", "P", "R", "S", "Ş", "T", "U", "Ü", "V", "Y", "Z"];
  }

// ============================================================================
// ALT BÖLÜM 5.1: HIZLANDIRILMIŞ ODA OLUŞTURMA VE ANLIK YÜKLEME GÖSTERGESİ
// ============================================================================

  Future<void> _canliOdaOlustur(
    BuildContext mainContext,
    String mevcutOyuncu, {
    List<String> davetliler = const [],
  }) async {
    // Çift tıklama kilidi
    if (_odaOlusturuluyor) return;
    _odaOlusturuluyor = true;

    // Basıldığı salisede açılan yükleniyor kutusu
    showDialog(
      context: mainContext,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: Colors.purple.withValues(alpha: 0.25),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(
                    color: Color(0xFF8736DB),
                    strokeWidth: 3.2,
                  ),
                ),
                const SizedBox(width: 16),
                Text(
                  GameUiText.of(mainContext).language.text(
                    'Oda hazırlanıyor…', 'Preparing the room…',
                    'Der Raum wird vorbereitet …', 'Preparando la sala…',
                  ),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF310062),
                    decoration: TextDecoration.none,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      final kod = await MultiplayerRooms.create(
        host: mevcutOyuncu,
        gameType: isimSehirGame,
        language: appLocale.value.languageCode,
        invitees: davetliler,
      );
      if (mainContext.mounted) {
        Navigator.of(mainContext, rootNavigator: true).pop();
        if (davetliler.isNotEmpty) {
          ScaffoldMessenger.of(mainContext).showSnackBar(SnackBar(
            content: Text(GameUiText.of(mainContext).language.text(
              '${davetliler.length} arkadaşına davet gönderildi.',
              'Invitations sent to ${davetliler.length} friends.',
              'Einladungen an ${davetliler.length} Freunde gesendet.',
              'Se enviaron invitaciones a ${davetliler.length} amigos.',
            )),
            backgroundColor: Colors.green,
          ));
        }
        _canliOdaLobiEkraniGoster(mainContext, mevcutOyuncu, kod);
      }
    } catch (e) {
      if (mainContext.mounted) {
        Navigator.of(mainContext, rootNavigator: true).pop();
        ScaffoldMessenger.of(mainContext).showSnackBar(
          SnackBar(content: Text(e is RoomException ? e.message : GameUiText.of(mainContext).createRoomFailed)),
        );
      }
    } finally {
      _odaOlusturuluyor = false;
    }
  }
// ============================================================================
// ALT BÖLÜM 5.1 SONU
// ============================================================================

// ============================================================================
// ALT BÖLÜM 5.2: WHATSAPP VE GENEL PAYLAŞIM DAVETİ
// ============================================================================
  String _odaDavetMetni(BuildContext context, String kod) {
    final l10n = AppLocalizations.of(context)!;
    return roomInviteMessage(
      '${l10n.inviteTitle}\n\n'
      '${l10n.inviteBody}\n'
      '${l10n.inviteRoomCode} $kod\n\n'
      '${l10n.inviteLink}',
      kod,
    );
  }

  Future<void> _genelOdaPaylasimi(BuildContext context, String kod) {
    return shareRoomInvite(context, _odaDavetMetni(context, kod),
        subject: AppLocalizations.of(context)!.inviteTitle);
  }

  Future<void> _whatsappIleOdaPaylas(BuildContext context, String kod) {
    return shareRoomInviteOnWhatsApp(context, _odaDavetMetni(context, kod));
  }
// ============================================================================
// ALT BÖLÜM 5.2 SONU
// ============================================================================

  void _canliOdaLobiEkraniGoster(
      BuildContext mainContext, String mevcutOyuncu, String kod) {
    final l10n = AppLocalizations.of(mainContext)!;
    bool oyunaGecildi = false;

    final roomRef = FirebaseFirestore.instance.collection('odalar').doc(kod);
    final presence = RoomPresence(roomRef, mevcutOyuncu);
    showDialog<void>(
      context: mainContext,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StreamBuilder<DocumentSnapshot>(
          stream: roomRef.snapshots(),
          builder: (streamContext, snapshot) {
            if (snapshot.hasError) {
              return AlertDialog(
                content: Text(l10n.connectionError),
                actions: [TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(l10n.leaveButton),
                )],
              );
            }
            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(color: Colors.purple),
              );
            }
            if (!snapshot.data!.exists) {
              return AlertDialog(
                backgroundColor: const Color(0xFFFAF9FF),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24)),
                content: Text(l10n.roomClosedOrNotFound,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                actions: [TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(l10n.leaveButton),
                )],
              );
            }
            final odaData = snapshot.data!.data() as Map<String, dynamic>;
            presence.updateParticipants(MultiplayerRooms.activePlayers(odaData));
            List<dynamic> oyuncular = odaData['oyuncular'] ?? [];
            String durum = odaData['durum'] ?? 'BEKLENIYOR';
            final isHost = odaData['kurucu'] == mevcutOyuncu;

            if (durum == 'BASLADI' && oyuncular.contains(mevcutOyuncu) && !oyunaGecildi) {
              oyunaGecildi = true;
              String gelenHarf = odaData['secilenHarf'] ?? "A";

              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                if (context.mounted) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => GamePage(
                        oyuncuAdi: mevcutOyuncu,
                        rakipAdi: oyuncular
                            .map((p) => p.toString().trim())
                            .where((p) =>
                        p.isNotEmpty && p != mevcutOyuncu.trim())
                            .join(", "),
                        yuzIndex: widget.yuzIndex,
                        aksesuarIndex: widget.aksesuarIndex,
                        renkIndex: widget.renkIndex,
                        mevcutTur: 1,
                        toplamTurSayisi: (odaData['toplamTurSayisi'] as num?)?.toInt() ?? 3,
                        oyuncuKumulatifSkor: 0,
                        rakip1KumulatifSkor: 0,
                        secilenHarf: gelenHarf,
                        odaKodu: kod,
                      ),
                    ),
                  );
                }
              });
            }

            return AlertDialog(
              backgroundColor: const Color(0xFFFAF9FF),
              insetPadding:
              const EdgeInsets.symmetric(horizontal: 16.0, vertical: 24.0),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24)),
              title: Column(
                children: [
                  Text("🎮 ${l10n.gameRoom}",
                      style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 24,
                          color: Color(0xFF310062))),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border:
                        Border.all(color: Colors.purple.shade200, width: 2),
                        boxShadow: [
                          BoxShadow(
                              color: Colors.purple.shade100,
                              blurRadius: 10,
                              offset: const Offset(0, 4))
                        ]),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l10n.roomCode,
                                style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1)),
                            Text(kod,
                                style: const TextStyle(
                                    color: Colors.purple,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 28,
                                    letterSpacing: 2)),
                          ],
                        ),
                        Container(
                          decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [
                                Color(0xFFE040FB),
                                Color(0xFF9C27B0)
                              ]),
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                    color: Colors.purple.shade200,
                                    blurRadius: 6,
                                    offset: const Offset(0, 2))
                              ]),
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14))),
                            icon: const Icon(Icons.copy_rounded,
                                size: 18, color: Colors.white),
                            label: Text(l10n.copyButton,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white)),
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: kod));
                              ScaffoldMessenger.of(mainContext).showSnackBar(
                                  SnackBar(
                                      content: Text(l10n.roomCodeCopied),
                                      duration: const Duration(seconds: 1),
                                      backgroundColor: Colors.purple));
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 15),
                  InkWell(
                    onTap: () => _whatsappIleOdaPaylas(mainContext, kod),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                          gradient: const LinearGradient(
                              colors: [Color(0xFF9C27B0), Color(0xFFE91E63)]),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                                color: Colors.pink.withValues(alpha: 0.4),
                                blurRadius: 10,
                                offset: const Offset(0, 4))
                          ]),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.chat_rounded,
                              color: Colors.white, size: 22),
                          const SizedBox(width: 8),
                          Text(GameUiText.of(dialogContext).inviteWhatsApp,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                  letterSpacing: 0.5)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () => _genelOdaPaylasimi(mainContext, kod),
                    icon: const Icon(Icons.share_rounded, size: 18),
                    label: Text(l10n.inviteFriend),
                  ),
                ],
              ),
              content: SizedBox(
                width: MediaQuery.of(mainContext).size.width,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text("${l10n.joinedPlayers} (${oyuncular.length}/10):",
                        style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            color: Colors.black87)),
                    const SizedBox(height: 12),
                    Flexible(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: oyuncular
                              .map((p) => Card(
                            elevation: 2,
                            shadowColor: Colors.purple.shade100,
                            shape: RoundedRectangleBorder(
                                borderRadius:
                                BorderRadius.circular(16)),
                            child: ListTile(
                              dense: true,
                              leading: const CircleAvatar(
                                  backgroundColor: Color(0xFFE1BEE7),
                                  child: Icon(Icons.person_rounded,
                                      color: Colors.purple)),
                              title: Text(p.toString(),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15)),
                              trailing: p == mevcutOyuncu
                                  ? Text(l10n.youText,
                                  style: const TextStyle(
                                      color: Colors.blueAccent,
                                      fontWeight: FontWeight.w900))
                                  : null,
                            ),
                          ))
                              .toList(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () async {
                    try {
                      await MultiplayerRooms.leaveWaiting(kod, mevcutOyuncu);
                      if (dialogContext.mounted) Navigator.pop(dialogContext);
                    } catch (e) {
                      if (mainContext.mounted) {
                        ScaffoldMessenger.of(mainContext).showSnackBar(
                          SnackBar(content: Text(e is RoomException ? e.message : GameUiText.of(mainContext).leaveFailed)),
                        );
                      }
                    }
                  },
                  child: Text(l10n.leaveButton,
                      style: const TextStyle(
                          color: Colors.redAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 16)),
                ),
                if (isHost)
                  Container(
                    decoration: BoxDecoration(
                        gradient: const LinearGradient(
                            colors: [Color(0xFF00E676), Color(0xFF00B0FF)]),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                              color: Colors.blueAccent.withValues(alpha: 0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 3))
                        ]),
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 10)),
                      onPressed: oyuncular.length >= 2
                          ? () async {
                        if (!await waitForAdBreak(dialogContext)) return;
                        String lang = appLocale.value.languageCode;
                        List<String> harfler = _getAlfabe(lang);
                        harfler.shuffle();
                        String ortakHarf = harfler.first;
                        try {
                          await MultiplayerRooms.start(kod, mevcutOyuncu, letter: ortakHarf);
                        } catch (e) {
                          if (mainContext.mounted) {
                            ScaffoldMessenger.of(mainContext).showSnackBar(
                              SnackBar(content: Text(e is RoomException ? e.message : GameUiText.of(mainContext).startFailed)),
                            );
                          }
                        }
                      }
                          : null,
                      child: Text(
                          "${l10n.startGameButton} (${oyuncular.length})",
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 15)),
                    ),
                  ),
              ],
            );
          },
        );
      },
    ).whenComplete(presence.dispose);
  }

  void _odaKoduGirDiyalogu(BuildContext mainContext, String mevcutOyuncu) {
    final l10n = AppLocalizations.of(mainContext)!;
    final TextEditingController controller = TextEditingController();
    bool katiliyor = false;

    showDialog(
      context: mainContext,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            backgroundColor: const Color(0xFFFAF9FF),
            shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Text(l10n.enterRoomCode,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF310062),
                    fontSize: 22)),
            content: TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              maxLength: 4,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: Colors.purple,
                  letterSpacing: 10),
              decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.white,
                  counterText: "",
                  hintText: GameUiText.of(dialogContext).language.text('KOD', 'CODE', 'CODE', 'CÓDIGO'),
                  hintStyle:
                  TextStyle(color: Colors.purple.shade100, letterSpacing: 5),
                  contentPadding:
                  const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide:
                      BorderSide(color: Colors.purple.shade300, width: 2.5)),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: const BorderSide(
                          color: Colors.purpleAccent, width: 3.5))),
            ),
            actionsAlignment: MainAxisAlignment.spaceEvenly,
            actions: [
              TextButton(
                  onPressed:
                  katiliyor ? null : () => Navigator.pop(dialogContext),
                  child: Text(l10n.cancelButton,
                      style: const TextStyle(
                          color: Colors.black54,
                          fontWeight: FontWeight.bold,
                          fontSize: 16))),
              Container(
                decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [Color(0xFF9C27B0), Color(0xFFE91E63)]),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.pinkAccent.withValues(alpha: 0.4),
                          blurRadius: 8,
                          offset: const Offset(0, 3))
                    ]),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12)),
                  onPressed: katiliyor
                      ? null
                      : () async {
                    String kod = controller.text.trim();
                    if (kod.isEmpty) return;
                    if (!await waitForAdBreak(dialogContext) || !dialogContext.mounted) return;
                    setDialogState(() => katiliyor = true);
                    try {
                      final room = await MultiplayerRooms.join(
                        code: kod,
                        player: mevcutOyuncu,
                        language: appLocale.value.languageCode,
                        expectedGame: isimSehirGame,
                      );
                      if (dialogContext.mounted) Navigator.pop(dialogContext);
                      if (mainContext.mounted) {
                        _canliOdaLobiEkraniGoster(mainContext, mevcutOyuncu, room.code);
                      }
                    } catch (e) {
                      if (ctx.mounted) setDialogState(() => katiliyor = false);
                      if (mainContext.mounted) {
                        ScaffoldMessenger.of(mainContext).showSnackBar(
                          SnackBar(content: Text(e is RoomException
                              ? e.message : l10n.serverConnectionError)),
                        );
                      }
                    }
                  },
                  child: katiliyor
                      ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  )
                      : Text(l10n.joinButton,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 16)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }


  Future<void> _eslesmeVeBaslat(BuildContext mainContext, int turSayisi) async {
    if (_eslesmeSuruyor) return;
    if (!await waitForAdBreak(mainContext) || !mainContext.mounted || _eslesmeSuruyor) return;
    _eslesmeSuruyor = true;
    final l10n = AppLocalizations.of(mainContext)!;
    final countdown = ValueNotifier(3);
    BuildContext? dialogContext;
    final popup = showDialog<void>(
      context: mainContext,
      barrierDismissible: false,
      builder: (dialog) {
        dialogContext = dialog;
        return PopScope(
          canPop: false,
          child: AlertDialog(
            backgroundColor: const Color(0xFFFAF9FF),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Text('⚔️ ${l10n.searchingOpponent}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontWeight: FontWeight.w900, fontSize: 22,
                    color: Color(0xFF310062))),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(
                    color: Colors.purpleAccent, strokeWidth: 5),
                const SizedBox(height: 20),
                Text(l10n.waitingForOpponent),
                const SizedBox(height: 25),
                ValueListenableBuilder(
                  valueListenable: countdown,
                  builder: (_, remaining, __) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.purple.shade50,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.purple.shade200, width: 2),
                    ),
                    child: Text('${l10n.timeText}: $remaining',
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w900,
                            color: Colors.purple)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    Timer? ticker;
    Map<String, dynamic>? startedRoom;
    String? roomCode;
    String? bot;
    try {
      final language = appLocale.value.languageCode;
      final letters = _getAlfabe(language)..shuffle();
      final result = await MultiplayerRooms.findRandom(
        player: _mevcutOyuncu, language: language, rounds: turSayisi, letter: letters.first,
      );
      roomCode = result.code;
      final room = FirebaseFirestore.instance.collection('odalar').doc(roomCode);
      if (result.joined) {
        startedRoom = (await room.get()).data();
      } else {
        ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
          if (countdown.value > 0) countdown.value--;
        });
        final matched = Completer<Map<String, dynamic>?>();
        final subscription = room.snapshots().listen((snapshot) {
          final data = snapshot.data();
          if (!matched.isCompleted && data?['durum'] == 'BASLADI') matched.complete(data);
        }, onError: (Object error, StackTrace stackTrace) {
          if (!matched.isCompleted) matched.completeError(error, stackTrace);
        });
        try {
          startedRoom = await matched.future.timeout(
            const Duration(seconds: 3),
            onTimeout: () => MultiplayerRooms.resolveRandomTimeout(
              code: result.code, player: _mevcutOyuncu,
            ),
          );
        } finally {
          await subscription.cancel();
        }
      }

      if (startedRoom == null) {
        final randomBot = await DatabaseHelper.instance.getRandomBot();
        bot = randomBot?['bot_adi']?.toString() ?? 'Ahmet_34';
      }
    } catch (e) {
      if (mainContext.mounted) {
        ScaffoldMessenger.of(mainContext).showSnackBar(
          SnackBar(content: Text(e is RoomException ? e.message : GameUiText.of(mainContext).language.text(
            'Rakip araması başarısız. Tekrar dene.',
            'Could not find an opponent. Try again.',
            'Es konnte kein Gegner gefunden werden. Versuche es erneut.',
            'No se pudo encontrar un rival. Inténtalo de nuevo.',
          ))),
        );
      }
    } finally {
      ticker?.cancel();
      final dialog = dialogContext;
      if (dialog != null && dialog.mounted) Navigator.of(dialog).pop();
      await popup;
      countdown.dispose();
      _eslesmeSuruyor = false;
    }

    if (!mainContext.mounted) return;
    if (startedRoom != null && roomCode != null) {
      final players = List<String>.from(startedRoom['oyuncular'] ?? []);
      final opponents = players.where((name) => name != _mevcutOyuncu);
      if (opponents.isNotEmpty) {
        _oyunaGit(mainContext, _mevcutOyuncu, opponents.first, turSayisi, roomCode, startedRoom['secilenHarf'] as String?);
      }
    } else if (bot != null) {
      _oyunaGit(mainContext, _mevcutOyuncu, bot, turSayisi, '', null);
    }
  }

  void _oyunaGit(BuildContext context, String ben, String secilenRakip,
      int turSayisi, String odaKodu, String? harf) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => GamePage(
          oyuncuAdi: ben,
          rakipAdi: secilenRakip,
          yuzIndex: widget.yuzIndex,
          aksesuarIndex: widget.aksesuarIndex,
          renkIndex: widget.renkIndex,
          mevcutTur: 1,
          toplamTurSayisi: turSayisi,
          oyuncuKumulatifSkor: 0,
          rakip1KumulatifSkor: 0,
          odaKodu: odaKodu.isNotEmpty ? odaKodu : null,
          secilenHarf: harf,
        ),
      ),
    );
  }
}
// ============================================================================
// BÖLÜM 5 SONU
// ============================================================================

// ============================================================================
// BÖLÜM 6: YARDIMCI WIDGET'LAR VE ARAMA MOTORU SİSTEMİ
// ============================================================================
class _OzelOyunButonu extends StatefulWidget {
  final String imagePath;
  final String label;
  final double width;
  final VoidCallback onTap;
  const _OzelOyunButonu(
      {required this.imagePath, required this.label, required this.width, required this.onTap});
  @override
  State<_OzelOyunButonu> createState() => _OzelOyunButonuState();
}

class _OzelOyunButonuState extends State<_OzelOyunButonu> {
  bool _basildiMi = false;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _basildiMi = true),
      onTapUp: (_) {
        setState(() => _basildiMi = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _basildiMi = false),
      child: AnimatedScale(
          scale: _basildiMi ? 0.92 : 1.0,
          duration: const Duration(milliseconds: 100),
          curve: Curves.easeInOut,
          child: Image.asset(widget.imagePath,
              semanticLabel: widget.label,
              width: widget.width, fit: BoxFit.contain)),
    );
  }
}


class _KullaniciAraSekmesi extends StatefulWidget {
  final String mevcutOyuncu;
  const _KullaniciAraSekmesi({required this.mevcutOyuncu});

  @override
  State<_KullaniciAraSekmesi> createState() => _KullaniciAraSekmesiState();
}

class _KullaniciAraSekmesiState extends State<_KullaniciAraSekmesi> {
  final TextEditingController _aramaController = TextEditingController();
  bool _araniyor = false;
  bool _aramaYapildi = false;
  String _bulunanKullanici = "";
  bool _istekGonderildi = false;

  void _kullaniciAra() async {
    final l10n = AppLocalizations.of(context)!;
    String aranan = _aramaController.text.trim();
    if (aranan.isEmpty) return;

    if (aranan.toLowerCase() == widget.mevcutOyuncu.toLowerCase()) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(l10n.cannotAddSelf),
          backgroundColor: Colors.redAccent));
      return;
    }

    setState(() {
      _araniyor = true;
      _aramaYapildi = false;
      _istekGonderildi = false;
    });
    await Future.delayed(const Duration(milliseconds: 800));
    setState(() {
      _araniyor = false;
      _aramaYapildi = true;
      _bulunanKullanici = aranan;
    });
  }

  Future<void> _istekGonder() async {
    try {
      String istekId = "${widget.mevcutOyuncu}_$_bulunanKullanici";
      await FirebaseFirestore.instance
          .collection('arkadas_istekleri')
          .doc(istekId)
          .set({
        'gonderen': widget.mevcutOyuncu,
        'alici': _bulunanKullanici,
        'durum': 'bekliyor',
        'tarih': FieldValue.serverTimestamp(),
      });
      setState(() {
        _istekGonderildi = true;
      });
    } catch (e) {
      debugPrint("İstek Gönderme Hatası: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        children: [
          TextField(
            controller: _aramaController,
            style: const TextStyle(
                fontWeight: FontWeight.bold, color: Colors.black87),
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              hintText: l10n.searchFriendHint,
              hintStyle: const TextStyle(color: Colors.grey),
              prefixIcon:
              const Icon(Icons.search_rounded, color: Colors.purple),
              contentPadding: const EdgeInsets.symmetric(vertical: 15),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide:
                  BorderSide(color: Colors.purple.shade100, width: 2)),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide:
                  const BorderSide(color: Colors.purpleAccent, width: 3)),
            ),
          ),
          const SizedBox(height: 15),
          Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Color(0xFF9C27B0), Color(0xFFE91E63)]),
              borderRadius: BorderRadius.circular(15),
              boxShadow: [
                BoxShadow(
                    color: Colors.pinkAccent.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 3))
              ],
            ),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15)),
                  minimumSize: const Size(double.infinity, 50)),
              onPressed: _araniyor ? null : _kullaniciAra,
              child: _araniyor
                  ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 3))
                  : Text(l10n.searchUserButton,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      letterSpacing: 1)),
            ),
          ),
          const SizedBox(height: 25),
          if (_aramaYapildi && _bulunanKullanici.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.purple.shade50, width: 2),
                boxShadow: [
                  BoxShadow(
                      color: Colors.purple.withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 4))
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                        color: Colors.purple.shade50,
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: Colors.purple.shade200, width: 1.5)),
                    child: const Icon(Icons.person_rounded,
                        color: Colors.purple, size: 28),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_bulunanKullanici,
                            style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: Colors.black87)),
                        Text(l10n.newOpponent,
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey)),
                      ],
                    ),
                  ),
                  _istekGonderildi
                      ? Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.green.shade200)),
                    child: const Icon(Icons.check_rounded,
                        color: Colors.green, size: 20),
                  )
                      : ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purple.shade50,
                      foregroundColor: Colors.purple,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: _istekGonder,
                    child: Text(l10n.addButton,
                        style:
                        const TextStyle(fontWeight: FontWeight.w900)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _IsteklerSekmesi extends StatelessWidget {
  final String mevcutOyuncu;
  const _IsteklerSekmesi({required this.mevcutOyuncu});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('arkadas_istekleri')
          .where('alici', isEqualTo: mevcutOyuncu)
          .where('durum', isEqualTo: 'bekliyor')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: Colors.purple));
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.notifications_none_rounded,
                    size: 60, color: Colors.purple.shade200),
                const SizedBox(height: 15),
                Text(l10n.emptyRequests,
                    style: const TextStyle(
                        color: Colors.black54, fontWeight: FontWeight.bold)),
              ],
            ),
          );
        }

        var istekler = snapshot.data!.docs;

        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          physics: const BouncingScrollPhysics(),
          itemCount: istekler.length,
          itemBuilder: (context, index) {
            var istek = istekler[index];
            String gonderen = istek['gonderen'];
            String docId = istek.id;

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.purple.shade50, width: 2),
                boxShadow: [
                  BoxShadow(
                      color: Colors.purple.withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 4))
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 45,
                    height: 45,
                    decoration: BoxDecoration(
                        color: Colors.purple.shade50,
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: Colors.purple.shade200, width: 1.5)),
                    child: const Icon(Icons.person_rounded,
                        color: Colors.purple, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(gonderen,
                            style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: Colors.black87),
                            overflow: TextOverflow.ellipsis),
                        Text(l10n.wantsToBeFriend,
                            style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey)),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      InkWell(
                        onTap: () => _istegiCevapla(docId, gonderen, false),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.red.shade200)),
                          child: const Icon(Icons.close_rounded,
                              color: Colors.red, size: 20),
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () => _istegiCevapla(docId, gonderen, true),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                              color: Colors.green.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.green.shade200)),
                          child: const Icon(Icons.check_rounded,
                              color: Colors.green, size: 20),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _istegiCevapla(
      String docId, String gonderen, bool kabulEdildi) async {
    try {
      if (kabulEdildi) {
        await FirebaseFirestore.instance
            .collection('arkadaslar')
            .doc(mevcutOyuncu)
            .set({
          'liste': FieldValue.arrayUnion([gonderen])
        }, SetOptions(merge: true));

        await FirebaseFirestore.instance
            .collection('arkadaslar')
            .doc(gonderen)
            .set({
          'liste': FieldValue.arrayUnion([mevcutOyuncu])
        }, SetOptions(merge: true));
      }
      await FirebaseFirestore.instance
          .collection('arkadas_istekleri')
          .doc(docId)
          .delete();
    } catch (e) {
      debugPrint("İstek cevaplama hatası: $e");
    }
  }
}
// ============================================================================
// BÖLÜM 6 SONU
// ============================================================================
// DOSYA SONU
