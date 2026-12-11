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
import 'harf_al_solo_page.dart';
import 'harf_al_arena_page.dart';
import 'harf_al_leaderboard_page.dart';
import 'harf_al_dictionary.dart';

class HarfAlMenuPage extends StatefulWidget {
  static const webSoloPath = '/harf-al';

  final String oyuncuAdi;
  final int yuzIndex;
  final int aksesuarIndex;
  final int renkIndex;
  final RoomMembership? initialRoom;
  final bool soloOnly;

  const HarfAlMenuPage({
    super.key,
    required this.oyuncuAdi,
    required this.yuzIndex,
    required this.aksesuarIndex,
    required this.renkIndex,
    this.initialRoom,
  }) : soloOnly = false;

  const HarfAlMenuPage.solo({super.key})
      : oyuncuAdi = 'Misafir',
        yuzIndex = 0,
        aksesuarIndex = 0,
        renkIndex = 0,
        initialRoom = null,
        soloOnly = true;

  @override
  State<HarfAlMenuPage> createState() => _HarfAlMenuPageState();
}

class _HarfAlMenuPageState extends State<HarfAlMenuPage> {
  GameUiText get _ui => GameUiText.of(context);

  String _text(String tr, String en, String de, String es) =>
      DatabaseLanguage.fromCode(Localizations.localeOf(context).languageCode)
          .text(tr, en, de, es);
  // Harf Al Canlı Mavi Renk Paleti
  static const Color anaMavi = Color(0xFF1E88E5);
  static const Color koyuMavi = Color(0xFF0D47A1);
  static const Color canliMavi = Color(0xFF42A5F5);
  static const Color acikMavi = Color(0xFFE3F2FD);
  static const Color zeminMavi = Color(0xFFF3F8FE);
  static const Color kenarMavi = Color(0xFFBBDEFB);
  DatabaseLanguage get _language =>
      DatabaseLanguage.fromCode(Localizations.localeOf(context).languageCode);
  DatabaseDifficulty _difficulty = DatabaseDifficulty.easy;
  HarfAlOptions get _options =>
      HarfAlOptions(language: _language, difficulty: _difficulty);

  String get _aktifOyuncuAdi =>
      widget.oyuncuAdi.trim().isEmpty ? 'Misafir' : widget.oyuncuAdi.trim();

  @override
  void initState() {
    super.initState();
    if (_aktifOyuncuAdi != 'Misafir') {
      GlobalSocialService.instance.start(_aktifOyuncuAdi);
    }
    final initialRoom = widget.initialRoom;
    if (initialRoom != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          final dictionary = initialRoom.harfAlDictionary;
          if (dictionary != null) {
            _beklemeOdasiDialog(
              odaKodu: initialRoom.code,
              isHost: initialRoom.isHost,
              dictionary: dictionary,
            );
          }
        }
      });
    }
  }

  // ==========================================================================
  // ARKADAŞLIK İSTEĞİ GÖNDERME & CEVAPLAMA
  // ==========================================================================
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
            backgroundColor: anaMavi,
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
              backgroundColor: anaMavi,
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

  // ==========================================================================
  // SOSYAL BOTTOM SHEET (ODA KUR + KODLA KATIL + ÇEVRİMİÇİ ARKADAŞ DAVETİ)
  // ==========================================================================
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
                  color: koyuMavi,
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
                          backgroundColor: anaMavi,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () {
                          Navigator.pop(sheetCtx);
                          _yeniHarfAlOdasiKur();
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
                          foregroundColor: anaMavi,
                          side: const BorderSide(color: anaMavi, width: 1.5),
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
                          fillColor: zeminMavi,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: kenarMavi),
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
                    color: koyuMavi,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 258,
                child: OnlineFriendInvitePicker(
                  player: _aktifOyuncuAdi,
                  accent: anaMavi,
                  onInvite: (recipients) => Navigator.pop(sheetCtx, recipients),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || davetliler == null) return;
    await _yeniHarfAlOdasiKur(davetliler: davetliler);
  }

  Future<void> _whatsappDavetGonder(String odaKodu) {
    return shareRoomInviteOnWhatsApp(context, roomInviteMessage(
      _ui.invitation(_text('Harf Al', 'Letter Quiz', 'Buchstabenquiz', 'Concurso de letras'), odaKodu), odaKodu,
    ));
  }

  Future<void> _yeniHarfAlOdasiKur({List<String> davetliler = const []}) async {

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
      const Center(child: CircularProgressIndicator(color: anaMavi)),
    );

    try {
      final dictionary = await HarfAlDictionary.prepare(_options);
      final odaKodu = await MultiplayerRooms.create(
        host: _aktifOyuncuAdi,
        gameType: HarfAlRoomConfig.gameType,
        language: dictionary.options.language.name,
        invitees: davetliler,
        harfAl: dictionary,
      );

      if (!mounted) return;
      Navigator.pop(context);
      _beklemeOdasiDialog(
          odaKodu: odaKodu, isHost: true, dictionary: dictionary);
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
          _text('Odaya Katıl', 'Join room', 'Raum beitreten', 'Unirse a la sala'),
          style: const TextStyle(fontWeight: FontWeight.w900, color: koyuMavi),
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
            fillColor: zeminMavi,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: kenarMavi),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(_text('İptal', 'Cancel', 'Abbrechen', 'Cancelar')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: anaMavi),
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
      const Center(child: CircularProgressIndicator(color: anaMavi)),
    );

    try {
      final room = await MultiplayerRooms.join(
        code: odaKodu,
        player: _aktifOyuncuAdi,
        language: _language.name,
        expectedGame: HarfAlRoomConfig.gameType,
      );
      if (!mounted) return;
      Navigator.pop(context);
      _beklemeOdasiDialog(odaKodu: room.code, isHost: room.isHost,
          dictionary: room.harfAlDictionary!);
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
    required HarfAlDictionary dictionary,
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
                  builder: (_) => HarfAlArenaPage(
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
                  fontWeight: FontWeight.w900, color: koyuMavi),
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
                      color: acikMavi,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: anaMavi, width: 1.5),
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
                            color: koyuMavi,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Icon(Icons.copy_rounded,
                            color: anaMavi, size: 22),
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
                    backgroundColor: acikMavi,
                    label: Text(p,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: koyuMavi)),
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
                              harfAl: dictionary);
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

  // ==========================================================================
  // ANA EKRAN GÖRÜNÜMÜ
  // ==========================================================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const SafeArea(top: false, child: BottomBannerAdWidget()),
      backgroundColor: zeminMavi,
      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        title: Text(
          _text('Harf Al', 'Letter Quiz', 'Buchstabenquiz', 'Concurso de letras'),
          style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.3),
        ),
        backgroundColor: anaMavi,
        foregroundColor: Colors.white,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              acikMavi,
              zeminMavi,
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
                        color: kenarMavi,
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: koyuMavi.withValues(alpha: 0.10),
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
                              colors: [canliMavi, koyuMavi],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: anaMavi.withValues(alpha: 0.25),
                                blurRadius: 12,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.abc_rounded,
                            size: 62,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (!widget.soloOnly)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: acikMavi,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _text('KELİME YARIŞMASI ARENASI', 'WORD QUIZ', 'WORTQUIZ', 'CONCURSO DE PALABRAS'),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.1,
                              color: anaMavi,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _ui.welcome(_aktifOyuncuAdi),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.w800,
                            color: koyuMavi,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _text('14 soruda 4 harften 10 harfe yüksel; takıldığın yerde harf al, süreyi durdurup cevabı yapıştır!', 'Solve 14 clues for words of four to ten letters. Reveal a letter if you get stuck.', 'Löse 14 Hinweise für Wörter mit vier bis zehn Buchstaben. Decke bei Bedarf einen Buchstaben auf.', 'Resuelve 14 pistas de palabras de cuatro a diez letras. Revela una letra si te atascas.'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.4,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        const SizedBox(height: 14),
                        if (!widget.soloOnly)
                        StreamBuilder<DocumentSnapshot>(
                          stream: GameLeaderboard.harfAl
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
                                color: zeminMavi,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: kenarMavi),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                MainAxisAlignment.spaceAround,
                                children: [
                                  Column(
                                    children: [
                                      Text(
                                        _text('Tek Kişilik', 'Solo', 'Einzelspiel', 'Individual'),
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        '$solo',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w900,
                                          color: koyuMavi,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Column(
                                    children: [
                                      Text(
                                        _text('Çoklu', 'Multiplayer', 'Mehrspieler', 'Multijugador'),
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        '$pvp',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w900,
                                          color: koyuMavi,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Column(
                                    children: [
                                      Text(
                                        _text('Toplam', 'Total', 'Gesamt', 'Total'),
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        '$toplam',
                                        style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w900,
                                          color: anaMavi,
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
                    decoration: InputDecoration(labelText: _text('Zorluk', 'Difficulty', 'Schwierigkeit', 'Dificultad')),
                    items: [
                      for (final difficulty in HarfAlOptions.difficulties)
                        DropdownMenuItem(
                          value: difficulty,
                          child: Text(difficulty.label(_language)),
                        ),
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
                        colors: [canliMavi, koyuMavi],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: anaMavi.withValues(alpha: 0.35),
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
                              HarfAlSoloPage(oyuncuAdi: _aktifOyuncuAdi, options: _options),
                        ),
                      ),
                      icon: const Icon(Icons.play_arrow_rounded, size: 28),
                      label: Text(
                        _text('Tek Başına Oyna', 'Play solo', 'Allein spielen', 'Jugar en solitario'),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ),
                  if (!widget.soloOnly) ...[
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: anaMavi,
                        side: const BorderSide(color: anaMavi, width: 1.8),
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
                        foregroundColor: koyuMavi,
                        backgroundColor: acikMavi,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              HarfAlLeaderboardPage(oyuncuAdi: _aktifOyuncuAdi),
                        ),
                      ),
                      icon: const Icon(
                        Icons.emoji_events_rounded,
                        color: Color(0xFFF59E0B),
                        size: 24,
                      ),
                      label: Text(
                        _text('Liderlik Tablosu', 'Leaderboard', 'Bestenliste', 'Clasificación'),
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
