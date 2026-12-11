import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../services/global_social_service.dart';
import '../services/multiplayer_rooms.dart';

class OnlineFriendInvitePicker extends StatefulWidget {
  const OnlineFriendInvitePicker({
    super.key,
    required this.player,
    required this.accent,
    required this.onInvite,
  });

  final String player;
  final Color accent;
  final ValueChanged<List<String>> onInvite;

  @override
  State<OnlineFriendInvitePicker> createState() =>
      _OnlineFriendInvitePickerState();
}

class _OnlineFriendInvitePickerState extends State<OnlineFriendInvitePicker>
    with AutomaticKeepAliveClientMixin {
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _friends =
      FirebaseFirestore.instance
          .collection('arkadaslar')
          .doc(widget.player)
          .snapshots();
  late final Stream<DatabaseEvent> _presence =
      FirebaseDatabase.instance.ref('online_oyuncular').onValue;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context)!;
    if (widget.player == 'Misafir') {
      return const Center(
        child: Text(
          'Arkadaş eklemek ve davet göndermek için ana menüden giriş yap.',
          textAlign: TextAlign.center,
        ),
      );
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _friends,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text(l10n.serverConnectionError));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final names = (snapshot.data?.data()?['liste'] as List? ?? [])
            .whereType<String>()
            .map((name) => name.trim())
            .where((name) => name.isNotEmpty && name != widget.player)
            .toSet();
        if (names.isEmpty) {
          return Center(
              child: Text(l10n.emptyFriendList, textAlign: TextAlign.center));
        }

        return StreamBuilder<DatabaseEvent>(
          stream: _presence,
          builder: (context, online) {
            if (online.hasError) {
              return Center(child: Text(l10n.serverConnectionError));
            }
            if (!online.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final value = online.data?.snapshot.value;
            final statuses = value is Map ? value : const {};
            return FriendInviteSelection(
              friends: {
                for (final name in names)
                  name: statuses[socialPresenceKey(name)] == true
              },
              accent: widget.accent,
              onInvite: widget.onInvite,
            );
          },
        );
      },
    );
  }
}

class FriendInviteSelection extends StatefulWidget {
  const FriendInviteSelection({
    super.key,
    required this.friends,
    required this.accent,
    required this.onInvite,
  });

  final Map<String, bool> friends;
  final Color accent;
  final ValueChanged<List<String>> onInvite;

  @override
  State<FriendInviteSelection> createState() => _FriendInviteSelectionState();
}

class _FriendInviteSelectionState extends State<FriendInviteSelection> {
  final _selected = <String>{};
  bool _submitted = false;

  @override
  void didUpdateWidget(FriendInviteSelection oldWidget) {
    super.didUpdateWidget(oldWidget);
    _selected.removeWhere((name) => widget.friends[name] != true);
  }

  void _submit() {
    if (_submitted || _selected.isEmpty) return;
    setState(() => _submitted = true);
    widget.onInvite(List.unmodifiable(_selected));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final friends = widget.friends.entries.toList()
      ..sort((a, b) {
        if (a.value != b.value) return a.value ? -1 : 1;
        return a.key.toLowerCase().compareTo(b.key.toLowerCase());
      });
    final limitReached = _selected.length >= MultiplayerRooms.inviteLimit;

    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            primary: false,
            padding: EdgeInsets.zero,
            itemCount: friends.length,
            itemBuilder: (context, index) {
              final friend = friends[index];
              final selected = _selected.contains(friend.key);
              return CheckboxListTile(
                key: ValueKey(friend.key),
                value: selected,
                onChanged:
                    !_submitted && friend.value && (selected || !limitReached)
                        ? (checked) => setState(() {
                              if (checked == true) {
                                if (_selected.length <
                                    MultiplayerRooms.inviteLimit) {
                                  _selected.add(friend.key);
                                }
                              } else {
                                _selected.remove(friend.key);
                              }
                            })
                        : null,
                dense: true,
                activeColor: widget.accent,
                title: Text(friend.key,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: friend.value
                    ? Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.circle,
                                    size: 7, color: Color(0xFF15803D)),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    l10n.onlineStatus,
                                    style: const TextStyle(
                                      color: Color(0xFF14532D),
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : Text(l10n.offlineStatus),
              );
            },
          ),
        ),
        const Divider(height: 1),
        if (_selected.length >= MultiplayerRooms.roomCapacity)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              switch (Localizations.localeOf(context).languageCode) {
                'de' =>
                  'Bis zu ${MultiplayerRooms.roomCapacity} Spieler einschließlich Gastgeber können beitreten.',
                'en' =>
                  'Up to ${MultiplayerRooms.roomCapacity} players can join, including the host.',
                'es' =>
                  'Pueden unirse hasta ${MultiplayerRooms.roomCapacity} jugadores, incluido el anfitrión.',
                _ =>
                  'Kurucu dâhil en fazla ${MultiplayerRooms.roomCapacity} oyuncu katılabilir.',
              },
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: widget.accent),
            onPressed: _submitted || _selected.isEmpty ? null : _submit,
            icon: const Icon(Icons.send_rounded, size: 16),
            label: Text(
                '${l10n.inviteButton} (${_selected.length}/${MultiplayerRooms.inviteLimit})'),
          ),
        ),
      ],
    );
  }
}
