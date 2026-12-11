// ==========================================
// BÖLÜM 1: KÜTÜPHANELER VE İÇE AKTARMALAR (IMPORTS)
// ==========================================
import 'dart:async';
import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../widgets/game_ui_text.dart';
import '../ad_service.dart';
import '../database/database_manager.dart';
import '../services/play_time_ad_gate.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/online_friend_invite_picker.dart';
import '../database_helper.dart';
import '../services/global_social_service.dart';
import '../services/multiplayer_rooms.dart';
import '../services/room_invites.dart';
import '../widgets/arena_lobby_dialog.dart';
import 'kelime_islem_solo_page.dart';
import 'kelime_islem_arena_page.dart';
import 'kelime_islem_leaderboard_page.dart';
import 'kelime_islem_dictionary.dart';
// ============================================================================
// BÖLÜM 1 SONU
// ============================================================================

// ==========================================
// BÖLÜM 2: BİR KELİME BİR İŞLEM MENÜ SAYFASI (STATEFUL WIDGET)
// ==========================================
class KelimeIslemMenuPage extends StatefulWidget {
  final String oyuncuAdi;
  final int yuzIndex;
  final int aksesuarIndex;
  final int renkIndex;
  final RoomMembership? initialRoom;

  const KelimeIslemMenuPage({
    super.key,
    required this.oyuncuAdi,
    required this.yuzIndex,
    required this.aksesuarIndex,
    required this.renkIndex,
    this.initialRoom,
  });

  @override
  State<KelimeIslemMenuPage> createState() => _KelimeIslemMenuPageState();
}
// ============================================================================
// BÖLÜM 2 SONU
// ============================================================================

// ==========================================
// BÖLÜM 3: MENÜ DURUM YÖNETİMİ, ARKADAŞ İSTEĞİ VE 2-10 KİŞİLİK ODA
// ==========================================
class _KelimeIslemMenuPageState extends State<KelimeIslemMenuPage> {
  GameUiText get _ui => GameUiText.of(context);

  AppLocalizations get _l10n => AppLocalizations.of(context)!;
  DatabaseLanguage get _language =>
      DatabaseLanguage.fromCode(Localizations.localeOf(context).languageCode);
  DatabaseDifficulty _difficulty = DatabaseDifficulty.easy;
  KelimeIslemOptions get _options =>
      KelimeIslemOptions(language: _language, difficulty: _difficulty);
  // --------------------------------------------------------------------------
  // ALT BÖLÜM 3.1: DURUM DEĞİŞKENLERİ VE BAŞLATMA
  // --------------------------------------------------------------------------
  String get _aktifOyuncuAdi =>
      widget.oyuncuAdi.trim().isEmpty ? 'Misafir' : widget.oyuncuAdi.trim();

  @override
  void initState() {
    super.initState();
    GlobalSocialService.instance.start(_aktifOyuncuAdi);
    final initialRoom = widget.initialRoom;
    final dictionary = initialRoom?.kelimeIslemDictionary;
    if (initialRoom != null && dictionary != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _beklemeOdasiDialog(initialRoom.code, dictionary);
        }
      });
    }
  }
  // --------------------------------------------------------------------------
  // ALT BÖLÜM 3.1 SONU
  // --------------------------------------------------------------------------

  // --------------------------------------------------------------------------
  // ALT BÖLÜM 3.2: ARKADAŞ İSTEĞİ, ARKADAŞ LİSTESİ, 2-10 KİŞİLİK ODA VE WHATSAPP
  // --------------------------------------------------------------------------
  Future<void> _arkadaslikIstegiGonder(String hedefIsim) async {
    final String temizHedef = hedefIsim.trim();
    if (_aktifOyuncuAdi == 'Misafir' || temizHedef.isEmpty) return;

    if (temizHedef.toLowerCase() == _aktifOyuncuAdi.toLowerCase()) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(_ui.selfInvite)),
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

      final bekleyen = await firestore
          .collection('arkadaslik_istekleri')
          .where('gonderen', isEqualTo: _aktifOyuncuAdi)
          .where('alici', isEqualTo: temizHedef)
          .where('durum', isEqualTo: 'bekliyor')
          .get();

      if (bekleyen.docs.isNotEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content:
                Text(_ui.pendingRequest(temizHedef))),
          );
        }
        return;
      }

      await firestore.collection('arkadaslik_istekleri').add({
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
            backgroundColor: Colors.green,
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

  Future<void> _arkadaslikIstegiCevapla(
      String docId, String gonderen, bool kabul) async {
    final firestore = FirebaseFirestore.instance;
    try {
      if (kabul) {
        await Future.wait([
          firestore.collection('arkadaslar').doc(_aktifOyuncuAdi).set({
            'liste': FieldValue.arrayUnion([gonderen]),
          }, SetOptions(merge: true)),
          firestore.collection('arkadaslar').doc(gonderen).set({
            'liste': FieldValue.arrayUnion([_aktifOyuncuAdi]),
          }, SetOptions(merge: true)),
          firestore.collection('arkadaslik_istekleri').doc(docId).delete(),
        ]);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_ui.friendAdded(gonderen)),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        await firestore.collection('arkadaslik_istekleri').doc(docId).delete();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_ui.actionFailed)),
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
                _ui.playWithFriends,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF0F3D3E),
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
                          backgroundColor: const Color(0xFF00897B),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () {
                          Navigator.pop(sheetCtx);
                          _yeniKelimeIslemOdasiKur();
                        },
                        icon: const Icon(Icons.add_circle_outline_rounded,
                            size: 20),
                        label: Text(_ui.createRoom,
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
                          foregroundColor: const Color(0xFF00897B),
                          side: const BorderSide(
                              color: Color(0xFF00897B), width: 1.5),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () {
                          Navigator.pop(sheetCtx);
                          _odaKoduIleKatilDialog();
                        },
                        icon: const Icon(Icons.login_rounded, size: 20),
                        label: Text(_ui.joinByCode,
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
                        decoration: InputDecoration(
                          hintText: _ui.friendName,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          filled: true,
                          fillColor: const Color(0xFFF2FBF9),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide:
                            const BorderSide(color: Color(0xFF80CBC4)),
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
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('arkadaslik_istekleri')
                      .where('alici', isEqualTo: _aktifOyuncuAdi)
                      .where('durum', isEqualTo: 'bekliyor')
                      .snapshots(),
                  builder: (context, reqSnap) {
                    final istekler = reqSnap.data?.docs ?? [];
                    if (istekler.isEmpty) return const SizedBox.shrink();

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 14),
                        Text(
                          _ui.incomingRequests(istekler.length),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF16A34A),
                          ),
                        ),
                        const SizedBox(height: 6),
                        ...istekler.map((doc) {
                          final d = doc.data() as Map;
                          final gonderen = (d['gonderen'] ?? '').toString();
                          return Card(
                            color: const Color(0xFFF0FDF4),
                            margin: const EdgeInsets.only(bottom: 6),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: const BorderSide(color: Color(0xFF86EFAC)),
                            ),
                            child: ListTile(
                              dense: true,
                              title: Text(
                                gonderen,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w900),
                              ),
                              subtitle:
                              Text(_ui.sentFriendRequest),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.check_circle_rounded,
                                        color: Colors.green, size: 28),
                                    onPressed: () => _arkadaslikIstegiCevapla(
                                        doc.id, gonderen, true),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.cancel_rounded,
                                        color: Colors.redAccent, size: 28),
                                    onPressed: () => _arkadaslikIstegiCevapla(
                                        doc.id, gonderen, false),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                    );
                  },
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
                    color: Color(0xFF0F3D3E),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 258,
                child: OnlineFriendInvitePicker(
                  player: _aktifOyuncuAdi,
                  accent: const Color(0xFF00897B),
                  onInvite: (recipients) => Navigator.pop(sheetCtx, recipients),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || davetliler == null) return;
    await _yeniKelimeIslemOdasiKur(davetliler: davetliler);
  }

  Future<void> _whatsappDavetGonder(String odaKodu) {
    return shareRoomInviteOnWhatsApp(
      context,
      roomInviteMessage(_ui.invitation(_l10n.kelimeIslemTitle, odaKodu), odaKodu),
      failureMessage: _l10n.kelimeIslemShareFailed,
    );
  }

  Future<void> _yeniKelimeIslemOdasiKur({List<String> davetliler = const []}) async {

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
          child: CircularProgressIndicator(color: Color(0xFF00897B))),
    );

    try {
      final dictionary = await KelimeIslemDictionary.prepare(_options);
      final odaKodu = await MultiplayerRooms.create(
        host: _aktifOyuncuAdi,
        gameType: KelimeIslemRoomConfig.gameType,
        language: dictionary.options.language.name,
        invitees: davetliler,
        kelimeIslem: dictionary.config,
      );

      if (!mounted) return;
      Navigator.pop(context);
      _beklemeOdasiDialog(odaKodu, dictionary);
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_ui.createRoomFailed),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  void _odaKoduIleKatilDialog() {
    final TextEditingController kodCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          _ui.joinRoom,
          style:
          TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF0F3D3E)),
        ),
        content: TextField(
          controller: kodCtrl,
          keyboardType: TextInputType.number,
          maxLength: 4,
          textAlign: TextAlign.center,
          style: const TextStyle(
              fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: 6),
          decoration: InputDecoration(
            hintText: '0000',
            counterText: '',
            filled: true,
            fillColor: const Color(0xFFF2FBF9),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0xFF80CBC4)),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(_l10n.cancelButton),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF00897B)),
            onPressed: () async {
              final String girilenKod = kodCtrl.text.trim();
              if (girilenKod.length != 4) return;
              if (!await waitForAdBreak(dialogCtx) || !dialogCtx.mounted) return;
              Navigator.pop(dialogCtx);
              await _odayaBaglan(girilenKod);
            },
            child: Text(_l10n.joinButton),
          ),
        ],
      ),
    );
  }

  Future<void> _odayaBaglan(String odaKodu) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
          child: CircularProgressIndicator(color: Color(0xFF00897B))),
    );

    try {
      final room = await MultiplayerRooms.join(
        code: odaKodu,
        player: _aktifOyuncuAdi,
        language: _language.name,
        expectedGame: KelimeIslemRoomConfig.gameType,
      );
      if (!mounted) return;
      Navigator.pop(context);
      _beklemeOdasiDialog(room.code, room.kelimeIslemDictionary!);
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_ui.connectionFailed)),
      );
    }
  }

  Future<void> _beklemeOdasiDialog(
      String odaKodu, KelimeIslemDictionary dictionary) async {
    final isHost = await showArenaLobbyDialog(
      context: context,
      roomCode: odaKodu,
      player: _aktifOyuncuAdi,
      lobbyBuilder: (dialogCtx, oyuncular, isCurrentHost) => AlertDialog(
        scrollable: true,
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        title: Text(
          _ui.roomTitle(oyuncular.length),
          textAlign: TextAlign.center,
          style: const TextStyle(
              fontWeight: FontWeight.w900, color: Color(0xFF0F3D3E)),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${dictionary.options.language.label} · '
                '${dictionary.options.difficulty.label(_language)}',
                textAlign: TextAlign.center),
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
                    content: Text(_l10n.roomCodeCopied),
                    duration: const Duration(seconds: 1),
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F7F1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: const Color(0xFF00897B), width: 1.5),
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
                        color: Color(0xFF00695C),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Icon(Icons.copy_rounded,
                        color: Color(0xFF00897B), size: 22),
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
                  _l10n.kelimeIslemInviteOnWhatsApp,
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
                backgroundColor: const Color(0xFFD1F2EB),
                label: Text(p == 'Misafir' ? _l10n.kelimeIslemGuest : p,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF00695C))),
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
                          kelimeIslem: dictionary);
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(content: Text(_ui.startFailed)),
                        );
                      }
                    }
                  }
                      : null,
                  icon: const Icon(Icons.rocket_launch_rounded),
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
              Text(_l10n.kelimeIslemWaitingForHost,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              try {
                await MultiplayerRooms.leaveWaiting(odaKodu, _aktifOyuncuAdi);
                if (dialogCtx.mounted &&
                    ModalRoute.isCurrentOf(dialogCtx) == true) {
                  Navigator.pop(dialogCtx);
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    SnackBar(content: Text(_ui.leaveFailed)),
                  );
                }
              }
            },
            child: Text(
              _l10n.kelimeIslemLeaveRoom,
              style: const TextStyle(
                  color: Colors.redAccent, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
    if (!mounted || isHost == null) return;
    final String matchId;
    try {
      final room = await FirebaseFirestore.instance.collection('odalar').doc(odaKodu).get(
          const GetOptions(source: Source.server));
      final data = room.data();
      final id = data?['macId'];
      if (id is! String || data == null ||
          !MultiplayerRooms.activePlayers(data).contains(_aktifOyuncuAdi) ||
          !dictionary.config.allowsPlay(data, MultiplayerRooms.activePlayers(data))) {
        throw RoomException(_l10n.kelimeIslemRoomPackError);
      }
      matchId = id;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(_l10n.kelimeIslemRoomPackError)));
      }
      return;
    }
    if (!mounted) return;
    await Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) => KelimeIslemArenaPage(
        odaKodu: odaKodu,
        oyuncuAdi: _aktifOyuncuAdi,
        isHost: isHost,
        matchId: matchId,
        dictionary: dictionary,
      ),
    ));
    if (mounted) setState(() {});
  }
  // --------------------------------------------------------------------------
  // ALT BÖLÜM 3.2 SONU
  // --------------------------------------------------------------------------
// ============================================================================
// BÖLÜM 3 SONU
// ============================================================================

// ==========================================
// BÖLÜM 4: ANA EKRAN İSKELETİ (BUILD METODU)
// ==========================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const SafeArea(top: false, child: BottomBannerAdWidget()),
      backgroundColor: const Color(0xFFF2FBF9),
      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        title: Text(
          _l10n.kelimeIslemTitle,
          style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.3),
        ),
        backgroundColor: const Color(0xFF00A884),
        foregroundColor: Colors.white,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFD1F2EB),
              Color(0xFFF2FBF9),
              Color(0xFFFFFFFF),
            ],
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
                      border: Border.all(
                        color: const Color(0xFFB2DFDB),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color:
                          const Color(0xFF00695C).withValues(alpha: 0.10),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE0F7F1),
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF00897B)
                                    .withValues(alpha: 0.16),
                                blurRadius: 12,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: Image.asset(
                              'assets/logo_kelime_islem.webp',
                              width: 96,
                              height: 96,
                              fit: BoxFit.cover,
                              cacheWidth: 256,
                              cacheHeight: 256,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.calculate_rounded,
                                size: 64,
                                color: Color(0xFF00897B),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE0F7F1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _l10n.kelimeIslemArenaSubtitle,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.1,
                              color: Color(0xFF00897B),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _l10n.kelimeIslemWelcome(_aktifOyuncuAdi == 'Misafir'
                              ? _l10n.kelimeIslemGuest : _aktifOyuncuAdi),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F3D3E),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _l10n.kelimeIslemInstructions,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.4,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        const SizedBox(height: 14),
                        FutureBuilder(
                          future: DatabaseHelper.instance
                              .getKelimeIslemScoreSummary(
                            _aktifOyuncuAdi,
                            language: _language,
                          ),
                          builder: (context, snap) {
                            final d = snap.data ??
                                {'soloPuan': 0, 'pvpPuan': 0, 'toplamPuan': 0};
                            return Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                  vertical: 10, horizontal: 12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8F8F5),
                                borderRadius: BorderRadius.circular(16),
                                border:
                                Border.all(color: const Color(0xFFB2DFDB)),
                              ),
                              child: Wrap(
                                alignment: WrapAlignment.spaceAround,
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  Column(
                                    children: [
                                      Text(
                                        _ui.solo,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        '${d['soloPuan']}',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w900,
                                          color: Color(0xFF00695C),
                                        ),
                                      ),
                                    ],
                                  ),
                                  Column(
                                    children: [
                                      Text(
                                        _l10n.kelimeIslemMultiplayer,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        '${d['pvpPuan']}',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w900,
                                          color: Color(0xFF00695C),
                                        ),
                                      ),
                                    ],
                                  ),
                                  Column(
                                    children: [
                                      Text(
                                        _ui.total,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        '${d['toplamPuan']}',
                                        style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w900,
                                          color: Color(0xFF16A34A),
                                        ),
                                      ),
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
                    decoration: InputDecoration(labelText: _l10n.kelimeIslemDifficulty),
                    items: [
                      for (final difficulty in KelimeIslemOptions.difficulties)
                        DropdownMenuItem(value: difficulty,
                            child: Text(difficulty.label(_language))),
                    ],
                    onChanged: (value) => setState(() => _difficulty = value!),
                  ),
                  const SizedBox(height: 14),

                  Container(
                    width: double.infinity,
                    height: 58,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: const LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [Color(0xFF00BFA5), Color(0xFF00695C)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color:
                          const Color(0xFF00897B).withValues(alpha: 0.35),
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
                          builder: (_) => KelimeIslemSoloPage(
                            language: _language.name,
                            oyuncuAdi: _aktifOyuncuAdi,
                            options: _options,
                          ),
                        ),
                      ).then((_) {
                        if (mounted) setState(() {});
                      }),
                      icon: const Icon(Icons.play_arrow_rounded, size: 28),
                      label: Text(
                        _l10n.kelimeIslemPlaySolo,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF00897B),
                        side: const BorderSide(
                          color: Color(0xFF00897B),
                          width: 1.8,
                        ),
                        backgroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: _arkadaslaOynaSecenekleriGoster,
                      icon: const Icon(Icons.groups_rounded, size: 24),
                      label: Text(
                        _l10n.kelimeIslemPlayWithFriends,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFF00695C),
                        backgroundColor: const Color(0xFFE0F7F1),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => KelimeIslemLeaderboardPage(
                            oyuncuAdi: _aktifOyuncuAdi,
                            language: _language.name,
                          ),
                        ),
                      ),
                      icon: const Icon(
                        Icons.emoji_events_rounded,
                        color: Color(0xFFF59E0B),
                        size: 24,
                      ),
                      label: Text(
                        _ui.leaderboard,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w900,
                        ),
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
// ============================================================================
// BÖLÜM 4 SONU
// ============================================================================
}
// ============================================================================
// DOSYA SONU
// ============================================================================
