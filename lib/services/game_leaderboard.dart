import 'package:cloud_firestore/cloud_firestore.dart';

import '../database/database_manifest.dart';
import 'app_language.dart';

enum GameLeaderboard {
  hangman('adam_asmaca_skorlari'),
  kelimeIslem('kelime_islem_skorlari'),
  wordle('wordle_skorlari'),
  harfAl('harf_al_skorlari'),
  sonHarf('son_harf_skorlari'),
  kelimeAvi('kelime_avi_skorlari'),
  crystalFlow('kristal_akisi_skorlari'),
  dxBall('dx_ball_skorlari');

  const GameLeaderboard(this._collection);

  final String _collection;

  static DatabaseLanguage resolveLanguage([DatabaseLanguage? language]) =>
      language ?? DatabaseLanguage.fromCode(appLocale.value.languageCode);

  String collectionName([DatabaseLanguage? language]) =>
      '${_collection}_${resolveLanguage(language).name}';

  CollectionReference<Map<String, dynamic>> scores(
          [DatabaseLanguage? language]) =>
      FirebaseFirestore.instance.collection(collectionName(language));
}
