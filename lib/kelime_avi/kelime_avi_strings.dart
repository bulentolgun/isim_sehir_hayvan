import '../database/database_manifest.dart';

class KelimeAviStrings {
  const KelimeAviStrings(this.language);

  factory KelimeAviStrings.fromCode(String code) =>
      KelimeAviStrings(DatabaseLanguage.fromCode(code));

  final DatabaseLanguage language;

  String t(String tr, String en, String de, String es) =>
      language.text(tr, en, de, es);

  String get title => t(
        'Kelime Avı 4×4',
        'Word Hunt 4×4',
        'Wortjagd 4×4',
        'Caza de Palabras 4×4',
      );

  String get cardDescription => t(
        '4×4 harf tablosunda parmağını kaydır, çarpanları topla, en çok kelimeyi bul!',
        'Swipe across the 4×4 grid, grab multipliers, and find the most words!',
        'Wische über das 4×4-Feld, sammle Multiplikatoren und finde die meisten Wörter!',
        '¡Desliza por el tablero 4×4, consigue multiplicadores y encuentra más palabras!',
      );

  String get menuSubtitle => t(
        'Komşu harfleri birleştirerek süre dolmadan en yüksek puanı topla.',
        'Connect adjacent letters and score as high as you can before time runs out.',
        'Verbinde benachbarte Buchstaben und sammle vor Ablauf der Zeit die meisten Punkte.',
        'Une letras adyacentes y consigue la mayor puntuación antes de que acabe el tiempo.',
      );

  String get soloButton => t(
        'Tek Başına Oyna',
        'Play Solo',
        'Allein spielen',
        'Jugar solo',
      );

  String get soloSubtitle => t(
        'Süreye karşı yarış, tüm kelimeleri keşfet ve rekor kır',
        'Race the clock, discover hidden words, and beat your record',
        'Spiele gegen die Zeit, entdecke Wörter und knacke deinen Rekord',
        'Compite contra el reloj, descubre palabras y supera tu récord',
      );

  String get friendsButton => t(
        'Arkadaşlarla Oyna (2–10 Kişi)',
        'Play with Friends (2–10)',
        'Mit Freunden spielen (2–10)',
        'Jugar con amigos (2–10)',
      );

  String get friendsSubtitle => t(
        'Aynı 4×4 tahtada eş zamanlı yarış, oda kur veya kodla katıl',
        'Compete live on the exact same 4×4 board — create or join a room',
        'Spielt gleichzeitig auf demselben 4×4-Feld – Raum erstellen oder beitreten',
        'Compite en vivo en el mismo tablero 4×4: crea o únete a una sala',
      );

  String get leaderboardTitle => t(
        'Kelime Avı Sıralaması',
        'Word Hunt Leaderboard',
        'Wortjagd-Bestenliste',
        'Clasificación de Caza de Palabras',
      );

  String get durationLabel => t(
        'Tur Süresi',
        'Round duration',
        'Rundendauer',
        'Duración de la ronda',
      );

  String secondsShort(int seconds) => t(
        '$seconds sn',
        '${seconds}s',
        '${seconds}s',
        '${seconds}s',
      );

  String get arenaTitle => t(
        'Kelime Avı Arenası (2–10 Kişi)',
        'Word Hunt Arena (2–10 players)',
        'Wortjagd-Arena (2–10 Personen)',
        'Arena de Caza de Palabras (2–10)',
      );

  String get createRoom => t('Oda Kur', 'Create room', 'Raum erstellen', 'Crear sala');
  String get joinByCode => t('Kodla Katıl', 'Join by code', 'Mit Code beitreten', 'Unirse con código');
  String get joinRoomTitle => t('Odaya Katıl', 'Join room', 'Raum beitreten', 'Unirse a la sala');
  String get cancel => t('İptal', 'Cancel', 'Abbrechen', 'Cancelar');
  String get join => t('Katıl', 'Join', 'Beitreten', 'Unirse');
  String get roomCodeCopied => t(
        'Oda kodu kopyalandı!',
        'Room code copied!',
        'Raumcode kopiert!',
        '¡Código de sala copiado!',
      );
  String get waitingForPlayers => t(
        'En az 2 oyuncu gerekli',
        'At least 2 players needed',
        'Mindestens 2 Spieler nötig',
        'Se necesitan al menos 2 jugadores',
      );
  String get startGame => t('Oyunu Başlat', 'Start game', 'Spiel starten', 'Empezar partida');
  String get waitingHost => t(
        'Kurucu oyunu başlatıyor...',
        'Waiting for host to start...',
        'Warte auf den Host...',
        'Esperando al anfitrión...',
      );
  String get leave => t('Ayrıl', 'Leave', 'Verlassen', 'Salir');
  String get rotateTooltip => t(
        'Tahtayı döndür',
        'Rotate board',
        'Brett drehen',
        'Girar tablero',
      );
  String get swipeHint => t(
        'Kelime bulmak için parmağını harfler üzerinde kaydır',
        'Swipe across adjacent letters to form words',
        'Wische über benachbarte Buchstaben, um Wörter zu bilden',
        'Desliza sobre letras adyacentes para formar palabras',
      );
  String get alreadyFound => t(
        'Zaten bulundu',
        'Already found',
        'Bereits gefunden',
        'Ya encontrada',
      );
  String get tooShort => t(
        'En az 3 harf gerekli',
        'At least 3 letters needed',
        'Mindestens 3 Buchstaben nötig',
        'Mínimo 3 letras',
      );
  String get invalidWord => t(
        'Sözlükte yok',
        'Not in dictionary',
        'Nicht im Wörterbuch',
        'No está en el diccionario',
      );
  String get roundFinished => t(
        'Süre Doldu!',
        'Time’s Up!',
        'Zeit abgelaufen!',
        '¡Se acabó el tiempo!',
      );
  String get foundWordsTab => t('Buldukların', 'Found', 'Gefunden', 'Encontradas');
  String get missedWordsTab => t('Kaçırılanlar', 'Missed', 'Verpasst', 'Perdidas');
  String get playAgain => t('Yeni Tahta', 'New board', 'Neues Feld', 'Nuevo tablero');
  String get nextRound => t('Yeni Tur Başlat', 'Start next round', 'Nächste Runde starten', 'Nueva ronda');
  String get backToMenu => t('Menüye Dön', 'Back to menu', 'Zurück zum Menü', 'Volver al menú');
  String get exitConfirmTitle => t(
        'Oyundan çıkılsın mı?',
        'Leave this round?',
        'Runde verlassen?',
        '¿Salir de la partida?',
      );
  String get exitConfirmBody => t(
        'Şu ana kadar bulduğun puanlar bu turda kaydedilmez.',
        'Your score from this unfinished round won’t be saved.',
        'Deine Punkte aus dieser laufenden Runde werden nicht gespeichert.',
        'Tu puntuación de esta ronda sin terminar no se guardará.',
      );
  String get stay => t('Devam Et', 'Keep playing', 'Weiterspielen', 'Seguir');
  String get exit => t('Çık', 'Leave', 'Verlassen', 'Salir');
  String get preparingBoard => t(
        '4×4 tahta hazırlanıyor...',
        'Preparing 4×4 board...',
        '4×4-Feld wird vorbereitet...',
        'Preparando tablero 4×4...',
      );
  String get longestWord => t('En Uzun', 'Longest', 'Längstes', 'Más larga');
  String get wordsCount => t('Kelime', 'Words', 'Wörter', 'Palabras');
  String get scoreLabel => t('Puan', 'Score', 'Punkte', 'Puntos');
  String get standings => t('Tur Sıralaması', 'Round standings', 'Rundenwertung', 'Clasificación');
  String get howToPlayTitle => t(
        'Nasıl Oynanır?',
        'How to play',
        'Spielregeln',
        'Cómo jugar',
      );
  String get howToPlayBody => t(
        '• 4×4 tablodaki yatay, dikey veya çapraz komşu harfler üzerinde parmağını kaydırarak en az 3 harfli kelimeler oluştur.\n'
        '• Aynı kareyi bir kelimede iki kez kullanamazsın; önceki harfe geri dönerek son seçimi geri alabilirsin.\n'
        '• Pembe x3 ve turuncu x2 çarpanlı kareler harfin puanını katlar; 5+ harfli kelimeler ekstra uzunluk bonusu verir.\n'
        '• Sağ üstteki döndürme düğmesiyle tahtayı 90° çevirip farklı açılardan yeni kelimeler görebilirsin.',
        '• Swipe across horizontally, vertically, or diagonally adjacent letters to form words of 3+ letters.\n'
        '• Each tile can be used once per word; drag back to the previous tile to undo.\n'
        '• Pink x3 and amber x2 tiles multiply that letter’s points; words of 5+ letters award a length bonus.\n'
        '• Tap the rotate button to spin the board 90° and spot words from a fresh angle.',
        '• Wische über waagerecht, senkrecht oder diagonal benachbarte Buchstaben für Wörter ab 3 Buchstaben.\n'
        '• Jedes Feld darf pro Wort nur einmal genutzt werden; ziehe zurück, um den letzten Schritt rückgängig zu machen.\n'
        '• Rosa x3- und orange x2-Felder vervielfachen den Buchstabenwert; Wörter ab 5 Buchstaben geben einen Längenbonus.\n'
        '• Nutze die Drehen-Taste, um das Feld um 90° zu drehen.',
        '• Desliza por letras adyacentes (horizontal, vertical o diagonal) para formar palabras de 3 o más letras.\n'
        '• Cada casilla se usa una sola vez por palabra; vuelve a la anterior para deshacer.\n'
        '• Las casillas x3 y x2 multiplican el valor de la letra; las palabras de 5+ letras dan bonificación.\n'
        '• Pulsa girar para rotar el tablero 90° y descubrir nuevas palabras.',
      );
  String get packageMismatch => t(
        'Oda paketi veya ayarları uyumsuz. Menüye dönüp yeniden katılın.',
        'Room package or settings are incompatible. Return to menu and rejoin.',
        'Das Raumpaket stimmt nicht überein. Kehre zum Menü zurück.',
        'El paquete de la sala no coincide. Vuelve al menú.',
      );
  String get disconnected => t(
        'Bağlantı zaman aşımı nedeniyle odadan ayrıldın.',
        'You left the room because the connection timed out.',
        'Du hast den Raum wegen eines Verbindungsabbruchs verlassen.',
        'Saliste de la sala porque se agotó el tiempo de conexión.',
      );
  String get roomClosed => t(
        'Oda kapatıldı.',
        'The room was closed.',
        'Der Raum wurde geschlossen.',
        'La sala se cerró.',
      );
  String get noWordsFoundYet => t(
        'Henüz kelime bulunmadı.',
        'No words found yet.',
        'Noch keine Wörter gefunden.',
        'Aún no has encontrado palabras.',
      );
  String get allWordsFound => t(
        'İnanılmaz! Tahtadaki tüm kelimeleri buldun!',
        'Incredible! You found every word on the board!',
        'Unglaublich! Du hast alle Wörter gefunden!',
        '¡Increíble! ¡Encontraste todas las palabras!',
      );
}
