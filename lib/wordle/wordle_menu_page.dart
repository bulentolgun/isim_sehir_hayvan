import 'dart:async';
import 'package:flutter/material.dart';
import '../widgets/game_ui_text.dart';
import '../ad_service.dart';
import '../services/game_leaderboard.dart';
import '../services/play_time_ad_gate.dart';
import '../widgets/leaderboard_player_rank_banner.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../database/database_manifest.dart';
import '../widgets/online_friend_invite_picker.dart';
import '../services/global_social_service.dart';
import '../services/multiplayer_rooms.dart';
import '../services/room_invites.dart';
import '../services/room_presence.dart';
import 'wordle_solo_page.dart';
import 'wordle_pvp_page.dart';
import 'wordle_dictionary.dart';
import 'wordle_options.dart';
import 'wordle_text.dart';

class WordleMenuPage extends StatefulWidget {
  static const webSoloPath = '/wordle';

  final String oyuncuAdi;
  final int yuzIndex;
  final int aksesuarIndex;
  final int renkIndex;
  final RoomMembership? initialRoom;
  final bool soloOnly;

  const WordleMenuPage({
    super.key,
    required this.oyuncuAdi,
    required this.yuzIndex,
    required this.aksesuarIndex,
    required this.renkIndex,
    this.initialRoom,
  }) : soloOnly = false;

  const WordleMenuPage.webSolo({super.key})
      : oyuncuAdi = 'Misafir',
        yuzIndex = 0,
        aksesuarIndex = 0,
        renkIndex = 0,
        initialRoom = null,
        soloOnly = true;

  @override
  State<WordleMenuPage> createState() => _WordleMenuPageState();
}

class _WordleMenuPageState extends State<WordleMenuPage> {
  GameUiText get _ui => GameUiText.of(context);

  // Kelime Bul (Wordle) Yeşil Renk Paleti
  static const Color anaYesil = Color(0xFF2E7D32);
  static const Color koyuYesil = Color(0xFF1B5E20);
  static const Color acikYesil = Color(0xFFE8F5E9);
  static const Color zeminYesil = Color(0xFFF3FAF5);
  static const Color kenarYesil = Color(0xFFBBF7D0);

  WordleOptions _settings = const WordleOptions();
  WordleOptions get _options => _settings.copyWith(
        language: DatabaseLanguage.fromCode(Localizations.localeOf(context).languageCode),
      );
  bool _preparing = false;
  double? _downloadProgress;
  VoidCallback? _packageRetry;

  WordleText get _text => WordleText.of(context);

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
          _beklemeOdasiPenceresi(odaKodu: initialRoom.code, isHost: initialRoom.isHost,
              dictionary: initialRoom.wordleDictionary ?? const WordleDictionary.legacy());
        }
      });
    }
  }

  // ==========================================================================
  // ARKADAŞLIK İSTEĞİ GÖNDERME & CEVAPLAMA (DİĞER OYUNLARLA ORTAK SİSTEM)
  // ==========================================================================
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
            content: Text(_ui.requestSent(temizHedef)),
            backgroundColor: anaYesil,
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
              backgroundColor: anaYesil,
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
  // 1. RESİMDEKİ GİBİ TAM SOSYAL BOTTOM SHEET (ODA KUR + KODLA KATIL + ARKADAŞLAR)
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
                  color: koyuYesil,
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
                          backgroundColor: anaYesil,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () {
                          Navigator.pop(sheetCtx);
                          _odaOlustur();
                        },
                        icon: const Icon(Icons.add_circle_outline_rounded,
                            size: 20),
                        label: Text(_ui.createRoom,
                            style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: koyuYesil,
                          side: const BorderSide(color: anaYesil, width: 1.5),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () {
                          Navigator.pop(sheetCtx);
                          _odaKoduIleKatilDialog();
                        },
                        icon: const Icon(Icons.login_rounded, size: 20),
                        label: Text(_ui.joinByCode,
                            style: TextStyle(fontWeight: FontWeight.bold)),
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
                          fillColor: zeminYesil,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: kenarYesil),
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

                // Gelen Arkadaşlık İstekleri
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
                            color: anaYesil,
                          ),
                        ),
                        const SizedBox(height: 6),
                        ...istekler.map((doc) {
                          final d = doc.data() as Map;
                          final gonderen = (d['gonderen'] ?? '').toString();
                          return Card(
                            color: acikYesil,
                            margin: const EdgeInsets.only(bottom: 6),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: const BorderSide(color: kenarYesil),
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
                                    icon: const Icon(
                                        Icons.check_circle_rounded,
                                        color: Colors.green,
                                        size: 28),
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
                    color: koyuYesil,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 258,
                child: OnlineFriendInvitePicker(
                  player: _aktifOyuncuAdi,
                  accent: anaYesil,
                  onInvite: (recipients) => Navigator.pop(sheetCtx, recipients),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || davetliler == null) return;
    await _odaOlustur(davetliler: davetliler);
  }

  // ==========================================================================
  // ODA KURMA, DAVET GÖNDERME VE ODALARA KATILMA
  // ==========================================================================
  Future<void> _odaOlustur({List<String> davetliler = const []}) async {
    await _withSelectedDictionary((dictionary) async {
      final odaKodu = await MultiplayerRooms.create(
        host: _aktifOyuncuAdi,
        gameType: WordleRoomConfig.gameType,
        language: dictionary.options.language.name,
        invitees: davetliler,
        wordle: dictionary.config,
      );
      if (!mounted) return;
      _beklemeOdasiPenceresi(odaKodu: odaKodu, isHost: true, dictionary: dictionary);
    });
  }

  Future<void> _withSelectedDictionary(Future<void> Function(WordleDictionary) action) async {
    if (_preparing) return;
    setState(() {
      _preparing = true;
      _downloadProgress = null;
      _packageRetry = null;
    });
    var preparingPackage = true;
    try {
      final dictionary = await WordleRuntime.prepare(_options, onProgress: (event) {
        if (mounted) setState(() => _downloadProgress = event.percentage / 100);
      });
      preparingPackage = false;
      if (mounted) await action(dictionary);
    } catch (error) {
      debugPrint('Wordle preparation failed: $error');
      if (mounted) {
        if (preparingPackage) {
          setState(() => _packageRetry =
              () => unawaited(_withSelectedDictionary(action)));
        }
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(error is RoomException ? error.message : _text.packageError),
          backgroundColor: Colors.redAccent,
        ));
      }
    } finally {
      if (mounted) setState(() => _preparing = false);
    }
  }

  Future<void> _soloBaslat() => _withSelectedDictionary((dictionary) =>
      pushAfterAdBreak(context, MaterialPageRoute(builder: (_) =>
          WordleSoloPage(oyuncuAdi: _aktifOyuncuAdi, dictionary: dictionary))));

  void _odaKoduIleKatilDialog() {
    final TextEditingController kodCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          _text('Odaya Katıl', 'Join a room', 'Raum beitreten', 'Unirse a una sala'),
          style: const TextStyle(fontWeight: FontWeight.w900, color: koyuYesil),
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
            fillColor: zeminYesil,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: kenarYesil),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(_text('İptal', 'Cancel', 'Abbrechen', 'Cancelar')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: anaYesil),
            onPressed: () async {
              final String girilenKod = kodCtrl.text.trim();
              if (girilenKod.length != 4) return;
              if (!await waitForAdBreak(dialogCtx) || !dialogCtx.mounted) return;
              Navigator.pop(dialogCtx);
              await _odayaKatil(girilenKod);
            },
            child: Text(_text('Katıl', 'Join', 'Beitreten', 'Unirse')),
          ),
        ],
      ),
    );
  }

  Future<void> _odayaKatil(String kod) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
      const Center(child: CircularProgressIndicator(color: anaYesil)),
    );

    try {
      final room = await MultiplayerRooms.join(
        code: kod,
        player: _aktifOyuncuAdi,
        language: _options.language.name,
        expectedGame: WordleRoomConfig.gameType,
      );
      if (!mounted) return;
      Navigator.pop(context);
      _beklemeOdasiPenceresi(odaKodu: room.code, isHost: room.isHost,
          dictionary: room.wordleDictionary ?? const WordleDictionary.legacy());
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is RoomException ? e.message : _ui.connectionFailed)),
      );
    }
  }

  void _beklemeOdasiPenceresi({required String odaKodu, required bool isHost,
      required WordleDictionary dictionary}) {
    bool gecisYapildi = false;
    final invite = roomInviteMessage(_ui.invitation('Wordle', odaKodu), odaKodu);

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
          final checkedPlayers = durum == 'BASLADI' ? MultiplayerRooms.activePlayers(data) : oyuncular;
          final settingsMatch = snap.hasData && snap.data!.exists &&
              WordleRoomConfig.allowsPlay(data, dictionary.config, checkedPlayers);

          if (durum == 'BASLADI' && settingsMatch && !gecisYapildi) {
            gecisYapildi = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (dialogCtx.mounted) Navigator.pop(dialogCtx);
              Navigator.push(
                this.context,
                MaterialPageRoute(
                  builder: (_) => WordlePvpPage(
                    odaKodu: odaKodu,
                    oyuncuAdi: _aktifOyuncuAdi,
                    rakipAdi: '',
                    isHost: isCurrentHost,
                    dictionary: dictionary,
                  ),
                ),
              );
            });
          }

          return AlertDialog(
            scrollable: true,
            shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
            title: Text(
              _text('Kelime Bul Odası (${oyuncular.length}/10)', 'Wordle room (${oyuncular.length}/10)',
                  'Wordle-Raum (${oyuncular.length}/10)', 'Sala de Wordle (${oyuncular.length}/10)'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontWeight: FontWeight.w900, color: koyuYesil),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _ui.shareCodeInstructions,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: Colors.black54),
                ),
                const SizedBox(height: 12),
                if (dictionary.config != null) ...[
                  Text('${dictionary.options.language.label} · ${dictionary.options.length} · ${_difficultyName(dictionary.options.difficulty)}'),
                  const SizedBox(height: 8),
                ],
                if (durum == 'BASLADI' && !settingsMatch) Text(_text.roomMismatch),
                InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: odaKodu));
                    ScaffoldMessenger.of(this.context).showSnackBar(
                      SnackBar(
                        content: Text(_ui.codeCopied),
                        duration: Duration(seconds: 1),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 10),
                    decoration: BoxDecoration(
                      color: acikYesil,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: anaYesil, width: 1.6),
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
                            color: koyuYesil,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Icon(Icons.copy_rounded,
                            color: anaYesil, size: 22),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: anaYesil,
                      side: const BorderSide(color: anaYesil),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () => shareRoomInviteOnWhatsApp(dialogCtx, invite),
                    icon: const Icon(Icons.chat_rounded, size: 18),
                    label: Text(_ui.inviteWhatsApp),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => shareRoomInvite(dialogCtx, invite),
                  icon: const Icon(Icons.share_rounded, size: 18),
                  label: Text(_ui.sendInviteCode),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: oyuncular
                      .map((p) => Chip(
                    backgroundColor: acikYesil,
                    label: Text(
                      p,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: koyuYesil,
                      ),
                    ),
                  ))
                      .toList(),
                ),
                if (isCurrentHost) ...[
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: anaYesil),
                      onPressed: oyuncular.length >= 2 && settingsMatch
                          ? () async {
                        try {
                          if (!await waitForAdBreak(dialogCtx) || !dialogCtx.mounted) return;
                          await MultiplayerRooms.start(odaKodu, _aktifOyuncuAdi,
                              wordle: dictionary.config);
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
                            ? (settingsMatch
                                ? _text('Oyunu Başlat (${oyuncular.length} Kişi)', 'Start (${oyuncular.length} players)',
                                    'Spiel starten (${oyuncular.length} Spieler)', 'Iniciar (${oyuncular.length} jugadores)')
                                : _text.roomMismatch)
                            : _text('En az 2 kişi bekleniyor...', 'Waiting for at least 2 players…',
                                'Warte auf mindestens 2 Spieler…', 'Esperando al menos a 2 jugadores…'),
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 12),
                  Text(
                    _ui.waitingForHost,
                    textAlign: TextAlign.center,
                    style:
                    TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
                  ),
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

  void _liderlikTablosuAc() {
    final lang = _options.language;
    final collection = GameLeaderboard.wordle.scores(lang);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          '${_text('🏆 Kelime Bul (Wordle) Sıralaması', '🏆 Wordle leaderboard', '🏆 Wordle-Bestenliste', '🏆 Clasificación de Wordle')} · ${lang.label}',
          textAlign: TextAlign.center,
          style: TextStyle(
              fontWeight: FontWeight.w900, color: koyuYesil, fontSize: 17),
        ),
        content: StreamBuilder<QuerySnapshot>(
          stream: collection
              .orderBy('toplamPuan', descending: true)
              .limit(100)
              .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const SizedBox(
                height: 120,
                child: Center(child: CircularProgressIndicator(color: anaYesil)),
              );
            }
            final docs = snapshot.data!.docs;
            return SizedBox(
              width: 360,
              height: 400,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  LeaderboardPlayerRankBanner(
                    collection: collection,
                    playerName: _aktifOyuncuAdi,
                    scoreField: 'toplamPuan',
                    language: lang,
                    accentColor: anaYesil,
                    darkColor: koyuYesil,
                    lightColor: acikYesil,
                    pointsSuffix: _ui.points,
                    topDocs: docs,
                  ),
                  Expanded(
                    child: docs.isEmpty
                        ? Center(
                            child: Text(
                              _ui.noScores,
                              textAlign: TextAlign.center,
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.only(top: 6),
                            itemCount: docs.length,
                            itemBuilder: (_, i) {
                              final row = docs[i].data() as Map;
                              final madalya = i == 0
                                  ? '🥇'
                                  : (i == 1
                                      ? '🥈'
                                      : (i == 2 ? '🥉' : '${i + 1}.'));
                              final isim =
                                  (row['oyuncuAdi'] ?? docs[i].id).toString();
                              final puan =
                                  (row['toplamPuan'] as num?)?.toInt() ?? 0;
                              final mine = isim.toLowerCase() ==
                                  _aktifOyuncuAdi.toLowerCase();
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color: mine || i == 0
                                      ? acikYesil
                                      : const Color(0xFFF9FAFB),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                      color: mine ? anaYesil : kenarYesil,
                                      width: mine ? 1.6 : 1),
                                ),
                                child: Row(
                                  children: [
                                    Text(madalya,
                                        style: const TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w900)),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        isim,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                            fontWeight: mine
                                                ? FontWeight.w900
                                                : FontWeight.w800,
                                            color: koyuYesil),
                                      ),
                                    ),
                                    Text(
                                      '$puan ${_ui.points}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          color: anaYesil),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: anaYesil),
              onPressed: () => Navigator.pop(ctx),
              child: Text(_ui.close,
                  style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const SafeArea(top: false, child: BottomBannerAdWidget()),
      backgroundColor: zeminYesil,
      body: Stack(
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFDDF5E3),
                    Color(0xFFF7FCF8),
                    Color(0xFFE6F7EC),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                if (!widget.soloOnly)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Material(
                      color: Colors.white,
                      elevation: 3,
                      shadowColor: anaYesil.withValues(alpha: 0.18),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.maybePop(context),
                        child: const SizedBox(
                          width: 44,
                          height: 44,
                          child: Icon(Icons.arrow_back_rounded,
                              color: koyuYesil),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            StreamBuilder<DocumentSnapshot>(
                              stream: widget.soloOnly
                                  ? null
                                  : GameLeaderboard.wordle
                                      .scores(_options.language)
                                      .doc(_aktifOyuncuAdi)
                                      .snapshots(),
                              builder: (context, snapshot) {
                                final data =
                                    (snapshot.data?.data() as Map?) ?? {};
                                final int tekKisilik =
                                    (data['soloPuan'] as num?)?.toInt() ?? 0;
                                final int coklu =
                                    (data['pvpPuan'] as num?)?.toInt() ?? 0;
                                final int toplam =
                                    (data['toplamPuan'] as num?)?.toInt() ??
                                        (tekKisilik + coklu);

                                return Container(
                                  width: double.infinity,
                                  padding:
                                  const EdgeInsets.fromLTRB(22, 24, 22, 22),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.94),
                                    borderRadius: BorderRadius.circular(28),
                                    border: Border.all(
                                      color: anaYesil.withValues(alpha: 0.25),
                                      width: 1.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: anaYesil.withValues(alpha: 0.10),
                                        blurRadius: 24,
                                        offset: const Offset(0, 10),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    children: [
                                      Container(
                                        width: 72,
                                        height: 72,
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            colors: [anaYesil, koyuYesil],
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                          ),
                                          borderRadius:
                                          BorderRadius.circular(20),
                                          boxShadow: [
                                            BoxShadow(
                                              color: anaYesil.withValues(
                                                  alpha: 0.30),
                                              blurRadius: 12,
                                              offset: const Offset(0, 6),
                                            ),
                                          ],
                                        ),
                                        child: const Icon(
                                          Icons.grid_on_rounded,
                                          color: Colors.white,
                                          size: 40,
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 14, vertical: 5),
                                        decoration: BoxDecoration(
                                          color: acikYesil,
                                          borderRadius:
                                          BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          _text.title,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 1.2,
                                            color: koyuYesil,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        _ui.welcome(_aktifOyuncuAdi),
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.w900,
                                          color: Color(0xFF1F2937),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        _text('${_options.length} harfli gizli kelimeyi 6 hakta bul, süre sınırı olmadan zekanı test et!',
                                            'Find the ${_options.length}-letter word in six guesses, with no time limit.',
                                            'Finde das Wort mit ${_options.length} Buchstaben in sechs Versuchen ohne Zeitlimit.',
                                            'Encuentra la palabra de ${_options.length} letras en seis intentos, sin límite de tiempo.'),
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF6B7280),
                                        ),
                                      ),
                                      if (!widget.soloOnly) ...[
                                      const SizedBox(height: 18),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 12, horizontal: 10),
                                        decoration: BoxDecoration(
                                          color: zeminYesil,
                                          borderRadius:
                                          BorderRadius.circular(18),
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                          MainAxisAlignment.spaceAround,
                                          children: [
                                            _puanSutunu(_text('Tek Kişilik', 'Solo', 'Solo', 'Individual'),
                                                '$tekKisilik', koyuYesil),
                                            _puanSutunu(
                                                _text('Çoklu', 'Multiplayer', 'Mehrspieler', 'Multijugador'), '$coklu', koyuYesil),
                                            _puanSutunu(
                                                _text('Toplam', 'Total', 'Gesamt', 'Total'), '$toplam', anaYesil),
                                          ],
                                        ),
                                      ),
                                      ],
                                    ],
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 18),
                            if (WordleRuntime.usesPackages) ...[
                              _optionsPanel(),
                              const SizedBox(height: 12),
                            ],
                            if (_preparing) ...[
                              LinearProgressIndicator(value: _downloadProgress, color: anaYesil),
                              const SizedBox(height: 12),
                            ],
                            if (_packageRetry != null) ...[
                              OutlinedButton.icon(
                                onPressed: _packageRetry,
                                icon: const Icon(Icons.refresh_rounded),
                                label: Text(_text.retry),
                              ),
                              const SizedBox(height: 12),
                            ],
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: anaYesil,
                                  foregroundColor: Colors.white,
                                  padding:
                                  const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                  elevation: 3,
                                ),
                                onPressed: _preparing ? null : _soloBaslat,
                                icon: const Icon(Icons.play_arrow_rounded,
                                    size: 22),
                                label: Text(
                                  _text('Tek Başına Oyna', 'Play solo', 'Allein spielen', 'Jugar en solitario'),
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900),
                                ),
                              ),
                            ),
                            if (!widget.soloOnly) ...[
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: koyuYesil,
                                  side: const BorderSide(
                                      color: anaYesil, width: 1.8),
                                  padding:
                                  const EdgeInsets.symmetric(vertical: 15),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                ),
                                onPressed: _preparing ? null : _arkadaslaOynaSecenekleriGoster,
                                icon:
                                const Icon(Icons.groups_rounded, size: 22),
                                label: Text(
                                  _text('Arkadaşınla Oyna (2–10 Kişi)', 'Play with friends (2–10 players)',
                                    'Mit Freunden spielen (2–10 Spieler)', 'Jugar con amigos (2–10 jugadores)'),
                                  style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: TextButton.icon(
                                style: TextButton.styleFrom(
                                  backgroundColor:
                                  Colors.white.withValues(alpha: 0.78),
                                  foregroundColor: koyuYesil,
                                  padding:
                                  const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                ),
                                onPressed: _liderlikTablosuAc,
                                icon: const Icon(Icons.emoji_events_rounded,
                                    color: Colors.amber, size: 20),
                                label: Text(
                                  _text('Liderlik Tablosu', 'Leaderboard', 'Bestenliste', 'Clasificación'),
                                  style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800),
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
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _difficultyName(DatabaseDifficulty difficulty) => switch (difficulty) {
    DatabaseDifficulty.easy => _text('Kolay', 'Easy', 'Einfach', 'Fácil'),
    DatabaseDifficulty.medium => _text('Orta', 'Medium', 'Mittel', 'Medio'),
    DatabaseDifficulty.hard => _text('Zor', 'Hard', 'Schwer', 'Difícil'),
    DatabaseDifficulty.review => difficulty.name,
  };

  Widget _optionsPanel() => Wrap(
    alignment: WrapAlignment.center,
    spacing: 8,
    runSpacing: 8,
    children: [
      _option(_text('Harf sayısı', 'Word length', 'Wortlänge', 'Longitud'),
          _options.length, WordleOptions.lengths, (value) => '$value',
          (value) => _options.copyWith(length: value)),
      _option(_text('Zorluk', 'Difficulty', 'Schwierigkeit', 'Dificultad'),
          _options.difficulty, WordleOptions.difficulties, _difficultyName,
          (value) => _options.copyWith(difficulty: value)),
    ],
  );

  Widget _option<T>(String label, T selected, List<T> options, String Function(T) name,
      WordleOptions Function(T) update) => InputDecorator(
    decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        constraints: const BoxConstraints(maxWidth: 150)),
    child: DropdownButtonHideUnderline(child: DropdownButton<T>(
      isExpanded: true,
      value: selected,
      items: [for (final option in options) DropdownMenuItem(value: option, child: Text(name(option)))],
      onChanged: _preparing ? null : (value) {
        if (value != null) setState(() {
          _settings = update(value);
          _packageRetry = null;
        });
      },
    )),
  );

  Widget _puanSutunu(String etiket, String deger, Color renk) {
    return Column(
      children: [
        Text(
          etiket,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF6B7280),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          deger,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: renk,
          ),
        ),
      ],
    );
  }
}
