// ============================================================================
// BÖLÜM 1: İÇE AKTARIMLAR VE FIREBASE ANAHTAR YARDIMCISI
// ============================================================================

import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';

import '../kelime_avi/kelime_avi_strings.dart';
import '../l10n/app_localizations.dart';

typedef DavetVerisi = Map<String, dynamic>;
typedef DavetSorguSnapshot = QuerySnapshot<DavetVerisi>;
typedef DavetKuyrukKaydi = MapEntry<String, DavetVerisi>;

// ============================================================================
// ALT BÖLÜM 1.1: GÜVENLİ ÇEVRİMİÇİ DURUM ANAHTARI
// ============================================================================

String socialPresenceKey(String name) =>
    base64Url.encode(utf8.encode(name)).replaceAll('=', '');

// ============================================================================
// BÖLÜM 2: GLOBAL SOSYAL SERVİS VE DURUM DEĞİŞKENLERİ
// ============================================================================

class GlobalSocialService {
  GlobalSocialService._();

  static final GlobalSocialService instance = GlobalSocialService._();

  GlobalKey<NavigatorState>? _navigatorKey;
  Future<void> Function(String code)? _onAccept;
  Future<void> Function(String code, String gameType, String? matchId)? _onAcceptWithGameType;

  StreamSubscription<DatabaseEvent>? _connectedSub;
  StreamSubscription<DavetSorguSnapshot>? _invitesSub;

  DatabaseReference? _presenceRef;

  String? _name;
  int _session = 0;

  bool get hasActiveProfile => _name != null;

  bool _foreground = true;
  bool _showing = false;
  bool _processing = false;

  final List<DavetKuyrukKaydi> _queued = [];
  final Set<String> _seen = {};

  void _inviteLog(String message) {
    debugPrint('[DAVET ${DateTime.now().toIso8601String()}] $message');
  }

  // ==========================================================================
  // ALT BÖLÜM 2.1: SERVİSİ UYGULAMAYA BAĞLAMA
  // ==========================================================================

  void configure({
    required GlobalKey<NavigatorState> navigatorKey,
    Future<void> Function(String code)? onAcceptInvite,
    Future<void> Function(String code, String gameType, String? matchId)?
    onAcceptInviteWithGameType,
  }) {
    _navigatorKey = navigatorKey;
    _onAccept = onAcceptInvite;
    _onAcceptWithGameType = onAcceptInviteWithGameType;

    WidgetsBinding.instance.addPostFrameCallback(
          (_) => _drain(),
    );
  }

  // ==========================================================================
  // BÖLÜM 3: OTURUM VE ÇEVRİMİÇİ DURUM YÖNETİMİ
  // ==========================================================================

  Future<void> start(String username) async {
    if (username.trim().isEmpty || username == 'Misafir') return;

    if (_name == username && _connectedSub != null) return;

    await stop();

    _name = username;
    _foreground = true;
    _inviteLog('Dinleyici başlatıldı: $username');

    final session = ++_session;

    final ref = FirebaseDatabase.instance.ref(
      'online_oyuncular/${socialPresenceKey(username)}',
    );

    _presenceRef = ref;

    _connectedSub = FirebaseDatabase.instance.ref('.info/connected').onValue.listen(
          (event) async {
        if (session != _session || _name != username) return;

        if (event.snapshot.value == true) {
          try {
            await ref.onDisconnect().set(false);

            if (session == _session && _foreground) {
              await ref.set(true);
            }
          } catch (e) {
            debugPrint('Presence bağlantı hatası: $e');
          }
        }
      },
      onError: (Object e) {
        debugPrint('Presence dinleme hatası: $e');
      },
    );

    _invitesSub = FirebaseFirestore.instance
        .collection('oyun_davetleri')
        .where('alici', isEqualTo: username)
        .where('durum', isEqualTo: 'bekliyor')
        .snapshots()
        .listen(
          (snapshot) {
        if (session != _session) return;
        _inviteLog(
            'Firestore davet güncellemesi: ${snapshot.docChanges.length} değişiklik; önbellek=${snapshot.metadata.isFromCache}; bekleyen=${snapshot.docs.length}');

        for (final change in snapshot.docChanges) {
          if (change.type == DocumentChangeType.removed) {
            _queued.removeWhere(
                  (entry) => entry.key == change.doc.id,
            );
            continue;
          }

          if ((change.type == DocumentChangeType.added ||
              change.type == DocumentChangeType.modified) &&
              _seen.add(change.doc.id)) {
            final data = change.doc.data();

            if (data != null) {
              _queued.add(MapEntry(change.doc.id, data));
              _inviteLog(
                  'Davet kuyruğa eklendi: ${change.doc.id}; oda=${data['odaKodu']}; gönderen=${data['gonderen']}');
            }
          }
        }

        _drain();
      },
      onError: (Object e) {
        _inviteLog('Davet dinleme hatası: $e');
      },
    );
  }

  Future<void> setForeground(bool value) async {
    _foreground = value;
    _inviteLog('Ön plan: $value; kuyruk=${_queued.length}');

    if (value) {
      _drain();
    }

    final ref = _presenceRef;
    if (ref == null) return;

    try {
      if (value) {
        final online =
        await FirebaseDatabase.instance.ref('.info/connected').get();

        if (online.value == true) {
          await ref.onDisconnect().set(false);

          if (_foreground) {
            await ref.set(true);
          }
        }
      } else {
        await ref.set(false);
      }
    } catch (e) {
      debugPrint('Presence durum hatası: $e');
    }
  }

  Future<void> stop() async {
    ++_session;
    _name = null;

    await _connectedSub?.cancel();
    await _invitesSub?.cancel();

    _connectedSub = null;
    _invitesSub = null;

    _queued.clear();
    _seen.clear();

    if (!_showing) {
      _processing = false;
    }

    final ref = _presenceRef;
    _presenceRef = null;

    if (ref != null) {
      try {
        await ref.set(false);
        await ref.onDisconnect().cancel();
      } catch (e) {
        debugPrint('Presence çıkış hatası: $e');
      }
    }
  }

  // ==========================================================================
  // BÖLÜM 4: OYUN DAVETLERİ VE DAVET KUYRUĞU
  // ==========================================================================

  Future<void> _drain() async {
    if (_processing || _showing || !_foreground || _queued.isEmpty) {
      return;
    }

    final nav = _navigatorKey?.currentState;

    if (nav == null || !nav.mounted) {
      _inviteLog('Navigator hazır değil; davet kuyrukta bekliyor');
      return;
    }

    _processing = true;

    try {
      while (_foreground && _queued.isNotEmpty) {
        final currentNav = _navigatorKey?.currentState;

        if (currentNav == null || !currentNav.mounted) {
          break;
        }

        final current = _queued.removeAt(0);

        _inviteLog('Davet gösterimine başlanıyor: ${current.key}');
        await _showInvite(current.key, current.value);
      }
    } finally {
      _processing = false;
    }
  }

  Future<void> _showInvite(
      String id,
      DavetVerisi data,
      ) async {
    if (_showing || !_foreground) return;

    final nav = _navigatorKey?.currentState;

    if (nav == null || !nav.mounted) return;

    _showing = true;
    _inviteLog('Davet penceresi açılıyor: $id');

    final sender = data['gonderen']?.toString();
    final code = (data['odaKodu'] ?? '').toString();
    final String rawType = (data['oyunTuru'] ?? 'ISIM_SEHIR').toString();
    final gameType = (rawType == 'ADAM_ASMACA' ||
        rawType == 'KELIME_ISLEM' ||
        rawType == 'WORDLE' ||
        rawType == 'HARF_AL' ||
        rawType == 'SON_HARF' ||
        rawType == 'KELIME_AVI')
        ? rawType
        : 'ISIM_SEHIR';
    final isKelimeIslem = gameType == 'KELIME_ISLEM';
    try {
      final accepted = await showDialog<bool>(
        context: nav.context,
        barrierDismissible: false,
        builder: (context) {
          final l10n = AppLocalizations.of(context)!;
          final gameName = switch (gameType) {
            'ADAM_ASMACA' => l10n.hangmanTitle,
            'KELIME_ISLEM' => l10n.kelimeIslemTitle,
            'WORDLE' => l10n.wordleTitle,
            'HARF_AL' => l10n.harfAlTitle,
            'SON_HARF' => l10n.sonHarfTitle,
            'KELIME_AVI' => KelimeAviStrings.fromCode(l10n.localeName).title,
            _ => l10n.gameTitle,
          };
          final player = sender ?? l10n.anonymousPlayer;
          return AlertDialog(
            title: Text(isKelimeIslem
                ? l10n.kelimeIslemInviteTitle(gameName)
                : l10n.namedGameInviteTitle(gameName)),
            content: Text(isKelimeIslem
                ? l10n.kelimeIslemInviteBody(player, gameName)
                : l10n.namedGameInviteBody(player, gameName)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(l10n.rejectButton),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(l10n.acceptButton),
              ),
            ],
          );
        },
      );

      _inviteLog('Davet yanıtı: $id; kabul=$accepted');
      if (accepted == null) return;

      if (accepted) {
        try {
          if (!RegExp(r'^\d{4}$').hasMatch(code)) {
            throw StateError('Geçersiz oda kodu');
          }

          final typedHandler = _onAcceptWithGameType;
          if (typedHandler != null) {
            await typedHandler(code, gameType, data['macId'] as String?);
          } else if (gameType == 'ISIM_SEHIR' && _onAccept != null) {
            await _onAccept!(code);
          } else {
            throw StateError(
                'Oyun türü için yönlendirme hazır değil: $gameType');
          }

          await FirebaseFirestore.instance
              .collection('oyun_davetleri')
              .doc(id)
              .delete();
          _inviteLog('Kabul edilen davet silindi: $id');
        } catch (e) {
          debugPrint('Davet kabul hatası: $e');

          final current = _navigatorKey?.currentState;

          if (current != null && current.mounted) {
            final l10n = AppLocalizations.of(current.context)!;
            ScaffoldMessenger.of(current.context).showSnackBar(
              SnackBar(
                content: Text(isKelimeIslem
                    ? l10n.kelimeIslemInviteFailed
                    : l10n.roomInviteFailed),
              ),
            );
          }
        }
      } else {
        await FirebaseFirestore.instance
            .collection('oyun_davetleri')
            .doc(id)
            .delete();
      }
    } finally {
      _showing = false;
      _inviteLog('Davet penceresi işlemi bitti: $id');
    }
  }
}

// ============================================================================
// DOSYA SONU
// ============================================================================
