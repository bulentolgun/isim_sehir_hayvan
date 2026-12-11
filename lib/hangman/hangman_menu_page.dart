// ==========================================
// BÖLÜM 1: KÜTÜPHANELER VE İÇE AKTARMALAR (IMPORTS)
// ==========================================
import 'dart:async';
import 'package:flutter/material.dart';
import '../widgets/game_ui_text.dart';
import '../ad_service.dart';
import '../database/database_manager.dart';
import '../database/database_runtime.dart';
import '../services/game_leaderboard.dart';
import '../services/play_time_ad_gate.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/online_friend_invite_picker.dart';
import 'hangman_painter.dart';
import 'hangman_dictionary.dart';
import 'hangman_text.dart';
import 'hangman_solo_page.dart';
import 'hangman_arena_page.dart';
import 'hangman_leaderboard_page.dart';
import '../services/global_social_service.dart';
import '../services/multiplayer_rooms.dart';
import '../services/room_invites.dart';
import '../widgets/arena_lobby_dialog.dart';
// ============================================================================
// BÖLÜM 1 SONU
// ============================================================================

// ==========================================
// BÖLÜM 2: ADAM ASMACA MENÜ SAYFASI (STATEFUL WIDGET)
// ==========================================
class HangmanMenuPage extends StatefulWidget {
  final String oyuncuAdi;
  final int yuzIndex;
  final int aksesuarIndex;
  final int renkIndex;
  final RoomMembership? initialRoom;

  const HangmanMenuPage({
    super.key,
    required this.oyuncuAdi,
    required this.yuzIndex,
    required this.aksesuarIndex,
    required this.renkIndex,
    this.initialRoom,
  });

  @override
  State<HangmanMenuPage> createState() => _HangmanMenuPageState();
}
// ============================================================================
// BÖLÜM 2 SONU
// ============================================================================

// ==========================================
// BÖLÜM 3: MENÜ DURUM YÖNETİMİ, ARKADAŞ İSTEĞİ VE 2-10 KİŞİLİK ODA
// ==========================================
class _HangmanMenuPageState extends State<HangmanMenuPage> {
  GameUiText get _ui => GameUiText.of(context);

  // Adam Asmaca İmza Turuncu Renk Paleti
  static const Color anaTuruncu = Color(0xFFEF6C00);
  static const Color koyuTuruncu = Color(0xFFD65B12);
  static const Color canliTuruncu = Color(0xFFFFA726);
  static const Color acikTuruncu = Color(0xFFFFF3E0);
  static const Color kenarTuruncu = Color(0xFFFFE0B2);
  static const Color yaziKoyu = Color(0xFF4E2307);

  bool _usePuzzle = GameDatabaseRuntime.usesPackages;
  HangmanOptions _settings = const HangmanOptions();
  HangmanOptions get _options => HangmanOptions(
        language: DatabaseLanguage.fromCode(Localizations.localeOf(context).languageCode),
        difficulty: _settings.difficulty,
        length: _settings.length,
      );
  bool _preparing = false;
  double? _progress;

  HangmanText get _text => HangmanText.of(context);

  // --------------------------------------------------------------------------
  // ALT BÖLÜM 3.1: DURUM DEĞİŞKENLERİ VE OTURUM BAŞLATMA
  // --------------------------------------------------------------------------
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
          _beklemeOdasiDialog(initialRoom.code, initialRoom.hangmanDictionary);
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
        SnackBar(content: Text(_ui.selfInvite)),
      );
      return;
    }

    try {
      final firestore = FirebaseFirestore.instance;

      final mevcutSnap = await firestore.collection('arkadaslar').doc(_aktifOyuncuAdi).get();
      final List mevcutListe = (mevcutSnap.data()?['liste'] as List?) ?? [];
      if (mevcutListe.any((e) => e.toString().toLowerCase() == temizHedef.toLowerCase())) {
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
            SnackBar(content: Text(_ui.pendingRequest(temizHedef))),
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

  Future<void> _arkadaslikIstegiCevapla(String docId, String gonderen, bool kabul) async {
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
                  color: yaziKoyu,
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
                          backgroundColor: anaTuruncu,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () {
                          Navigator.pop(sheetCtx);
                          _yeniAdamAsmacaOdasiKur();
                        },
                        icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
                        label: Text(_ui.createRoom, style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: koyuTuruncu,
                          side: const BorderSide(color: anaTuruncu, width: 1.5),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () {
                          Navigator.pop(sheetCtx);
                          _odaKoduIleKatilDialog();
                        },
                        icon: const Icon(Icons.login_rounded, size: 20),
                        label: Text(_ui.joinByCode, style: TextStyle(fontWeight: FontWeight.bold)),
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
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          filled: true,
                          fillColor: acikTuruncu,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: kenarTuruncu),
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
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () {
                          final ad = arkadasCtrl.text.trim();
                          if (ad.isNotEmpty) {
                            arkadasCtrl.clear();
                            _arkadaslikIstegiGonder(ad);
                          }
                        },
                        icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                        label: Text(_ui.sendRequest, style: TextStyle(fontWeight: FontWeight.bold)),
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
                                style: const TextStyle(fontWeight: FontWeight.w900),
                              ),
                              subtitle: Text(_ui.sentFriendRequest),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.check_circle_rounded, color: Colors.green, size: 28),
                                    onPressed: () => _arkadaslikIstegiCevapla(doc.id, gonderen, true),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.cancel_rounded, color: Colors.redAccent, size: 28),
                                    onPressed: () => _arkadaslikIstegiCevapla(doc.id, gonderen, false),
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
                    color: yaziKoyu,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 258,
                child: OnlineFriendInvitePicker(
                  player: _aktifOyuncuAdi,
                  accent: anaTuruncu,
                  onInvite: (recipients) => Navigator.pop(sheetCtx, recipients),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || davetliler == null) return;
    await _yeniAdamAsmacaOdasiKur(davetliler: davetliler);
  }

  Future<void> _whatsappDavetGonder(String odaKodu) {
    return shareRoomInviteOnWhatsApp(context, roomInviteMessage(
      _ui.invitation(_text('Adam Asmaca', 'Hangman', 'Galgenmännchen', 'Ahorcado'), odaKodu), odaKodu,
    ));
  }

  Future<void> _withDictionary(
      Future<void> Function(HangmanDictionary?) action) async {
    if (_preparing) return;
    HangmanDictionary? dictionary;
    if (_usePuzzle) {
      setState(() {
        _preparing = true;
        _progress = null;
      });
      try {
        dictionary = await HangmanDictionary.prepare(_options, onProgress: (event) {
          if (mounted) setState(() => _progress = event.percentage / 100);
        });
      } catch (error) {
        debugPrint('Adam Asmaca kelime paketi: $error');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(_text.packageError)),
          );
        }
        return;
      } finally {
        if (mounted) setState(() => _preparing = false);
      }
    }
    if (mounted) await action(dictionary);
  }

  Future<void> _playSolo() => _withDictionary((dictionary) => pushAfterAdBreak(
        context,
        MaterialPageRoute<void>(
          builder: (_) => HangmanSoloPage(
            language: _options.language.name,
            oyuncuAdi: _aktifOyuncuAdi,
            dictionary: dictionary,
          ),
        ),
      ));

  Future<void> _yeniAdamAsmacaOdasiKur({List<String> davetliler = const []}) =>
      _withDictionary((dictionary) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator(color: anaTuruncu)),
    );

    try {
      final odaKodu = await MultiplayerRooms.create(
        host: _aktifOyuncuAdi,
        gameType: HangmanRoomConfig.gameType,
        language: _options.language.name,
        hangman: dictionary?.config,
        invitees: davetliler,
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
  });

  void _odaKoduIleKatilDialog() {
    final TextEditingController kodCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          _ui.joinRoom,
          style: TextStyle(fontWeight: FontWeight.w900, color: yaziKoyu),
        ),
        content: TextField(
          controller: kodCtrl,
          keyboardType: TextInputType.number,
          maxLength: 4,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: 6),
          decoration: InputDecoration(
            hintText: '0000',
            counterText: '',
            filled: true,
            fillColor: acikTuruncu,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: kenarTuruncu),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(_ui.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: anaTuruncu),
            onPressed: () async {
              final String girilenKod = kodCtrl.text.trim();
              if (girilenKod.length != 4) return;
              if (!await waitForAdBreak(dialogCtx) || !dialogCtx.mounted) return;
              Navigator.pop(dialogCtx);
              await _odayaBaglan(girilenKod);
            },
            child: Text(_ui.join),
          ),
        ],
      ),
    );
  }

  Future<void> _odayaBaglan(String odaKodu) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator(color: anaTuruncu)),
    );

    try {
      final room = await MultiplayerRooms.join(
        code: odaKodu,
        player: _aktifOyuncuAdi,
        language: _options.language.name,
        expectedGame: HangmanRoomConfig.gameType,
      );
      if (!mounted) return;
      Navigator.pop(context);
      _beklemeOdasiDialog(room.code, room.hangmanDictionary);
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_ui.connectionFailed)),
      );
    }
  }

  Future<void> _beklemeOdasiDialog(
      String odaKodu, HangmanDictionary? dictionary) async {
    final isHost = await showArenaLobbyDialog(
      context: context,
      roomCode: odaKodu,
      player: _aktifOyuncuAdi,
      lobbyBuilder: (dialogCtx, oyuncular, isCurrentHost) => AlertDialog(
        scrollable: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        title: Text(
          _ui.roomTitle(oyuncular.length),
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w900, color: yaziKoyu),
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
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                decoration: BoxDecoration(
                  color: acikTuruncu,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: anaTuruncu, width: 1.5),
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
                        color: koyuTuruncu,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Icon(Icons.copy_rounded, color: anaTuruncu, size: 22),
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
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                ),
                onPressed: () => _whatsappDavetGonder(odaKodu),
                icon: const Icon(Icons.share_rounded, size: 20),
                label: Text(
                  _ui.inviteWhatsApp,
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (dictionary != null) ...[
              Text(_settingsSummary(dictionary.options),
                  textAlign: TextAlign.center),
              const SizedBox(height: 8),
            ],
            Wrap(
              spacing: 6,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: oyuncular
                  .map((p) => Chip(
                backgroundColor: acikTuruncu,
                label: Text(p, style: const TextStyle(fontWeight: FontWeight.bold, color: koyuTuruncu)),
              ))
                  .toList(),
            ),
            if (isCurrentHost) ...[
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF16A34A)),
                  onPressed: oyuncular.length >= 2
                      ? () async {
                    try {
                      if (!await waitForAdBreak(dialogCtx) || !dialogCtx.mounted) return;
                      await MultiplayerRooms.start(odaKodu, _aktifOyuncuAdi,
                          hangman: dictionary?.config);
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
                    oyuncular.length >= 2 ? _ui.startGame(oyuncular.length) : _ui.waitingForPlayers,
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ] else ...[
              const SizedBox(height: 12),
              Text(_ui.waitingForHost, style: TextStyle(fontWeight: FontWeight.bold)),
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
              _ui.leaveRoom,
              style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
    if (!mounted || isHost == null) return;
    await Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) => HangmanArenaPage(
        odaKodu: odaKodu,
        oyuncuAdi: _aktifOyuncuAdi,
        isHost: isHost,
        language: _options.language,
        dictionary: dictionary,
      ),
    ));
  }
  // --------------------------------------------------------------------------
  // ALT BÖLÜM 3.2 SONU
  // --------------------------------------------------------------------------
// ============================================================================
// BÖLÜM 3 SONU
// ============================================================================

// ==========================================
// BÖLÜM 4: ARAYÜZ BİLEŞENLERİ VE ANA EKRAN İSKELETİ (BUILD)
// ==========================================
  Widget _scoreChip(String label, int score) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text('$score', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: koyuTuruncu)),
      Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF8D5B3C))),
    ],
  );

  String _settingsSummary(HangmanOptions options) =>
      '${HangmanText.languageName(options.language)} · '
      '${_text.difficulty(options.difficulty)} · ${options.length ?? '4–11'}';

  Widget _wordSettings() => Column(
    children: [
      DropdownButtonFormField<bool>(
        initialValue: _usePuzzle,
        decoration: InputDecoration(
          labelText: _text('Kelime kaynağı', 'Word source', 'Wortquelle', 'Fuente de palabras'),
        ),
        items: [
          DropdownMenuItem(value: true, child: Text(
            _text('Puzzle kelime paketi', 'Puzzle word pack', 'Puzzle-Wortpaket', 'Paquete de palabras'),
          )),
          DropdownMenuItem(value: false, child: Text(
            _text('Klasik kategorili', 'Classic with categories', 'Klassisch mit Kategorien', 'Clásico con categorías'),
          )),
        ],
        onChanged: _preparing ? null : (value) {
          if (value != null) setState(() => _usePuzzle = value);
        },
      ),
      if (_usePuzzle) ...[
        _option(
          _text('Zorluk', 'Difficulty', 'Schwierigkeit', 'Dificultad'),
          _options.difficulty, HangmanOptions.difficulties, _text.difficulty,
          (value) => HangmanOptions(language: _options.language,
              difficulty: value, length: _options.length),
        ),
        _option(
          _text('Harf sayısı', 'Word length', 'Wortlänge', 'Longitud'),
          _options.length ?? 0, [0, ...HangmanOptions.lengths],
          (value) => value == 0 ? '4–11' : '$value',
          (value) => HangmanOptions(language: _options.language,
              difficulty: _options.difficulty, length: value == 0 ? null : value),
        ),
      ],
      if (_preparing) LinearProgressIndicator(value: _progress, color: anaTuruncu),
    ],
  );

  Widget _option<T>(String label, T current, List<T> values,
      String Function(T) name, HangmanOptions Function(T) update) =>
      DropdownButtonFormField<T>(
        initialValue: current,
        decoration: InputDecoration(labelText: label),
        items: [
          for (final value in values)
            DropdownMenuItem(value: value, child: Text(name(value))),
        ],
        onChanged: _preparing ? null : (value) {
          if (value != null) setState(() => _settings = update(value));
        },
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const SafeArea(top: false, child: BottomBannerAdWidget()),
      backgroundColor: const Color(0xFFFFFBF5),
      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        title: Text(
          _text('Adam Asmaca', 'Hangman', 'Galgenmännchen', 'Ahorcado'),
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.3),
        ),
        backgroundColor: anaTuruncu,
        foregroundColor: Colors.white,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFFFF0D9),
              Color(0xFFFFFBF4),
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
                        color: kenarTuruncu,
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: anaTuruncu.withValues(alpha: 0.12),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 104,
                          height: 104,
                          decoration: BoxDecoration(
                            color: acikTuruncu,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: kenarTuruncu,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: anaTuruncu.withValues(alpha: 0.18),
                                blurRadius: 12,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: Image.asset(
                              'assets/logo_adam_asmaca.webp',
                              width: 104,
                              height: 104,
                              fit: BoxFit.cover,
                              cacheWidth: 256,
                              cacheHeight: 256,
                              errorBuilder: (_, __, ___) => const CustomPaint(
                                painter: HangmanPainter(mistakes: 3),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: acikTuruncu,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _text('KELİME TAHMİN ARENASI', 'WORD GUESSING GAME', 'WÖRTERRATEN', 'ADIVINA LA PALABRA'),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.1,
                              color: koyuTuruncu,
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
                            color: yaziKoyu,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _text('Harfleri doğru tahmin et, 6 hakkın bitmeden gizli kelimeyi çöz!', 'Guess the hidden word before you make six wrong guesses.', 'Errate das Lösungswort, bevor du sechs Fehlversuche hast.', 'Adivina la palabra oculta antes de cometer seis errores.'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.4,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ============================================================
                  // ALT BÖLÜM 4.3: ADAM ASMACA PUANLARI VE LİDERLİK TABLOSU
                  // ============================================================
                  StreamBuilder<DocumentSnapshot>(
                    stream: GameLeaderboard.hangman
                        .scores(_options.language)
                        .doc(_aktifOyuncuAdi)
                        .snapshots(),
                    builder: (context, snapshot) {
                      final data = (snapshot.data?.data() as Map?) ?? {};
                      int number(String key) => (data[key] as num?)?.toInt() ?? 0;
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: kenarTuruncu),
                        ),
                        child: Column(children: [
                          Text(_text('ADAM ASMACA PUANLARIM', 'MY HANGMAN SCORES', 'MEINE GALGENMÄNNCHEN-PUNKTE', 'MIS PUNTOS DE AHORCADO'),
                              style: TextStyle(fontWeight: FontWeight.w900, color: koyuTuruncu)),
                          const SizedBox(height: 10),
                          Wrap(alignment: WrapAlignment.center, spacing: 22, runSpacing: 10, children: [
                            _scoreChip(_ui.total, number('toplamPuan')),
                            _scoreChip(_ui.solo, number('soloPuan')),
                            _scoreChip(_text('Çoklu', 'Multiplayer', 'Mehrspieler', 'Multijugador'), number('pvpPuan')),
                          ]),
                          if (snapshot.hasError)
                            Padding(padding: EdgeInsets.only(top: 8),
                                child: Text(_text('Puanlar yüklenemedi. Firebase izinlerini kontrol et.', 'Could not load your scores.', 'Deine Punktzahlen konnten nicht geladen werden.', 'No se pudieron cargar tus puntuaciones.'),
                                    textAlign: TextAlign.center, style: TextStyle(color: Colors.red))),
                          if (_aktifOyuncuAdi == 'Misafir')
                            Padding(padding: EdgeInsets.only(top: 8),
                                child: Text(_text('Misafir puanları kaydedilmez.', 'Guest scores are kept locally.', 'Gastpunkte werden nur lokal gespeichert.', 'La puntuación de invitado se guarda de forma local.'),
                                    style: TextStyle(fontSize: 12))),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: koyuTuruncu,
                              side: const BorderSide(color: canliTuruncu),
                            ),
                            onPressed: () => Navigator.push(context, MaterialPageRoute(
                                builder: (_) => HangmanLeaderboardPage(oyuncuAdi: _aktifOyuncuAdi))),
                            icon: const Icon(Icons.leaderboard_rounded),
                            label: Text(_ui.leaderboard),
                          ),
                        ]),
                      );
                    },
                  ),
                  // ================= ALT BÖLÜM 4.3 SONU =================

                  if (GameDatabaseRuntime.usesPackages) _wordSettings(),
                  const SizedBox(height: 24),

                  Container(
                    width: double.infinity,
                    height: 58,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: const LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [canliTuruncu, koyuTuruncu],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: anaTuruncu.withValues(alpha: 0.35),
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
                      onPressed: _preparing ? null : _playSolo,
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

                  const SizedBox(height: 14),

                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: koyuTuruncu,
                        side: const BorderSide(
                          color: anaTuruncu,
                          width: 1.8,
                        ),
                        backgroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: _preparing ? null : _arkadaslaOynaSecenekleriGoster,
                      icon: const Icon(Icons.groups_rounded, size: 24),
                      label: Text(
                        _text('Arkadaşınla Oyna (2–10 Kişi)', 'Play with friends (2–10 players)', 'Mit Freunden spielen (2–10 Personen)', 'Jugar con amigos (2–10 personas)'),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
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
