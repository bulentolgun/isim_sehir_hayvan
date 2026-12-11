import 'package:cloud_firestore/cloud_firestore.dart';

import '../database/database_manager.dart';
import '../services/game_leaderboard.dart';
import '../services/multiplayer_scores.dart';
import 'harf_al_dictionary.dart';

export 'harf_al_dictionary.dart' show HarfAlSoru;

class HarfAlEngine {
  static Future<List<HarfAlSoru>> puzzleSorulari(
    DatabaseManager manager, {
    HarfAlOptions options = const HarfAlOptions(),
  }) async =>
      (await HarfAlDictionary.open(manager, options)).pick();

  static Future<void> skorKaydet({
    required String oyuncuAdi,
    required int kazanilanPuan,
    required bool isArena,
    String? macId,
    DatabaseLanguage? language,
  }) async {
    final temizAd = oyuncuAdi.trim();
    if (temizAd.isEmpty || temizAd == 'Misafir' || kazanilanPuan <= 0) return;

    if (isArena && macId != null) {
      await saveMultiplayerScore(
        collection: GameLeaderboard.harfAl.collectionName(language),
        player: temizAd,
        matchId: macId,
        points: kazanilanPuan,
      );
      return;
    }

    await GameLeaderboard.harfAl
        .scores(language)
        .doc(temizAd)
        .set({
      'oyuncuAdi': temizAd,
      'toplamPuan': FieldValue.increment(kazanilanPuan),
      'sonGuncelleme': FieldValue.serverTimestamp(),
      isArena ? 'pvpPuan' : 'soloPuan': FieldValue.increment(kazanilanPuan),
    }, SetOptions(merge: true));
  }
}
