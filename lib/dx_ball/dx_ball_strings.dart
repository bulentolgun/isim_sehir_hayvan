import '../database/database_manifest.dart';

class DxBallStrings {
  const DxBallStrings(this.language);

  factory DxBallStrings.fromCode(String code) =>
      DxBallStrings(DatabaseLanguage.fromCode(code));

  final DatabaseLanguage language;

  String t(String tr, String en, String de, String es) =>
      language.text(tr, en, de, es);

  String get title => t(
        'Tuğla Kırıcı',
        'Brick Breaker',
        'Steinbrecher',
        'Rompeladrillos',
      );

  String get cardDescription => t(
        '24 neon bölüm, çoklu top, ateş topu, lazer ve patlayıcı tuğlalarla klasik arcade keyfi!',
        '24 neon levels with multi-ball, fireball, laser, and explosive bricks!',
        '24 Neon-Level mit Multiball, Feuerball, Laser und Explosivsteinen!',
        '¡24 niveles neón con multibola, bola de fuego, láser y ladrillos explosivos!',
      );

  String get subtitle => t(
        'Raketi kaydır, kapsülleri yakala, tüm tuğlaları kır!',
        'Slide the paddle, catch power-ups, and smash every brick!',
        'Bewege das Paddel, fange Kapseln und zerstöre alle Steine!',
        '¡Desliza la pala, atrapa cápsulas y rompe todos los ladrillos!',
      );

  String get playContinue => t('Oyuna Devam Et', 'Continue', 'Weiter spielen', 'Continuar');
  String get playLevel => t('Bölümü Başlat', 'Play Level', 'Level starten', 'Jugar nivel');
  String get levelsTitle => t('24 Bölüm', '24 Levels', '24 Level', '24 Niveles');
  String get leaderboard => t('Liderlik Tablosu', 'Leaderboard', 'Bestenliste', 'Clasificación');
  String get noScores => t(
        'Bu dilde henüz skor kaydedilmedi.',
        'No scores recorded in this language yet.',
        'In dieser Sprache gibt es noch keine Punkte.',
        'Aún no hay puntuaciones en este idioma.',
      );
  String get leaderboardError => t(
        'Sıralama yüklenemedi.',
        'Could not load the leaderboard.',
        'Die Bestenliste konnte nicht geladen werden.',
        'No se pudo cargar la clasificación.',
      );
  String get retry => t('Tekrar Dene', 'Try Again', 'Erneut versuchen', 'Reintentar');
  String get score => t('Puan', 'Score', 'Punkte', 'Puntos');
  String get stars => t('Yıldız', 'Stars', 'Sterne', 'Estrellas');
  String get levelShort => t('Bölüm', 'Lvl', 'Lvl', 'Niv');
  String levelLabel(int n) => t('Bölüm $n', 'Level $n', 'Level $n', 'Nivel $n');
  String get tapToLaunch => t(
        'Topu fırlatmak için dokun veya kaydır',
        'Tap or drag to launch the ball',
        'Tippen oder ziehen zum Starten',
        'Toca o desliza para lanzar la bola',
      );
  String get paused => t('Oyun Duraklatıldı', 'Game Paused', 'Pausiert', 'Juego en pausa');
  String get resume => t('Devam Et', 'Resume', 'Fortsetzen', 'Continuar');
  String get restartLevel => t('Yeniden Başlat', 'Restart', 'Neu starten', 'Reiniciar');
  String get levelSelect => t('Bölümler', 'Levels', 'Level', 'Niveles');
  String get levelCleared => t('Bölüm Tamamlandı!', 'Level Cleared!', 'Level geschafft!', '¡Nivel superado!');
  String get allCleared => t(
        'Tüm 24 Bölümü Tamamladın!',
        'You Cleared All 24 Levels!',
        'Alle 24 Level geschafft!',
        '¡Superaste los 24 niveles!',
      );
  String get nextLevel => t('Sonraki Bölüm', 'Next Level', 'Nächstes Level', 'Siguiente nivel');
  String get gameOver => t('Oyun Bitti', 'Game Over', 'Spiel vorbei', 'Fin del juego');
  String get livesBonus => t('Can Bonusu', 'Lives Bonus', 'Lebensbonus', 'Bono de vidas');
  String get pointsSuffix => t('P', 'Pts', 'Pkt', 'ptos.');
  String get soundOn => t('Sesi kapat', 'Mute sound', 'Ton aus', 'Silenciar');
  String get soundOff => t('Sesi aç', 'Unmute sound', 'Ton an', 'Activar sonido');
  String get pauseTooltip => t('Duraklat', 'Pause', 'Pause', 'Pausar');

  String get pwWide => t('Geniş Raket', 'Wide Paddle', 'Breites Paddel', 'Pala ancha');
  String get pwNarrow => t('Dar Raket +50', 'Narrow +50', 'Schmal +50', 'Estrecha +50');
  String get pwMulti => t('Çoklu Top ×3', 'Multi-Ball ×3', 'Multiball ×3', 'Multibola ×3');
  String get pwFire => t('Ateş Topu', 'Fireball', 'Feuerball', 'Bola de fuego');
  String get pwLaser => t('Lazer', 'Laser', 'Laser', 'Láser');
}
