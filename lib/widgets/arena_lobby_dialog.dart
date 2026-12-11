import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/multiplayer_rooms.dart';
import '../services/room_presence.dart';
import 'game_ui_text.dart';

Future<bool?> showArenaLobbyDialog({
  required BuildContext context,
  required String roomCode,
  required String player,
  required Widget Function(BuildContext, List<String>, bool) lobbyBuilder,
}) async {
  final room = FirebaseFirestore.instance.collection('odalar').doc(roomCode);
  final snapshots = room.snapshots(includeMetadataChanges: true);
  final presence = RoomPresence(room, player);

  try {
    return await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StreamBuilder(
        stream: snapshots,
        builder: (context, snapshot) {
          final copy = GameUiText.of(context);
          final language = copy.language;
          final route = ModalRoute.of(context);
          Widget message(String text) => AlertDialog(
                content: Text(text),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: Text(copy.close),
                  ),
                ],
              );

          if (snapshot.hasError) {
            return message(copy.connectionFailed);
          }

          final document = snapshot.data;
          final confirmed = document != null &&
              !document.metadata.isFromCache &&
              !document.metadata.hasPendingWrites;
          final data = document?.data();
          if (data != null) {
            final players = List<String>.from(data['oyuncular'] ?? []);
            final activePlayers = MultiplayerRooms.activePlayers(data);
            final isHost = data['kurucu'] == player;
            presence.updateParticipants(activePlayers);

            if (data['durum'] == 'BEKLENIYOR' && players.contains(player)) {
              return lobbyBuilder(dialogContext, players, isHost);
            }
            if (data['durum'] == 'BASLADI' && activePlayers.contains(player)) {
              if (confirmed && route?.isCurrent == true) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (dialogContext.mounted && route?.isCurrent == true) {
                    Navigator.of(dialogContext).pop(isHost);
                  }
                });
              }
              return message(language.text(
                'Oyun açılıyor…',
                'Opening the game…',
                'Das Spiel wird geöffnet …',
                'Abriendo la partida…',
              ));
            }
          }

          // An invitee may see an empty or older cache before the server reply.
          return message(confirmed
              ? language.text(
                  'Oda kapatıldı veya artık bu odada değilsin.',
                  'The room closed or you are no longer in it.',
                  'Der Raum wurde geschlossen oder du bist nicht mehr darin.',
                  'La sala se cerró o ya no estás en ella.',
                )
              : language.text(
                  'Odaya bağlanılıyor…',
                  'Connecting to the room…',
                  'Verbindung zum Raum wird hergestellt …',
                  'Conectando con la sala…',
                ));
        },
      ),
    );
  } finally {
    presence.dispose();
  }
}
