// ============================================================================
// SON HARF MENÜ VE ARKADAŞ LOBİSİ - TAM DOSYA
// ============================================================================
import 'dart:async';
import 'package:flutter/material.dart';
import '../widgets/game_ui_text.dart';
import '../ad_service.dart';
import '../database/database_manager.dart';
import '../services/game_leaderboard.dart';
import '../services/play_time_ad_gate.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/online_friend_invite_picker.dart';
import '../services/global_social_service.dart';
import '../services/multiplayer_rooms.dart';
import '../services/room_invites.dart';
import '../services/room_presence.dart';
import 'son_harf_solo_page.dart';
import 'son_harf_arena_page.dart';
import 'son_harf_leaderboard_page.dart';
import 'son_harf_dictionary.dart';

class SonHarfMenuPage extends StatefulWidget {
  final String oyuncuAdi;
  final int yuzIndex;
  final int aksesuarIndex;
  final int renkIndex;
  final RoomMembership? initialRoom;

  const SonHarfMenuPage({
    super.key,
    required this.oyuncuAdi,
    required this.yuzIndex,
    required this.aksesuarIndex,
    required this.renkIndex,
    this.initialRoom,
  });

  @override
  State<SonHarfMenuPage> createState() => _SonHarfMenuPageState();
}

class _SonHarfMenuPageState extends State<SonHarfMenuPage> {
  GameUiText get _ui => GameUiText.of(context);

  String _text(String tr, String en, String de, String es) =>
      DatabaseLanguage.fromCode(Localizations.localeOf(context).languageCode)
          .text(tr, en, de, es);
  // Mercan Kırmızısı Renk Paleti
  static const Color anaMercan = Color(0xFFE53935);
  static const Color koyuMercan = Color(0xFFB71C1C);
  static const Color canliMercan = Color(0xFFFF5252);
  static const Color acikMercan = Color(0xFFFFEBEE);
  static const Color zeminMercan = Color(0xFFFFF8F8);
  static const Color kenarMercan = Color(0xFFFFCDD2);

  bool _odaKuruluyor = false;
  DatabaseLanguage get _language =>
      DatabaseLanguage.fromCode(Localizations.localeOf(context).languageCode);
  DatabaseDifficulty _difficulty = DatabaseDifficulty.easy;
  bool _versusBot = false;

  SonHarfOptions get _options =>
      SonHarfOptions(language: _language, difficulty: _difficulty);

  String get _aktifOyuncuAdi =>
      widget.oyuncuAdi.trim().isEmpty ? 'Misafir' : widget.oyuncuAdi.trim();

  @override
  void initState() {
    super.initState();
    if (_aktifOyuncuAdi != 'Misafir') {
      GlobalSocialService.instance.start(_aktifOyuncuAdi);
    }
    final initialRoom = widget.initialRoom;
    final dictionary = initialRoom?.sonHarfDictionary;
    if (initialRoom != null && dictionary != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _beklemeOdasiDialog(odaKodu: initialRoom.code,
              isHost: initialRoom.isHost, dictionary: dictionary);
        }
      });
    }
  }

  Future<void> _arkadaslikIstegiGonder(String hedefIsim) async {
    final String temizHedef = hedefIsim.trim();
    if (_aktifOyuncuAdi == 'Misafir' || temizHedef.isEmpty) return;

    if (temizHedef.toLowerCase() == _aktifOyuncuAdi.toLowerCase()) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_ui.selfInvite)),
      );
      return;
    }

    try {
      final firestore = FirebaseFirestore.instance;
      final mevcutSnap =
      await firestore.collection('arkadaslar').doc(_aktifOyuncuAdi).get();
      final List mevcutListe = (mevcutSnap.data()?['liste'] as List?) ?? [];
      if (mevcutListe
          .any((e) => e.toString().toLowerCase() == temizHedef.toLowerCase())) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(_ui.alreadyFriend(temizHedef))),
          );
        }
        return;
      }

      final String istekId = '${_aktifOyuncuAdi}_$temizHedef';
      await firestore.collection('arkadas_istekleri').doc(istekId).set({
        'gonderen': _aktifOyuncuAdi,
        'alici': temizHedef,
        'durum': 'bekliyor',
        'tarih': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
            Text(_ui.requestSent(temizHedef)),
            backgroundColor: anaMercan,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_ui.inviteFailed)),
        );
      }
    }
  }

  Future<void> _arkadaslaOynaSecenekleriGoster() async {
    final TextEditingController arkadasCtrl = TextEditingController();

    final davetliler = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) => Padding(
        padding: EdgeInsets.fromLTRB(
          22,
          14,
          22,
          MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                _text('Saatli Bomba Arenası (2–10 Kişi)', 'Time Bomb Arena (2–10 players)', 'Zeitbomben-Arena (2–10 Personen)', 'Arena de la bomba (2–10 jugadores)'),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: koyuMercan,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: anaMercan,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () {
                          Navigator.pop(sheetCtx);
                          _yeniSonHarfOdasiKur();
                        },
                        icon: const Icon(Icons.add_circle_outline_rounded,
                            size: 20),
                        label: Text(_text('Oda Kur', 'Create room', 'Raum erstellen', 'Crear sala'),
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: anaMercan,
                          side:
                          const BorderSide(color: anaMercan, width: 1.5),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () {
                          Navigator.pop(sheetCtx);
                          _odaKoduIleKatilDialog();
                        },
                        icon: const Icon(Icons.login_rounded, size: 20),
                        label: Text(_text('Kodla Katıl', 'Join by code', 'Mit Code beitreten', 'Unirse con código'),
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ),
                ],
              ),
              if (_aktifOyuncuAdi != 'Misafir') ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: arkadasCtrl,
                        autocorrect: false,
                        enableSuggestions: false,
                        decoration: InputDecoration(
                          hintText: _ui.friendName,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          filled: true,
                          fillColor: zeminMercan,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: kenarMercan),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 46,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF16A34A),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () {
                          final ad = arkadasCtrl.text.trim();
                          if (ad.isNotEmpty) {
                            arkadasCtrl.clear();
                            _arkadaslikIstegiGonder(ad);
                          }
                        },
                        icon: const Icon(Icons.person_add_alt_1_rounded,
                            size: 18),
                        label: Text(_ui.sendRequest,
                            style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _ui.inviteFriends,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: koyuMercan,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 258,
                child: OnlineFriendInvitePicker(
                  player: _aktifOyuncuAdi,
                  accent: anaMercan,
                  onInvite: (recipients) => Navigator.pop(sheetCtx, recipients),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || davetliler == null) return;
    await _yeniSonHarfOdasiKur(davetliler: davetliler);
  }

  Future<void> _whatsappDavetGonder(String odaKodu) {
    return shareRoomInviteOnWhatsApp(context, roomInviteMessage(
      _ui.invitation(_text('Son Harf Zinciri', 'Last Letter', 'Letzter Buchstabe', 'Última letra'), odaKodu), odaKodu,
    ));
  }

  Future<void> _yeniSonHarfOdasiKur({List<String> davetliler = const []}) async {
    if (_odaKuruluyor) return;
    _odaKuruluyor = true;


    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
      const Center(child: CircularProgressIndicator(color: anaMercan)),
    );

    try {
      final dictionary = await SonHarfDictionary.prepare(_options);
      final odaKodu = await MultiplayerRooms.create(
        host: _aktifOyuncuAdi,
        gameType: SonHarfRoomConfig.gameType,
        language: dictionary.options.language.name,
        invitees: davetliler,
        sonHarf: dictionary.config,
      );

      if (!mounted) return;
      Navigator.pop(context);
      _beklemeOdasiDialog(odaKodu: odaKodu, isHost: true, dictionary: dictionary);
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_ui.createRoomFailed),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      _odaKuruluyor = false;
    }
  }

  void _odaKoduIleKatilDialog() {
    final TextEditingController kodCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          _text('Odaya Katıl', 'Join room', 'Raum beitreten', 'Unirse a la sala'),
          style: const TextStyle(fontWeight: FontWeight.w900, color: koyuMercan),
        ),
        content: TextField(
          controller: kodCtrl,
          keyboardType: TextInputType.number,
          maxLength: 4,
          autocorrect: false,
          enableSuggestions: false,
          textAlign: TextAlign.center,
          style: const TextStyle(
              fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: 6),
          decoration: InputDecoration(
            hintText: '0000',
            counterText: '',
            filled: true,
            fillColor: zeminMercan,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: kenarMercan),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(_text('İptal', 'Cancel', 'Abbrechen', 'Cancelar')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: anaMercan),
            onPressed: () async {
              final String girilenKod = kodCtrl.text.trim();
              if (girilenKod.length != 4) return;
              if (!await waitForAdBreak(dialogCtx) || !dialogCtx.mounted) return;
              Navigator.pop(dialogCtx);
              await _odayaBaglan(girilenKod);
            },
            child: Text(_text('Katıl', 'Join', 'Beitreten', 'Unirse')),
          ),
        ],
      ),
    );
  }

  Future<void> _odayaBaglan(String odaKodu) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
      const Center(child: CircularProgressIndicator(color: anaMercan)),
    );

    try {
      final room = await MultiplayerRooms.join(
        code: odaKodu,
        player: _aktifOyuncuAdi,
        language: _language.name,
        expectedGame: SonHarfRoomConfig.gameType,
      );
      if (!mounted) return;
      Navigator.pop(context);
      _beklemeOdasiDialog(odaKodu: room.code, isHost: room.isHost,
          dictionary: room.sonHarfDictionary!);
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_ui.connectionFailed)),
      );
    }
  }

  void _beklemeOdasiDialog({
    required String odaKodu,
    required bool isHost,
    required SonHarfDictionary dictionary,
  }) {
    bool gecisYapildi = false;

    final roomRef = FirebaseFirestore.instance.collection('odalar').doc(odaKodu);
    final presence = RoomPresence(roomRef, _aktifOyuncuAdi);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => StreamBuilder<DocumentSnapshot>(
        stream: roomRef.snapshots(),
        builder: (context, snap) {
          if (snap.hasData && !snap.data!.exists && !gecisYapildi) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (dialogCtx.mounted) Navigator.pop(dialogCtx);
            });
            return const SizedBox.shrink();
          }

          final data = (snap.data?.data() as Map<String, dynamic>?) ?? {};
          presence.updateParticipants(MultiplayerRooms.activePlayers(data));
          final List<String> oyuncular =
          List<String>.from(data['oyuncular'] ?? [_aktifOyuncuAdi]);
          final String durum = (data['durum'] ?? 'BEKLENIYOR').toString();
          final isCurrentHost =
              (data['kurucu'] ?? (isHost ? _aktifOyuncuAdi : '')) == _aktifOyuncuAdi;

          final matchId = data['macId'];
          if (durum == 'BASLADI' && matchId is String && !gecisYapildi) {
            gecisYapildi = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!dialogCtx.mounted || !mounted) return;
              Navigator.pop(dialogCtx);
              Navigator.push(
                this.context,
                MaterialPageRoute(
                  builder: (_) => SonHarfArenaPage(
                    odaKodu: odaKodu,
                    oyuncuAdi: _aktifOyuncuAdi,
                    isHost: isCurrentHost,
                    dictionary: dictionary,
                    matchId: matchId,
                  ),
                ),
              );
            });
          }

          return AlertDialog(
            shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
            title: Text(
              _ui.roomTitle(oyuncular.length),
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontWeight: FontWeight.w900, color: koyuMercan),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${dictionary.options.language.label} · '
                    '${dictionary.options.difficulty.label(dictionary.options.language)}'),
                const SizedBox(height: 6),
                Text(
                  _ui.shareCodeInstructions,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: Colors.black54),
                ),
                const SizedBox(height: 12),
                InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: odaKodu));
                    ScaffoldMessenger.of(this.context).showSnackBar(
                      SnackBar(
                        content: Text(_text('Oda kodu kopyalandı!', 'Room code copied!', 'Raumcode kopiert!', '¡Código de sala copiado!')),
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 10),
                    decoration: BoxDecoration(
                      color: acikMercan,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: anaMercan, width: 1.5),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          odaKodu,
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 6,
                            color: koyuMercan,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Icon(Icons.copy_rounded,
                            color: anaMercan, size: 22),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF25D366),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                    onPressed: () => _whatsappDavetGonder(odaKodu),
                    icon: const Icon(Icons.share_rounded, size: 20),
                    label: Text(
                      _text('WhatsApp ile Davet Gönder', 'Invite via WhatsApp', 'Über WhatsApp einladen', 'Invitar por WhatsApp'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: oyuncular
                      .map((p) => Chip(
                    backgroundColor: acikMercan,
                    label: Text(p,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: koyuMercan)),
                  ))
                      .toList(),
                ),
                if (isCurrentHost) ...[
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF16A34A)),
                      onPressed: oyuncular.length >= 2
                          ? () async {
                        try {
                          if (!await waitForAdBreak(dialogCtx) || !dialogCtx.mounted) return;
                          await MultiplayerRooms.start(odaKodu, _aktifOyuncuAdi,
                              sonHarf: dictionary);
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              SnackBar(content: Text(_ui.startFailed)),
                            );
                          }
                        }
                      }
                          : null,
                      icon: const Icon(Icons.local_fire_department_rounded),
                      label: Text(
                        oyuncular.length >= 2
                            ? _ui.startGame(oyuncular.length)
                            : _ui.waitingForPlayers,
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 12),
                  Text(_text('Kurucunun oyunu başlatması bekleniyor...', 'Waiting for the host to start...', 'Warte auf den Spielstart durch den Gastgeber …', 'Esperando a que el anfitrión inicie la partida…'),
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  try {
                    await MultiplayerRooms.leaveWaiting(odaKodu, _aktifOyuncuAdi);
                    if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        SnackBar(content: Text(_ui.leaveFailed)),
                      );
                    }
                  }
                },
                child: Text(
                  _text('Odadan Ayrıl', 'Leave room', 'Raum verlassen', 'Salir de la sala'),
                  style: const TextStyle(
                      color: Colors.redAccent, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          );
        },
      ),
    ).whenComplete(presence.dispose);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const SafeArea(top: false, child: BottomBannerAdWidget()),
      backgroundColor: zeminMercan,
      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        title: Text(
          _text('Son Harf Zinciri', 'Last Letter', 'Letzter Buchstabe', 'Última letra'),
          style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.3),
        ),
        backgroundColor: anaMercan,
        foregroundColor: Colors.white,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [acikMercan, zeminMercan, Colors.white],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: kenarMercan, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: koyuMercan.withValues(alpha: 0.10),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 92,
                          height: 92,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [canliMercan, koyuMercan],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: anaMercan.withValues(alpha: 0.28),
                                blurRadius: 12,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.link_rounded,
                            size: 56,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: acikMercan,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _text('SAATLİ BOMBA KELİME ZİNCİRİ', 'TIMED WORD CHAIN', 'WORTKETTE GEGEN DIE ZEIT', 'CADENA DE PALABRAS CONTRARRELOJ'),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.0,
                              color: anaMercan,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _ui.ready(_aktifOyuncuAdi),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: koyuMercan,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _text('Önceki kelimenin son harfiyle yeni kelime türet! Bomba patlamadan zinciri uzat, sona kalan şampiyon olsun!', 'Build a word starting with the last letter of the previous one. Keep the chain going before time runs out.', 'Bilde ein Wort, das mit dem letzten Buchstaben des vorigen beginnt. Verlängere die Kette, bevor die Zeit abläuft.', 'Forma una palabra que empiece con la última letra de la anterior. Alarga la cadena antes de que se agote el tiempo.'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.4,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        const SizedBox(height: 14),
                        StreamBuilder<DocumentSnapshot>(
                          stream: GameLeaderboard.sonHarf
                              .scores(_language)
                              .doc(_aktifOyuncuAdi)
                              .snapshots(),
                          builder: (context, snap) {
                            final d = (snap.data?.data() as Map?) ?? {};
                            final int solo =
                                (d['soloPuan'] as num?)?.toInt() ?? 0;
                            final int pvp =
                                (d['pvpPuan'] as num?)?.toInt() ?? 0;
                            final int toplam =
                                (d['toplamPuan'] as num?)?.toInt() ??
                                    (solo + pvp);
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 10, horizontal: 12),
                              decoration: BoxDecoration(
                                color: zeminMercan,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: kenarMercan),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                MainAxisAlignment.spaceAround,
                                children: [
                                  Column(
                                    children: [
                                      Text(_text('Tek Kişilik', 'Solo', 'Einzelspiel', 'Individual'),
                                          style: const TextStyle(
                                              fontSize: 11,
                                              color: Colors.grey,
                                              fontWeight: FontWeight.bold)),
                                      Text('$solo',
                                          style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w900,
                                              color: koyuMercan)),
                                    ],
                                  ),
                                  Column(
                                    children: [
                                      Text(_text('Çoklu Arena', 'Arena', 'Arena', 'Arena'),
                                          style: const TextStyle(
                                              fontSize: 11,
                                              color: Colors.grey,
                                              fontWeight: FontWeight.bold)),
                                      Text('$pvp',
                                          style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w900,
                                              color: koyuMercan)),
                                    ],
                                  ),
                                  Column(
                                    children: [
                                      Text(_text('Toplam', 'Total', 'Gesamt', 'Total'),
                                          style: const TextStyle(
                                              fontSize: 11,
                                              color: Colors.grey,
                                              fontWeight: FontWeight.bold)),
                                      Text('$toplam',
                                          style: const TextStyle(
                                              fontSize: 17,
                                              fontWeight: FontWeight.w900,
                                              color: anaMercan)),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  DropdownButtonFormField<DatabaseDifficulty>(
                    initialValue: _difficulty,
                    decoration: InputDecoration(labelText: _text('Zorluk', 'Difficulty', 'Schwierigkeit', 'Dificultad')),
                    items: [
                      for (final difficulty in SonHarfOptions.difficulties)
                        DropdownMenuItem(value: difficulty,
                            child: Text(difficulty.label(_language))),
                    ],
                    onChanged: (value) => setState(() => _difficulty = value!),
                  ),
                  SwitchListTile(
                    title: Text(_text('Botla Oyna', 'Play against a bot', 'Gegen einen Bot spielen', 'Jugar contra un bot')),
                    value: _versusBot,
                    contentPadding: EdgeInsets.zero,
                    onChanged: (value) => setState(() => _versusBot = value),
                  ),
                  Container(
                    width: double.infinity,
                    height: 58,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: const LinearGradient(
                        colors: [canliMercan, koyuMercan],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: anaMercan.withValues(alpha: 0.35),
                          blurRadius: 16,
                          offset: const Offset(0, 7),
                        ),
                      ],
                    ),
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      onPressed: () => pushAfterAdBreak(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              SonHarfSoloPage(oyuncuAdi: _aktifOyuncuAdi,
                                  options: _options, versusBot: _versusBot),
                        ),
                      ),
                      icon: const Icon(Icons.bolt_rounded, size: 28),
                      label: Text(
                        _versusBot ? _text('Botla Zincir Kur', 'Play against a bot', 'Gegen einen Bot spielen', 'Jugar contra un bot') : _text('Tek Başına Zincir Kur', 'Play solo', 'Allein spielen', 'Jugar en solitario'),
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: anaMercan,
                        side: const BorderSide(color: anaMercan, width: 1.8),
                        backgroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: _arkadaslaOynaSecenekleriGoster,
                      icon: const Icon(Icons.groups_rounded, size: 24),
                      label: Text(
                        _text('Arkadaşınla Oyna (2–10 Kişi)', 'Play with friends (2–10 players)', 'Mit Freunden spielen (2–10 Personen)', 'Jugar con amigos (2–10 personas)'),
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: koyuMercan,
                        backgroundColor: acikMercan,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SonHarfLeaderboardPage(
                              oyuncuAdi: _aktifOyuncuAdi),
                        ),
                      ),
                      icon: const Icon(Icons.emoji_events_rounded,
                          color: Color(0xFFF59E0B), size: 24),
                      label: Text(
                        _text('Liderlik Tablosu', 'Leaderboard', 'Bestenliste', 'Clasificación'),
                        style: const TextStyle(
                            fontSize: 15.5, fontWeight: FontWeight.w900),
                      ),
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
// DOSYA SONU
// ============================================================================
