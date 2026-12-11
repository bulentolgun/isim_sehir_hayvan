import 'package:flutter/material.dart';

import 'hangman/hangman_menu_page.dart';
import 'harf_al/harf_al_menu_page.dart';
import 'kelime_avi/kelime_avi_menu_page.dart';
import 'kelime_islem/kelime_islem_menu_page.dart';
import 'lobby_page.dart';
import 'services/multiplayer_rooms.dart';
import 'son_harf/son_harf_menu_page.dart';
import 'wordle/wordle_menu_page.dart';

Route<void> multiplayerLobbyRoute({
  required RoomMembership room,
  required String name,
  required int face,
  required int accessory,
  required int color,
}) {
  return MaterialPageRoute<void>(
    builder: (_) => switch (room.gameType) {
      'ADAM_ASMACA' => HangmanMenuPage(
          oyuncuAdi: name,
          yuzIndex: face,
          aksesuarIndex: accessory,
          renkIndex: color,
          initialRoom: room,
        ),
      'KELIME_ISLEM' => KelimeIslemMenuPage(
          oyuncuAdi: name,
          yuzIndex: face,
          aksesuarIndex: accessory,
          renkIndex: color,
          initialRoom: room,
        ),
      'WORDLE' => WordleMenuPage(
          oyuncuAdi: name,
          yuzIndex: face,
          aksesuarIndex: accessory,
          renkIndex: color,
          initialRoom: room,
        ),
      'HARF_AL' => HarfAlMenuPage(
          oyuncuAdi: name,
          yuzIndex: face,
          aksesuarIndex: accessory,
          renkIndex: color,
          initialRoom: room,
        ),
      'SON_HARF' => SonHarfMenuPage(
          oyuncuAdi: name,
          yuzIndex: face,
          aksesuarIndex: accessory,
          renkIndex: color,
          initialRoom: room,
        ),
      'KELIME_AVI' => KelimeAviMenuPage(
          oyuncuAdi: name,
          yuzIndex: face,
          aksesuarIndex: accessory,
          renkIndex: color,
          initialRoom: room,
        ),
      isimSehirGame => LobbyPage(
          oyuncuAdi: name,
          yuzIndex: face,
          aksesuarIndex: accessory,
          renkIndex: color,
          isFriendMode: true,
          initialRoom: room,
        ),
      _ => throw const RoomException.localized(
          'Bu oda türü desteklenmiyor.',
          'This room type is not supported.',
          'Dieser Raumtyp wird nicht unterstützt.',
          'Este tipo de sala no es compatible.',
        ),
    },
  );
}
