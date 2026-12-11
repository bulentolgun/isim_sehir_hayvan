import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_database/firebase_database.dart';

import 'global_social_service.dart';
import 'multiplayer_rooms.dart';

class RoomPresence {
  RoomPresence(this.room, this.player) {
    final database = FirebaseDatabase.instance;
    final root = database.ref('oda_presence/${room.id}');
    _session = root.child(socialPresenceKey(player)).push();
    _subscriptions.add(database.ref('.info/serverTimeOffset').onValue.listen(
          (event) =>
              _clockOffset = (event.snapshot.value as num?)?.toInt() ?? 0,
          onError: _log,
        ));
    _subscriptions.add(root.onValue.listen((event) {
      _online = event.snapshot.value as Map? ?? const {};
      _check();
    }, onError: _log));
    _subscriptions.add(database.ref('.info/connected').onValue.listen((event) {
      _connected = event.snapshot.value == true;
      if (_connected) {
        _register();
      } else {
        _missingSince.clear();
      }
    }, onError: _log));
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => _check());
  }

  final DocumentReference<Map<String, dynamic>> room;
  final String player;
  late final DatabaseReference _session;
  final _subscriptions = <StreamSubscription<DatabaseEvent>>[];
  final _missingSince = <String, DateTime>{};
  Map? _online;
  List<String> _participants = const [];
  int _clockOffset = 0;
  bool _connected = false;
  bool _closed = false;
  bool _updating = false;
  Timer? _timer;

  DateTime get now => DateTime.now().add(Duration(milliseconds: _clockOffset));

  void updateParticipants(List<String> players) {
    _participants = players;
    _missingSince.removeWhere((name, _) => !players.contains(name));
    _check();
  }

  Future<void> _register() async {
    try {
      await _session.onDisconnect().remove();
      if (!_closed && _connected) await _session.set(true);
    } catch (e) {
      _log(e);
    }
  }

  void _check() {
    final online = _online;
    if (_closed ||
        !_connected ||
        _updating ||
        online == null ||
        !_participants.contains(player)) {
      return;
    }
    // Wait for this client's registration to be reflected in the room.
    final own = online[socialPresenceKey(player)];
    if (own is! Map || own[_session.key] != true) return;
    final current = now;
    final absent = <String>[];
    for (final name in _participants) {
      if (name == player) continue;
      if (_isOnline(online, name)) {
        _missingSince.remove(name);
      } else if (current
              .difference(_missingSince.putIfAbsent(name, () => current)) >=
          const Duration(seconds: 25)) {
        absent.add(name);
      }
    }
    if (absent.isNotEmpty) _removeAbsent(absent);
  }

  Future<void> _removeAbsent(List<String> absent) async {
    _updating = true;
    try {
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final data = (await tx.get(room)).data();
        if (_closed || !_connected || data == null) return;
        final waiting = data['durum'] == 'BEKLENIYOR';
        if (!waiting && data['durum'] != 'BASLADI') return;
        final players = MultiplayerRooms.activePlayers(data);
        if (!players.contains(player)) return;
        final remaining = players
            .where((name) =>
                !absent.contains(name) ||
                !_missingSince.containsKey(name) ||
                _isOnline(_online ?? const {}, name))
            .toList();
        if (remaining.length == players.length) return;
        tx.update(room, {
          if (waiting) 'oyuncular': remaining,
          'aktifOyuncular': remaining,
          if (!remaining.contains(data['kurucu'])) 'kurucu': remaining.first,
        });
      });
    } catch (e) {
      _log(e);
    } finally {
      _updating = false;
    }
  }

  bool _isOnline(Map online, String name) {
    final sessions = online[socialPresenceKey(name)];
    final legacyKey = name.replaceAll(RegExp(r'[.#$\[\]]'), '_');
    return (sessions is Map && sessions.values.contains(true)) ||
        online[legacyKey] == true;
  }

  static void _log(Object error) => debugPrint('Oda bağlantı takibi: $error');

  void dispose() {
    _closed = true;
    _timer?.cancel();
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    unawaited(_session.remove().catchError(_log));
  }
}
