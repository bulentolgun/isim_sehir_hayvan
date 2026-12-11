import 'package:cloud_firestore/cloud_firestore.dart';

import '../database/database_manifest.dart';
import '../services/game_leaderboard.dart';
import '../services/multiplayer_scores.dart';

class SonHarfEngine {
  /// Kelime uzunluğuna ve kalan saniyeye göre puan hesaplar
  static int puanHesapla(String kelime, int kalanSaniye) {
    return (kelime.length * 15) + (kalanSaniye * 5);
  }

  /// Firestore 'son_harf_skorlari' koleksiyonuna puanı kaydeder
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
        collection: GameLeaderboard.sonHarf.collectionName(language),
        player: temizAd,
        matchId: macId,
        points: kazanilanPuan,
      );
      return;
    }

    await GameLeaderboard.sonHarf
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
