import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../ad_service.dart';
import '../database/database_manifest.dart';
import '../services/game_leaderboard.dart';
import '../services/global_social_service.dart';
import '../services/multiplayer_rooms.dart';
import '../services/play_time_ad_gate.dart';
import '../services/room_invites.dart';
import '../services/room_presence.dart';
import '../widgets/game_ui_text.dart';
import '../widgets/online_friend_invite_picker.dart';
import 'kelime_avi_arena_page.dart';
import 'kelime_avi_dictionary.dart';
import 'kelime_avi_engine.dart';
import 'kelime_avi_leaderboard_page.dart';
import 'kelime_avi_solo_page.dart';
import 'kelime_avi_strings.dart';

class KelimeAviMenuPage extends StatefulWidget {
  const KelimeAviMenuPage({
    super.key,
    required this.oyuncuAdi,
    required this.yuzIndex,
    required this.aksesuarIndex,
    required this.renkIndex,
    this.initialRoom,
  });

  final String oyuncuAdi;
  final int yuzIndex;
  final int aksesuarIndex;
  final int renkIndex;
  final RoomMembership? initialRoom;

  @override
  State<KelimeAviMenuPage> createState() => _KelimeAviMenuPageState();
}

class _KelimeAviMenuPageState extends State<KelimeAviMenuPage> {
  static const Color _anaTeal = Color(0xFF009688);
  static const Color _koyuTeal = Color(0xFF005B52);
  static const Color _canliTeal = Color(0xFF2EC4B6);
  static const Color _acikTeal = Color(0xFFE0F7F4);
  static const Color _zeminTeal = Color(0xFFF3FAF9);
  static const Color _kenarTeal = Color(0xFFB2DFDB);

  GameUiText get _ui => GameUiText.of(context);
  DatabaseLanguage get _language =>
      DatabaseLanguage.fromCode(Localizations.localeOf(context).languageCode);
  KelimeAviStrings get _s => KelimeAviStrings(_language);

  int _durationSeconds = KelimeAviEngine.defaultDurationSeconds;
  bool _odaKuruluyor = false;
  bool _soloAciliyor = false;

  KelimeAviOptions get _options => KelimeAviOptions(
        language: _language,
        durationSeconds: _durationSeconds,
      );

  String get _aktifOyuncuAdi =>
      widget.oyuncuAdi.trim().isEmpty ? 'Misafir' : widget.oyuncuAdi.trim();

  @override
  void initState() {
    super.initState();
    if (_aktifOyuncuAdi != 'Misafir') {
      GlobalSocialService.instance.start(_aktifOyuncuAdi);
    }
    final initialRoom = widget.initialRoom;
    final dictionary = initialRoom?.kelimeAviDictionary;
    if (initialRoom != null && dictionary != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _beklemeOdasiDialog(
            odaKodu: initialRoom.code,
            isHost: initialRoom.isHost,
            dictionary: dictionary,
          );
        }
      });
    }
  }

  Future<void> _soloBaslat() async {
    if (_soloAciliyor) return;
    _soloAciliyor = true;

    if (!await waitForAdBreak(context) || !mounted) {
      _soloAciliyor = false;
      return;
    }

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          const Center(child: CircularProgressIndicator(color: _anaTeal)),
    );

    try {
      final dictionary = await KelimeAviDictionary.prepare(_options);
      if (!mounted) return;
      Navigator.pop(context);
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => KelimeAviSoloPage(
            oyuncuAdi: _aktifOyuncuAdi,
            dictionary: dictionary,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_ui.connectionFailed),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      _soloAciliyor = false;
    }
  }

  Future<void> _arkadaslikIstegiGonder(String hedefIsim) async {
    final temizHedef = hedefIsim.trim();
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

      final istekId = '${_aktifOyuncuAdi}_$temizHedef';
      await firestore.collection('arkadas_istekleri').doc(istekId).set({
        'gonderen': _aktifOyuncuAdi,
        'alici': temizHedef,
        'durum': 'bekliyor',
        'tarih': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_ui.requestSent(temizHedef)),
            backgroundColor: _anaTeal,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_ui.inviteFailed)),
        );
      }
    }
  }

  Future<void> _arkadaslaOynaSecenekleriGoster() async {
    final arkadasCtrl = TextEditingController();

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
                _s.arenaTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: _koyuTeal,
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
                          backgroundColor: _anaTeal,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () {
                          Navigator.pop(sheetCtx);
                          _yeniOdaKur();
                        },
                        icon: const Icon(Icons.add_circle_outline_rounded,
                            size: 20),
                        label: Text(
                          _s.createRoom,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _anaTeal,
                          side: const BorderSide(color: _anaTeal, width: 1.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () {
                          Navigator.pop(sheetCtx);
                          _odaKoduIleKatilDialog();
                        },
                        icon: const Icon(Icons.login_rounded, size: 20),
                        label: Text(
                          _s.joinByCode,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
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
                          fillColor: _zeminTeal,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: _kenarTeal),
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
                            borderRadius: BorderRadius.circular(14),
                          ),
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
                        label: Text(
                          _ui.sendRequest,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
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
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: _koyuTeal,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 258,
                child: OnlineFriendInvitePicker(
                  player: _aktifOyuncuAdi,
                  accent: _anaTeal,
                  onInvite: (recipients) => Navigator.pop(sheetCtx, recipients),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || davetliler == null) return;
    await _yeniOdaKur(davetliler: davetliler);
  }

  Future<void> _yeniOdaKur({List<String> davetliler = const []}) async {
    if (_odaKuruluyor) return;
    _odaKuruluyor = true;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          const Center(child: CircularProgressIndicator(color: _anaTeal)),
    );

    try {
      final dictionary = await KelimeAviDictionary.prepare(_options);
      final odaKodu = await MultiplayerRooms.create(
        host: _aktifOyuncuAdi,
        gameType: KelimeAviRoomConfig.gameType,
        language: dictionary.options.language.name,
        invitees: davetliler,
        kelimeAvi: dictionary.config,
      );

      if (!mounted) return;
      Navigator.pop(context);
      _beklemeOdasiDialog(
        odaKodu: odaKodu,
        isHost: true,
        dictionary: dictionary,
      );
    } catch (_) {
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
    final kodCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          _s.joinRoomTitle,
          style: const TextStyle(fontWeight: FontWeight.w900, color: _koyuTeal),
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
            fillColor: _zeminTeal,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: _kenarTeal),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(_s.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _anaTeal),
            onPressed: () async {
              final girilenKod = kodCtrl.text.trim();
              if (girilenKod.length != 4) return;
              if (!await waitForAdBreak(dialogCtx) || !dialogCtx.mounted) {
                return;
              }
              Navigator.pop(dialogCtx);
              await _odayaBaglan(girilenKod);
            },
            child: Text(_s.join),
          ),
        ],
      ),
    );
  }

  Future<void> _odayaBaglan(String odaKodu) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          const Center(child: CircularProgressIndicator(color: _anaTeal)),
    );

    try {
      final room = await MultiplayerRooms.join(
        code: odaKodu,
        player: _aktifOyuncuAdi,
        language: _language.name,
        expectedGame: KelimeAviRoomConfig.gameType,
      );
      if (!mounted) return;
      Navigator.pop(context);
      _beklemeOdasiDialog(
        odaKodu: room.code,
        isHost: room.isHost,
        dictionary: room.kelimeAviDictionary!,
      );
    } catch (error) {
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is RoomException ? error.message : _ui.connectionFailed,
          ),
        ),
      );
    }
  }

  Future<void> _whatsappDavetGonder(String odaKodu) {
    return shareRoomInviteOnWhatsApp(
      context,
      roomInviteMessage(_ui.invitation(_s.title, odaKodu), odaKodu),
    );
  }

  void _beklemeOdasiDialog({
    required String odaKodu,
    required bool isHost,
    required KelimeAviDictionary dictionary,
  }) {
    var gecisYapildi = false;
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
          final oyuncular =
              List<String>.from(data['oyuncular'] ?? [_aktifOyuncuAdi]);
          final durum = (data['durum'] ?? 'BEKLENIYOR').toString();
          final isCurrentHost =
              (data['kurucu'] ?? (isHost ? _aktifOyuncuAdi : '')) ==
                  _aktifOyuncuAdi;

          final matchId = data['macId'];
          if (durum == 'BASLADI' && matchId is String && !gecisYapildi) {
            gecisYapildi = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!dialogCtx.mounted || !mounted) return;
              Navigator.pop(dialogCtx);
              Navigator.push(
                this.context,
                MaterialPageRoute(
                  builder: (_) => KelimeAviArenaPage(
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

          final canStart = oyuncular.length >= 2 &&
              dictionary.config.allowsPlay(data, oyuncular);

          return AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
            title: Text(
              _ui.roomTitle(oyuncular.length),
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontWeight: FontWeight.w900, color: _koyuTeal),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${dictionary.options.language.label} · '
                    '${_s.secondsShort(dictionary.options.durationSeconds)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _koyuTeal,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _ui.shareCodeInstructions,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13, color: Colors.black54),
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: odaKodu));
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        SnackBar(
                          content: Text(_s.roomCodeCopied),
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 10),
                      decoration: BoxDecoration(
                        color: _acikTeal,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _anaTeal, width: 1.5),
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
                              color: _koyuTeal,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.copy_rounded,
                              color: _anaTeal, size: 20),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF15803D),
                          side: const BorderSide(color: Color(0xFF22C55E)),
                        ),
                        onPressed: () => _whatsappDavetGonder(odaKodu),
                        icon: const Icon(Icons.chat_rounded, size: 18),
                        label: const Text('WhatsApp'),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _anaTeal,
                          side: const BorderSide(color: _anaTeal),
                        ),
                        onPressed: () => shareRoomInvite(
                          context,
                          roomInviteMessage(
                            _ui.invitation(_s.title, odaKodu),
                            odaKodu,
                          ),
                        ),
                        icon: const Icon(Icons.share_rounded, size: 18),
                        label: Text(_s.t('Paylaş', 'Share', 'Teilen', 'Compartir')),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: [
                      for (final p in oyuncular)
                        Chip(
                          backgroundColor: _zeminTeal,
                          side: const BorderSide(color: _kenarTeal),
                          avatar: Icon(
                            p == data['kurucu']
                                ? Icons.star_rounded
                                : Icons.person_rounded,
                            size: 16,
                            color: _anaTeal,
                          ),
                          label: Text(
                            p,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: _koyuTeal,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (oyuncular.length < 2)
                    Text(
                      _s.waitingForPlayers,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    )
                  else if (!isCurrentHost)
                    Text(
                      _s.waitingHost,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _anaTeal,
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  await MultiplayerRooms.leaveWaiting(odaKodu, _aktifOyuncuAdi);
                  if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                },
                child: Text(_s.leave),
              ),
              if (isCurrentHost)
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: _anaTeal),
                  onPressed: canStart
                      ? () async {
                          try {
                            await MultiplayerRooms.start(
                              odaKodu,
                              _aktifOyuncuAdi,
                              kelimeAvi: dictionary,
                            );
                          } catch (error) {
                            if (mounted) {
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    error is RoomException
                                        ? error.message
                                        : _ui.connectionFailed,
                                  ),
                                ),
                              );
                            }
                          }
                        }
                      : null,
                  child: Text(_s.startGame),
                ),
            ],
          );
        },
      ),
    ).whenComplete(presence.dispose);
  }

  void _nasilOynanirDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          _s.howToPlayTitle,
          style: const TextStyle(fontWeight: FontWeight.w900, color: _koyuTeal),
        ),
        content: Text(
          _s.howToPlayBody,
          style: const TextStyle(height: 1.45, fontSize: 14),
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _anaTeal),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _zeminTeal,
      bottomNavigationBar:
          const SafeArea(top: false, child: BottomBannerAdWidget()),
      appBar: AppBar(
        title: Text(
          _s.title,
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        backgroundColor: _anaTeal,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _nasilOynanirDialog,
            icon: const Icon(Icons.help_outline_rounded),
          ),
          IconButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    KelimeAviLeaderboardPage(oyuncuAdi: _aktifOyuncuAdi),
              ),
            ),
            icon: const Icon(Icons.leaderboard_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF00A896), _canliTeal, Color(0xFF38B000)],
                    ),
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: [
                      BoxShadow(
                        color: _anaTeal.withValues(alpha: 0.25),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.grid_4x4_rounded,
                          color: Colors.white, size: 52),
                      const SizedBox(height: 8),
                      Text(
                        _s.title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _s.menuSubtitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: _kenarTeal),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_s.durationLabel} · ${_language.label}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: _koyuTeal,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (final sec in KelimeAviEngine.allowedDurations)
                            Expanded(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                child: ChoiceChip(
                                  label: Center(
                                    child: Text(
                                      _s.secondsShort(sec),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: _durationSeconds == sec
                                            ? Colors.white
                                            : _koyuTeal,
                                      ),
                                    ),
                                  ),
                                  selected: _durationSeconds == sec,
                                  selectedColor: _anaTeal,
                                  backgroundColor: _zeminTeal,
                                  showCheckmark: false,
                                  onSelected: (_) =>
                                      setState(() => _durationSeconds = sec),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _MenuActionCard(
                  icon: Icons.play_circle_fill_rounded,
                  title: _s.soloButton,
                  subtitle: _s.soloSubtitle,
                  accent: _anaTeal,
                  dark: _koyuTeal,
                  light: _acikTeal,
                  onTap: _soloBaslat,
                ),
                const SizedBox(height: 12),
                _MenuActionCard(
                  icon: Icons.groups_rounded,
                  title: _s.friendsButton,
                  subtitle: _s.friendsSubtitle,
                  accent: const Color(0xFF0284C7),
                  dark: const Color(0xFF0C4A6E),
                  light: const Color(0xFFE0F2FE),
                  onTap: _arkadaslaOynaSecenekleriGoster,
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: _kenarTeal),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.emoji_events_rounded,
                              color: _anaTeal, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _s.leaderboardTitle,
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                color: _koyuTeal,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => KelimeAviLeaderboardPage(
                                  oyuncuAdi: _aktifOyuncuAdi,
                                ),
                              ),
                            ),
                            child: Text(_s.t('Tümünü Gör', 'See all', 'Alle anzeigen', 'Ver todo')),
                          ),
                        ],
                      ),
                      StreamBuilder<QuerySnapshot>(
                        stream: GameLeaderboard.kelimeAvi
                            .scores(_language)
                            .orderBy('toplamPuan', descending: true)
                            .limit(5)
                            .snapshots(),
                        builder: (context, snap) {
                          final docs = snap.data?.docs ?? const [];
                          if (docs.isEmpty) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                _ui.noScores,
                                style: const TextStyle(
                                    color: Colors.black54, fontSize: 13),
                              ),
                            );
                          }
                          return Column(
                            children: [
                              for (var i = 0; i < docs.length; i++)
                                Builder(
                                  builder: (context) {
                                    final d = docs[i].data()
                                        as Map<String, dynamic>;
                                    final name =
                                        (d['oyuncuAdi'] ?? docs[i].id)
                                            .toString();
                                    final score =
                                        (d['toplamPuan'] as num?)?.toInt() ?? 0;
                                    return ListTile(
                                      dense: true,
                                      contentPadding: EdgeInsets.zero,
                                      leading: Text(
                                        i == 0
                                            ? '🥇'
                                            : (i == 1
                                                ? '🥈'
                                                : (i == 2 ? '🥉' : '${i + 1}')),
                                        style: const TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w800),
                                      ),
                                      title: Text(
                                        name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: _koyuTeal,
                                        ),
                                      ),
                                      trailing: Text(
                                        '$score',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          color: _anaTeal,
                                          fontSize: 16,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuActionCard extends StatelessWidget {
  const _MenuActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.dark,
    required this.light,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final Color dark;
  final Color light;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: accent.withValues(alpha: 0.35), width: 1.5),
          ),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: light,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: accent, size: 32),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: dark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.black54,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: accent, size: 28),
            ],
          ),
        ),
      ),
    );
  }
}
