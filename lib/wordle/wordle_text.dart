import 'package:flutter/widgets.dart';

class WordleText {
  const WordleText(this._language);

  WordleText.of(BuildContext context)
      : _language = Localizations.localeOf(context).languageCode;

  final String _language;

  String call(String tr, String en, String de, String es) =>
      switch (_language) {
        'en' => en,
        'de' => de,
        'es' => es,
        _ => tr,
      };

  String get title => call('KELİME BUL (WORDLE)', 'WORDLE', 'WORDLE', 'WORDLE');
  String get submit => call('GÖNDER', 'SUBMIT', 'SENDEN', 'ENVIAR');
  String get points => call('P', 'Pts', 'Pkt', 'ptos.');
  String get retry =>
      call('Tekrar dene', 'Try again', 'Erneut versuchen', 'Reintentar');
  String get newWord =>
      call('Yeni Kelime Başlat', 'New word', 'Neues Wort', 'Nueva palabra');
  String get packageError => call(
      'Wordle kelime paketi açılamadı.',
      'Could not open the Wordle word pack.',
      'Das Wordle-Wortpaket konnte nicht geöffnet werden.',
      'No se pudo abrir el paquete de Wordle.');
  String get roomMismatch => call(
      'Oda ile kelime paketi veya oyun ayarları uyuşmuyor.',
      'The room requires a matching word pack and game settings.',
      'Der Raum erfordert dasselbe Wortpaket und dieselben Spieleinstellungen.',
      'La sala requiere el mismo paquete y los mismos ajustes de juego.');

  String lengthError(int length) => call(
      'Lütfen $length harfli bir kelime girin.',
      'Enter a $length-letter word.',
      'Gib ein Wort mit $length Buchstaben ein.',
      'Introduce una palabra de $length letras.');

  String unknownWord(String word) => call(
      '"$word" sözlükte bulunamadı!',
      '"$word" was not found in the dictionary.',
      '„$word“ steht nicht im Wörterbuch.',
      '«$word» no está en el diccionario.');
}
