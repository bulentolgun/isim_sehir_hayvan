import 'package:cloud_firestore/cloud_firestore.dart';

Future<void> saveMultiplayerScore({
  required String collection,
  required String player,
  required String matchId,
  required int points,
}) {
  if (player.trim().isEmpty || player == 'Misafir' || points <= 0) {
    return Future.value();
  }
  final firestore = FirebaseFirestore.instance;
  final profile = firestore.collection(collection).doc(player);
  final receipt = profile.collection('kaydedilen_maclar').doc(matchId);
  return firestore.runTransaction((tx) async {
    if ((await tx.get(receipt)).exists) return;
    tx.set(
        profile,
        {
          'oyuncuAdi': player,
          'toplamPuan': FieldValue.increment(points),
          'pvpPuan': FieldValue.increment(points),
          'sonGuncelleme': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true));
    tx.set(receipt, {'puan': points, 'tarih': FieldValue.serverTimestamp()});
  });
}
