import 'crystal_flow_game.dart';

class CrystalStrings {
  const CrystalStrings(this.language);

  final String language;

  String _text(String tr, String en, String de, String es) =>
      switch (language) {
        'en' => en,
        'de' => de,
        'es' => es,
        _ => tr,
      };

  String get title => _text(
      'Kristal Akışı', 'Crystal Flow', 'Kristallfluss', 'Flujo Cristalino');
  String get cardDescription => _text(
      'Kristalleri diz, satırları temizle',
      'Stack crystals and clear rows',
      'Staple Kristalle und räume Reihen ab',
      'Apila cristales y despeja filas');
  String get goal => _text(
        'Düşen kristalleri döndür, satırları doldur. Art arda satır temizleyerek seri bonusu kazan.',
        'Rotate falling crystals and fill rows. Clear rows on consecutive drops to earn a streak bonus.',
        'Drehe fallende Kristalle und fülle Reihen. Räume bei mehreren Zügen in Folge Reihen ab, um einen Serienbonus zu erhalten.',
        'Gira los cristales y completa filas. Despeja filas en caídas consecutivas para ganar una bonificación de racha.',
      );
  String get difficulty =>
      _text('Zorluk seviyesi', 'Difficulty', 'Schwierigkeit', 'Dificultad');
  String difficultyName(CrystalDifficulty mode) => switch (mode) {
        CrystalDifficulty.easy => _text('Kolay', 'Easy', 'Leicht', 'Fácil'),
        CrystalDifficulty.medium => _text('Orta', 'Medium', 'Mittel', 'Media'),
        CrystalDifficulty.hard => _text('Zor', 'Hard', 'Schwer', 'Difícil'),
      };
  String difficultyDetail(CrystalDifficulty mode) => switch (mode) {
        CrystalDifficulty.easy => _text(
            'Geniş alan, sakin tempo',
            'Wide board, relaxed pace',
            'Breites Feld, ruhiges Tempo',
            'Tablero ancho, ritmo tranquilo'),
        CrystalDifficulty.medium => _text(
            'Dengeli alan ve hız',
            'Balanced space and speed',
            'Ausgewogenes Feld und Tempo',
            'Espacio y velocidad equilibrados'),
        CrystalDifficulty.hard => _text(
            'Dar alan, yüksek tempo',
            'Narrow board, quick pace',
            'Schmales Feld, hohes Tempo',
            'Tablero estrecho, ritmo rápido'),
      };

  String get start =>
      _text('Oyunu Başlat', 'Start Game', 'Spiel starten', 'Empezar');
  String get score => _text('Puan', 'Score', 'Punkte', 'Puntos');
  String get best => _text('Rekor', 'Best', 'Rekord', 'Récord');
  String get leaderboard =>
      _text('Liderlik Tablosu', 'Leaderboard', 'Bestenliste', 'Clasificación');
  String get deviceBest => _text('Cihaz rekorun', 'Your device record',
      'Dein Rekord auf diesem Gerät', 'Tu récord en este dispositivo');
  String get you => _text('Sen', 'You', 'Du', 'Tú');
  String get noScores => _text(
      'Bu zorluk seviyesinde henüz kayıtlı puan yok.',
      'No scores yet for this difficulty.',
      'Für diese Schwierigkeit gibt es noch keine Ergebnisse.',
      'Aún no hay puntuaciones en esta dificultad.');
  String get leaderboardError => _text(
      'Sıralama yüklenemedi.',
      'Could not load the leaderboard.',
      'Die Bestenliste konnte nicht geladen werden.',
      'No se pudo cargar la clasificación.');
  String get scoreSyncError => _text(
      'Skorun henüz çevrimiçi sıralamaya eklenemedi.',
      'Your score could not be synced to the leaderboard yet.',
      'Dein Ergebnis konnte noch nicht synchronisiert werden.',
      'Tu puntuación aún no se ha podido sincronizar.');
  String get retry =>
      _text('Tekrar dene', 'Try again', 'Erneut versuchen', 'Reintentar');
  String get lines => _text('Satır', 'Rows', 'Reihen', 'Filas');
  String get next => _text('Sıradaki', 'Next', 'Nächster', 'Siguiente');
  String get muteMusic => _text(
      'Müziği kapat', 'Mute music', 'Musik ausschalten', 'Silenciar música');
  String get unmuteMusic =>
      _text('Müziği aç', 'Unmute music', 'Musik einschalten', 'Activar música');
  String get pause => _text('Duraklat', 'Pause', 'Pausieren', 'Pausar');
  String get paused => _text(
      'Oyun duraklatıldı', 'Game paused', 'Spiel pausiert', 'Juego en pausa');
  String get resume => _text('Devam Et', 'Resume', 'Fortsetzen', 'Continuar');
  String get finished =>
      _text('Oyun Bitti', 'Game Over', 'Spiel vorbei', 'Fin de la partida');
  String get replay =>
      _text('Tekrar Oyna', 'Play Again', 'Noch einmal', 'Jugar de nuevo');
  String get changeMode => _text('Zorluk Değiştir', 'Change Difficulty',
      'Schwierigkeit ändern', 'Cambiar dificultad');
  String get board => _text('Kristal tahtası', 'Crystal board', 'Kristallfeld',
      'Tablero de cristales');
  String get left =>
      _text('Sola kaydır', 'Move left', 'Nach links', 'Mover a la izquierda');
  String get right =>
      _text('Sağa kaydır', 'Move right', 'Nach rechts', 'Mover a la derecha');
  String get rotate => _text('Döndür', 'Rotate', 'Drehen', 'Girar');
  String get down =>
      _text('Bir sıra indir', 'Move down', 'Absenken', 'Bajar una fila');
  String get drop => _text('Hemen düşür', 'Drop instantly',
      'Sofort fallen lassen', 'Soltar de golpe');
  String streak(int count) =>
      _text('$count× seri', '$count× streak', '$count× Serie', 'Racha ×$count');
  String get keys => _text(
        '← → Kaydır  ·  ↑ Döndür  ·  ↓ İndir  ·  Boşluk Hemen düşür',
        '← → Move  ·  ↑ Rotate  ·  ↓ Down  ·  Space Drop',
        '← → Bewegen  ·  ↑ Drehen  ·  ↓ Absenken  ·  Leertaste Fallen lassen',
        '← → Mover  ·  ↑ Girar  ·  ↓ Bajar  ·  Espacio Soltar',
      );
}
