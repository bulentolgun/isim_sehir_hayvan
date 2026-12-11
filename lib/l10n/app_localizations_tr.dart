// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get gameTitle => 'İsim Şehir Hayvan Oyunu';

  @override
  String get gameSubtitle => 'Zekanı yarıştır, rakibini geride bırak!';

  @override
  String get readyButton => 'HAZIR 👍';

  @override
  String get finishTurnButton => 'DUR!';

  @override
  String get nameTooShortError => 'İsminiz en az 2 harften oluşmalıdır!';

  @override
  String get profanityNameError =>
      'Uygunsuz takma ad tespiti! Lütfen başka bir isim seçin.';

  @override
  String get connectionTimeoutError =>
      'Bağlantı zaman aşımına uğradı! Lütfen internetinizi kontrol edin.';

  @override
  String get serverConnectionError =>
      'Sunucuya bağlanılamadı. Lütfen tekrar deneyin.';

  @override
  String get defaultPlayerName => 'Oyuncu';

  @override
  String get menuTooltip => 'Menü';

  @override
  String get welcomeContestant => 'Hoş geldin Yarışmacı! 🎮';

  @override
  String get gameRules => 'Oyun Kuralları';

  @override
  String get gameRulesSubtitle => 'Puanlama ve yarışma rehberi';

  @override
  String get privacyPolicy => 'İsim Şehir Oyunu Gizlilik Politikası';

  @override
  String get privacyPolicySubtitle => 'Veri kullanımı ve gizlilik haklarınız';

  @override
  String get contactUs => 'Bize Ulaşın';

  @override
  String get contactUsSubtitle => 'Şikayet, öneri ve destek';

  @override
  String get versionText => 'Versiyon 1.0.0';

  @override
  String get lastLoggedInPlayer => 'Son Giriş Yapan Oyuncu';

  @override
  String get continueWithSamePlayer => 'Aynı Oyuncuyla Devam Et';

  @override
  String get loginWithDifferentName => 'Farklı bir isimle giriş yap';

  @override
  String get returnToProfile => 'profiline dön';

  @override
  String get playerNameLabel => 'Oyuncu Adınız';

  @override
  String get customizeAvatar => 'Avatarını Özelleştir';

  @override
  String get chooseExpression => 'İfade Seç:';

  @override
  String get chooseAccessory => 'Aksesuar Seç:';

  @override
  String get chooseThemeColor => 'Tema Rengi Seç:';

  @override
  String get aiProfanityError =>
      'Bu kullanıcı adı uygunsuz ifadeler içeriyor! Lütfen başka bir isim seçin.';

  @override
  String get loginAndStart => 'Giriş Yap ve Başla';

  @override
  String get chooseGameMode => 'OYUN MODU SEÇİN';

  @override
  String get welcomePlayer => 'Hoş geldin';

  @override
  String get howToPlay => 'Nasıl oynamak istersin?';

  @override
  String get playWithFriends => 'Arkadaşlarınla Oyna (2-10 Kişi)';

  @override
  String get findOpponent => 'Rakip Bul (Hızlı Kapışma)';

  @override
  String get returnToLogin => 'Giriş Sayfasına Dön';

  @override
  String get scoreText => 'Puan';

  @override
  String get rankText => 'Sıra';

  @override
  String get friendRoomTitle => 'ARKADAŞ ODASI';

  @override
  String get tournamentRoundsTitle => 'TURNUVA TUR SAYISI';

  @override
  String friendRoomSubtitle(String playerName) {
    return 'Hoş geldin $playerName! Oda açıp arkadaş grubunu davet edebilirsin.';
  }

  @override
  String tournamentRoundsSubtitle(String playerName) {
    return 'Hoş geldin $playerName, kaç tur yarışmak istersiniz?';
  }

  @override
  String get createRoomButton => 'Oda Oluştur (2-10 Kişi)';

  @override
  String get joinWithCodeButton => 'Oda Kodu ile Katıl';

  @override
  String get quickMatch => 'Hızlı Kapışma';

  @override
  String get standardLeague => 'Standart Lig';

  @override
  String get marathonGiants => 'Maraton Devleri';

  @override
  String get goBackButton => 'Geri Dön';

  @override
  String get roundText => 'TUR';

  @override
  String get searchingOpponent => 'Rakip Aranıyor';

  @override
  String get waitingForOpponent => 'Rakip bekleniyor...';

  @override
  String get matchFound => 'Eşleşme Tamam!';

  @override
  String get timeText => 'Süre';

  @override
  String get roomClosedOrNotFound => 'Oda kapatıldı veya bulunamadı.';

  @override
  String get gameRoom => 'Oyun Odası';

  @override
  String get roomCode => 'ODA KODU';

  @override
  String get copyButton => 'Kopyala';

  @override
  String get roomCodeCopied => 'Oda kodu panoya kopyalandı!';

  @override
  String get inviteFriend => 'Arkadaşını Davet Et';

  @override
  String get joinedPlayers => 'Katılan Oyuncular';

  @override
  String get youText => 'Sen';

  @override
  String get leaveButton => 'Ayrıl';

  @override
  String get startGameButton => 'Oyunu Başlat';

  @override
  String get enterRoomCode => 'Oda Kodunu Girin';

  @override
  String get cancelButton => 'İptal';

  @override
  String get joinButton => 'Katıl';

  @override
  String get roomFullError => 'Oda kapasitesi dolu (Maksimum 10 kişi)!';

  @override
  String get roomNotFoundError => 'Böyle bir oda bulunamadı!';

  @override
  String get rulesPageTitle => '📜 Oyun Kuralları';

  @override
  String get rule1Title => '1. Harf Kuralı';

  @override
  String get rule1Desc =>
      'Her turun başında rastgele bir harf seçilir. Yazacağınız tüm kelimeler bu harf ile başlamalıdır.';

  @override
  String get rule2Title => '2. Kategori Puanlaması';

  @override
  String get rule2Desc =>
      '• İki oyuncu aynı doğru kelimeyi yazarsa: 5 Puan\n• İki oyuncu farklı doğru kelimeler yazarsa: 10 Puan\n• Sadece tek oyuncu doğru kelime yazarsa: 20 Puan\n• Doğru bilinen en uzun kelimeye: +2 Puan Bonus\n• Maçı kazanan oyuncu +100 Puan alır.';

  @override
  String get rule3Title => '3. Turu Erken Bitirme & 20 Sn Kuralı';

  @override
  String get rule3Desc =>
      'En az 5 kategoriyi doldurduğunuzda \'TURU BİTİR\' butonuna basabilirsiniz. Sayaç anında 20 saniyeye düşer ve tur sonunda +10 Zaman Bonusu kazanırsınız.';

  @override
  String get rule4Title => '4. 🏆 Maç Sonu Galibiyet Bonusu';

  @override
  String get rule4Desc =>
      '• Maç bittiğinde, maçı kim kazandıysa genel puanına ve liderlik tablosuna kaydedilmek üzere +100 Galibiyet Bonusu eklenir.\n• Beraberlik durumunda kimseye ekstra +100 eklenmez, sadece maçta toplanan ham puanlar genel skora yansır.';

  @override
  String get rule5Title => '5. Geçerli Kelimeler';

  @override
  String get rule5Desc =>
      'Eşya, Hayvan, Bitki ve Ülke kategorilerinde sadece gerçek ve somut kelimeler kabul edilir. TDK\'deki soyut veya kural dışı kelimeler puan almaz.';

  @override
  String get understoodButton => 'ANLADIM, OYUNA DÖN 👍';

  @override
  String get contactUsTitle => 'Bize Ulaşın';

  @override
  String get feedbackSuccess =>
      'Geri bildiriminiz başarıyla iletildi. Teşekkür ederiz! 🎉';

  @override
  String get feedbackError => 'Mesaj gönderilirken hata oluştu:';

  @override
  String get anonymousPlayer => 'Anonim Oyuncu';

  @override
  String get feedbackHeader => 'Görüşleriniz Bizim İçin Değerli!';

  @override
  String feedbackSubtitle(String playerName) {
    return 'Hoş geldin $playerName! Oyunla ilgili şikayet, öneri veya karşılaştığın hataları bize iletebilirsin.';
  }

  @override
  String get feedbackSubjectLabel => 'Konu / Bildirim Türü';

  @override
  String get emailLabel => 'E-Posta Adresiniz (Geri dönüş için)';

  @override
  String get invalidEmailError => 'Lütfen geçerli bir e-posta adresi girin.';

  @override
  String get messageLabel => 'Mesajınız';

  @override
  String get messageHint =>
      'Düşüncelerinizi veya karşılaştığınız sorunu detaylıca yazabilirsiniz...';

  @override
  String get emptyMessageError => 'Lütfen mesajınızı yazın.';

  @override
  String get shortMessageError =>
      'Lütfen en az 10 karakterlik bir açıklama yazın.';

  @override
  String get sendingButton => 'Gönderiliyor...';

  @override
  String get sendMessageButton => 'Mesajı Gönder';

  @override
  String get feedbackTypeSuggestion => 'Öneri';

  @override
  String get feedbackTypeComplaint => 'Şikayet';

  @override
  String get feedbackTypeBug => 'Hata Bildirimi';

  @override
  String get feedbackTypeOther => 'Diğer';

  @override
  String get cheatingWarning =>
      'Oyun ekranından 5 saniyeden fazla ayrıldığınız için kağıdınıza el konuldu!';

  @override
  String playerEliminatedWarning(String playerName) {
    return '⚠️ $playerName boş kağıt verdiği (veya koptuğu) için elendi!';
  }

  @override
  String get newHostWarning =>
      '👑 Kurucu ayrıldı. Odanın yeni kurucusu sizsiniz!';

  @override
  String get winByForfeitTitle => 'Hükmen Galibiyet! 🏆';

  @override
  String get winByForfeitDesc =>
      'Diğer tüm oyuncuların bağlantısı koptuğu için oyunu hükmen kazandınız!';

  @override
  String get goToResultsButton => 'Sonuç Sayfasına Git';

  @override
  String get eliminatedTitle => 'Elendiniz! ❌';

  @override
  String get eliminatedDesc =>
      'Hiçbir kategoriye kelime yazmadığınız için (veya bağlantınız koptuğu için) bu oyundan elendiniz.';

  @override
  String get returnToMainMenuButton => 'Ana Menüye Dön';

  @override
  String wrongLetterWarning(String letter) {
    return 'Girdiğiniz kelime \'$letter\' harfi ile başlamalıdır!';
  }

  @override
  String get inappropriateWordWarning => 'Uygunsuz kelime tespiti!';

  @override
  String get singleNameWarning =>
      'İsim bölümüne sadece tek bir isim girebilirsiniz!';

  @override
  String get connectionError => 'Bağlantı sorunu!';

  @override
  String get checkingWords => 'Kelimeler Kontrol Ediliyor... 🚀';

  @override
  String get answersSavedWaiting =>
      'Cevaplarınız Kaydedildi! 🚀\nDiğer Oyuncular Bekleniyor...';

  @override
  String get noOpponent => 'Rakip Yok';

  @override
  String roundNumberLabel(int roundNo) {
    return '$roundNo. TUR';
  }

  @override
  String get timeBonus => 'ZAMAN BONUSU';

  @override
  String get everyoneReady => ' Herkes Hazır! İlerleniyor...';

  @override
  String playersReady(int ready, int total) {
    return '⏳ $ready / $total Oyuncu Hazır';
  }

  @override
  String get waitingReady => 'HAZIR BEKLİYOR...';

  @override
  String seeResultsWithTimer(int time) {
    return 'SONUÇLARI GÖR 🏆 ($time sn)';
  }

  @override
  String readyWithTimer(int time) {
    return 'HAZIRIM 👍 ($time sn)';
  }

  @override
  String get appTitle => 'İsim Şehir Hayvan Oyunu';

  @override
  String tourProgress(int current, int total) {
    return 'Tur: $current / $total';
  }

  @override
  String secondsLeft(int sec) {
    return '$sec sn';
  }

  @override
  String currentLetterLabel(String letter) {
    return 'Harf: $letter';
  }

  @override
  String categoryLabel(String category) {
    return '$category Kategorisi';
  }

  @override
  String get typeYourWordHint => 'Kelimenizi buraya yazın...';

  @override
  String get twentySecondsRule => '⚡ 20 SANİYE KURALI BAŞLATILDI!';

  @override
  String get waitingForTimeEnd => 'Sürenin Bitmesi Bekleniyor...';

  @override
  String get last20SecondsNoBonus => 'SON 20 SANİYE (BONUS KAPANDI)';

  @override
  String get finishTurnWithBonus => 'TURU BİTİR (+10 ZAMAN BONUSU)';

  @override
  String get finishTurnMinWords => 'TURU BİTİR (EN AZ 5 KELİME YAZIN)';

  @override
  String get previousButton => '◄ Önceki';

  @override
  String get nextButton => 'Sonraki ►';

  @override
  String get catName => 'İsim';

  @override
  String get catCity => 'Şehir';

  @override
  String get catAnimal => 'Hayvan';

  @override
  String get catPlant => 'Bitki';

  @override
  String get catObject => 'Eşya';

  @override
  String get catCountry => 'Ülke';

  @override
  String get matchWinnerTitle => 'MAÇIN GALİBİSİN! 🎉';

  @override
  String get matchTieTitle => 'LİDERLİĞİ PAYLAŞTIN!';

  @override
  String get matchLoserTitle => 'MAÇI KAYBETTİN!';

  @override
  String get matchRankingTitle => 'MAÇ SIRALAMASI';

  @override
  String get youLabel => '(Sen)';

  @override
  String get overallStatsTitle => 'GENEL İSTATİSTİK DURUMUN';

  @override
  String get overallScoreLabel => 'Genel Puanın:';

  @override
  String get rankingLabel => 'Sıralaman:';

  @override
  String wentUpLabel(int diff) {
    return '(▲ $diff Yükseldin)';
  }

  @override
  String wentDownLabel(int diff) {
    return '(▼ $diff Geriledin)';
  }

  @override
  String get noChangeLabel => '(- Değişmedi)';

  @override
  String get returnToHomeButton => 'Ana Sayfaya Dön';

  @override
  String get pointsSuffix => 'P';

  @override
  String get privacyPolicyTitle => 'Gizlilik Politikası';

  @override
  String get privacyLastUpdate => 'Son Güncelleme: 9 Ağustos 2026';

  @override
  String get privacyIntro =>
      'Bu gizlilik politikası, İsim Şehir mobil uygulamasını kullanan oyuncularımızın gizliliğini koruma taahhüdümüzü açıklamaktadır. Uygulamamızı kullanarak bu politikada belirtilen veri işleme süreçlerini kabul etmiş sayılırsınız.';

  @override
  String get privacySection1Title => '1. Toplanan Veriler ve Kullanım Amacı';

  @override
  String get privacySection1Text =>
      '• Kişisel Veriler: Uygulamamız e-posta adresi, gerçek ad-soyad, T.C. kimlik numarası veya hassas konum gibi kişisel verileri toplamaz, cihazınıza kaydetmez ve sizden talep etmez.\n\n• Takma Ad ve Skorlar: Kullanıcıların belirledikleri rastgele takma adlar ve oyun skorları, sadece rakip eşleşmelerinde ve liderlik tablosunda sıralama göstermek amacıyla Firebase üzerinde güvenle saklanır.';

  @override
  String get privacySection2Title => '2. Reklamlar ve Üçüncü Taraf';

  @override
  String get privacySection2Text =>
      'Uygulamamızın ücretsiz sunulabilmesi amacıyla Google AdMob kullanılmaktadır. AdMob, kullanıcılara uygun reklamlar sunmak için cihaz reklam kimliklerini kullanabilir. Ayrıca hataları tespit etmek için anonim veriler toplayan Firebase Crashlytics kullanılmaktadır.';

  @override
  String get privacySection3Title => '3. Çocukların Gizliliği';

  @override
  String get privacySection3Text =>
      'İsim Şehir oyunu her yaşa hitap eder. Uygulamamız 13 yaşından küçük çocuklardan bilerek herhangi bir kişisel veri (isim, e-posta, konum) toplamaz.';

  @override
  String get privacySection4Title => '4. Veri Güvenliği ve İletişim';

  @override
  String get privacySection4Text =>
      'Toplanan hiçbir veri pazarlama amacıyla satılmaz ve paylaşılmaz. Sistemdeki takma adlarınızın ve skorlarınızın silinmesini isterseniz, bulentolgun75@gmail.com adresi üzerinden bizimle iletişime geçebilirsiniz.';

  @override
  String get closeButton => 'Kapat ve Geri Dön';

  @override
  String get inviteTitle => 'İsim Şehir Hayvan oynamaya davet edildin! 🎮';

  @override
  String get inviteBody => 'Sen de gel, yarışalım!';

  @override
  String get inviteRoomCode => '📌 Oda Kodun:';

  @override
  String get inviteLink => '🔗 Hemen Katıl:';

  @override
  String get friendsButton => 'Arkadaşlar';

  @override
  String get tabMyList => 'Listem';

  @override
  String get tabRequests => 'İstekler';

  @override
  String get tabSearch => 'Ara';

  @override
  String get emptyFriendList =>
      'Henüz hiç arkadaşın yok.\n\'Ara\' sekmesinden ekleyebilirsin!';

  @override
  String get emptyRequests => 'Bekleyen arkadaşlık isteğin yok.';

  @override
  String get searchFriendHint => 'Arkadaşının adını tam olarak yaz...';

  @override
  String get searchUserButton => 'KULLANICI ARA';

  @override
  String get cannotAddSelf => 'Kendinize arkadaşlık isteği gönderemezsiniz!';

  @override
  String get newOpponent => 'Yeni Rakip';

  @override
  String get addButton => 'Ekle';

  @override
  String get wantsToBeFriend => 'Arkadaş olmak istiyor';

  @override
  String get onlineStatus => 'Çevrimiçi';

  @override
  String get offlineStatus => 'Çevrimdışı';

  @override
  String get inviteButton => 'Davet Et';

  @override
  String get inviteSentText => 'adlı oyuncuya davet gönderildi!';

  @override
  String get gameInviteTitle => 'OYUN DAVETİ!';

  @override
  String get gameInviteBody =>
      'seni bir maça davet ediyor!\nKatılmak ister misin?';

  @override
  String get rejectButton => 'Reddet';

  @override
  String get acceptButton => 'Kabul Et';

  @override
  String get roomExpired => 'Oda artık mevcut değil veya oyun başladı!';

  @override
  String get inviteDownloadAppStore => 'App Store\'dan indir';

  @override
  String get inviteDownloadGooglePlay => 'Google Play\'den indir';

  @override
  String get inviteContinueOnWeb => 'Web’den devam et';

  @override
  String kelimeIslemPoints(int points) {
    return '$points Puan';
  }

  @override
  String kelimeIslemGainedPoints(int points) {
    return '+$points Puan';
  }

  @override
  String get kelimeIslemNumberGoal => 'Hedef Sayıya Ulaş';

  @override
  String kelimeIslemExampleWord(String word) {
    return 'Örnek kelime: $word';
  }

  @override
  String get kelimeIslemGuest => 'Misafir';

  @override
  String kelimeIslemInviteTitle(String game) {
    return '🎮 $game Daveti';
  }

  @override
  String kelimeIslemInviteBody(String player, String game) {
    return '$player seni $game oyununa davet ediyor.';
  }

  @override
  String get kelimeIslemInviteFailed => 'Davet açılamadı.';

  @override
  String get kelimeIslemShareFailed =>
      'Davet paylaşılamadı. Oda kodunu kopyalayabilirsin.';

  @override
  String get kelimeIslemCardSubtitle => 'Kelime ve matematik yarışması';

  @override
  String get kelimeIslemOpenPackError => 'Kelime paketi açılamadı.';

  @override
  String get kelimeIslemChooseJokerLetter =>
      '★ Joker Yerine Geçsin İstediğin Harfi Seç';

  @override
  String kelimeIslemNoValidWord(int points, String sampleWord) {
    return 'Geçerli bir kelime kurulmadı ($points Puan). Örnek kelime: $sampleWord';
  }

  @override
  String kelimeIslemValidWord(String word, int points) {
    return 'Harika! \"$word\" geçerli (+$points Puan) 🎉';
  }

  @override
  String kelimeIslemInvalidWord(int points, String word, String sampleWord) {
    return '\"$word\" sözlükte bulunamadı ($points Puan). Örnek kelime: $sampleWord';
  }

  @override
  String get kelimeIslemInvalidOperation =>
      'Bu iki sayı ile geçerli tam sonuç çıkmıyor!';

  @override
  String kelimeIslemExactResult(int target, int points) {
    return 'Tam İsabet! $target sayısına ulaştın (+$points Puan) 🎯';
  }

  @override
  String kelimeIslemClosestResult(int result, int difference, int points) {
    return 'En yakın sonuç: $result (Fark: $difference → +$points Puan)';
  }

  @override
  String get kelimeIslemHeader => 'BİR KELİME BİR İŞLEM';

  @override
  String get kelimeIslemLongestWords => 'Oluşturulabilecek En Uzun Kelimeler';

  @override
  String get kelimeIslemShowResults => 'SONUÇLARI GÖR';

  @override
  String get kelimeIslemNextRoundHeader => 'SONRAKİ TUR';

  @override
  String get kelimeIslemWordRound => 'BİR KELİME TURU';

  @override
  String get kelimeIslemWordHint => 'Harflere dokunarak kelime oluştur...';

  @override
  String get kelimeIslemUndo => 'Geri Al';

  @override
  String get kelimeIslemConfirmWord => 'Kelimeyi Onayla';

  @override
  String get kelimeIslemNumberRound => 'BİR İŞLEM TURU';

  @override
  String get kelimeIslemTarget => 'HEDEF SAYI';

  @override
  String get kelimeIslemConfirmResult => 'Sonucu Onayla';

  @override
  String kelimeIslemRoundsComplete(int rounds) {
    return '$rounds TUR TAMAMLANDI!';
  }

  @override
  String get kelimeIslemGuestScoreNote =>
      'Misafir puanları çevrimiçi kaydedilmez.';

  @override
  String get kelimeIslemScoreSaveFailed => 'Puan kaydedilemedi. Tekrar dene.';

  @override
  String get kelimeIslemRetrySave => 'PUANI TEKRAR KAYDET';

  @override
  String get kelimeIslemSoloScoreSaved =>
      'Tek Kişilik ve Toplam puana kaydedildi ✓';

  @override
  String get kelimeIslemPlayAgain => 'YENİDEN OYNA';

  @override
  String get kelimeIslemBackToMenu => 'Menüye Dön';

  @override
  String get kelimeIslemWordTooShort =>
      'En az 3 harfli geçerli bir kelime kur (Joker seçtiysen harf yaz).';

  @override
  String get kelimeIslemCheckingPack => 'Kelime paketi kontrol ediliyor...';

  @override
  String kelimeIslemUnknownWord(String word) {
    return '❌ \"$word\" sözlükte bulunamadı. Tekrar deneyebilirsin!';
  }

  @override
  String get kelimeIslemSubmissionFailed => 'Cevap gönderilemedi. Tekrar dene.';

  @override
  String get kelimeIslemInvalidSubtraction =>
      'Çıkarma sonucu pozitif bir tam sayı olmalıdır.';

  @override
  String kelimeIslemInvalidDivision(int dividend, int divisor) {
    return '$dividend sayısı $divisor sayısına tam bölünmüyor.';
  }

  @override
  String kelimeIslemBoardReset(int result) {
    return 'Tahta sıfırlandı. Kenardaki $result sonucu güvende! 📌';
  }

  @override
  String get kelimeIslemMatchResults => '🏆 MAÇ SONU PUAN TABLOSU';

  @override
  String get kelimeIslemRoomPackError => 'Odanın kelime paketi doğrulanamadı.';

  @override
  String kelimeIslemSubmittedCount(int submitted, int total) {
    return 'Gönderen: $submitted/$total';
  }

  @override
  String kelimeIslemYourScore(int points) {
    return 'Puanın: $points';
  }

  @override
  String get kelimeIslemWordGoal => 'En Uzun Kelimeyi Kur';

  @override
  String get kelimeIslemJoker => 'Joker';

  @override
  String get kelimeIslemClear => 'Temizle';

  @override
  String get kelimeIslemCheckingAnswer => 'Kontrol Ediliyor...';

  @override
  String kelimeIslemBoardResult(int result, int difference) {
    return 'Tahta: $result (Fark: $difference)';
  }

  @override
  String kelimeIslemSavedResult(int result, int difference) {
    return '📌 Kenarda: $result (Fark: $difference)';
  }

  @override
  String kelimeIslemConfirmBestResult(int result) {
    return 'En İyi Sonucu Onayla ($result)';
  }

  @override
  String get kelimeIslemSaveAndReset => 'Kenara Koy & Sıfırla';

  @override
  String kelimeIslemAnswerSaved(int points) {
    return 'Cevabın Kaydedildi! +$points Puan 🎉';
  }

  @override
  String kelimeIslemWaitingForPlayers(int submitted, int total) {
    return 'Diğer yarışmacılar bekleniyor ($submitted/$total)...';
  }

  @override
  String kelimeIslemExactWinner(String player) {
    return '🎯 $player Tam İsabet Yaptı!';
  }

  @override
  String kelimeIslemRoundResultsNumbered(int round) {
    return '⏱ $round. Tur Sonuçları';
  }

  @override
  String kelimeIslemExampleSolution(String solution) {
    return 'Örnek Çözüm: $solution';
  }

  @override
  String get kelimeIslemNoAnswer => 'Cevap gönderilmedi';

  @override
  String kelimeIslemTotalScore(int points) {
    return 'Toplam: $points';
  }

  @override
  String get kelimeIslemNextRound => 'Sonraki Tur';

  @override
  String get kelimeIslemWaitingForNextRound =>
      'Oda kurucusunun sonraki turu başlatması bekleniyor...';

  @override
  String get kelimeIslemTitle => 'Bir Kelime Bir İşlem';

  @override
  String get kelimeIslemInviteOnWhatsApp => 'WhatsApp ile Davet Gönder';

  @override
  String get kelimeIslemWaitingForHost =>
      'Kurucunun oyunu başlatması bekleniyor...';

  @override
  String get kelimeIslemLeaveRoom => 'Odadan Ayrıl';

  @override
  String get kelimeIslemArenaSubtitle => 'ZEKA & MATEMATİK ARENASI';

  @override
  String kelimeIslemWelcome(String player) {
    return 'Hoş geldin, $player!';
  }

  @override
  String get kelimeIslemInstructions =>
      'Sekiz harf ve bir jokerle en uzun kelimeyi kur. Ardından altı sayıyla hedef sayıya ulaş.';

  @override
  String get kelimeIslemMultiplayer => 'Çoklu';

  @override
  String get kelimeIslemDifficulty => 'Kelime zorluğu';

  @override
  String get kelimeIslemPlaySolo => 'Tek Başına Oyna';

  @override
  String get kelimeIslemPlayWithFriends => 'Arkadaşınla Oyna (2–10 Kişi)';

  @override
  String get kelimeIslemRoomPackChanged => 'Odanın kelime paketi değişti.';

  @override
  String get kelimeIslemInvalidIntegerOperation => 'Geçersiz tam sayı işlemi!';

  @override
  String kelimeIslemPvpInvalidWord(int points, String word) {
    return '$word (geçersiz, $points Puan)';
  }

  @override
  String kelimeIslemPvpNoWord(int points) {
    return 'Geçerli bir kelime kurulmadı ($points Puan)';
  }

  @override
  String kelimeIslemPvpWin(int points) {
    return 'Tebrikler, Kazandın! 🏆\n+$points Puan';
  }

  @override
  String kelimeIslemPvpLoss(int points) {
    return 'Rakibin Kazandı! 😢\nPuanın: $points';
  }

  @override
  String kelimeIslemPvpTie(int points) {
    return 'Berabere! 🤝\nPuan: $points';
  }

  @override
  String get kelimeIslemMatchOver => 'MAÇ BİTTİ!';

  @override
  String get kelimeIslemBackToLobby => 'Lobiye Dön';

  @override
  String kelimeIslemWaitingForPlayer(String player) {
    return '$player bekleniyor...';
  }

  @override
  String get kelimeIslemRoundResults => 'TUR SONUÇLARI';

  @override
  String get kelimeIslemFinishMatch => 'Maçı Bitir';

  @override
  String get kelimeIslemLeaderboardTitle => 'LİDERLİK TABLOSU';

  @override
  String get kelimeIslemOverall => 'Genel Toplam';

  @override
  String get kelimeIslemPvp => 'Rakipli (PvP)';

  @override
  String get kelimeIslemLeaderboardError => 'Skorlar yüklenirken hata oluştu.';

  @override
  String get kelimeIslemEmptyLeaderboard =>
      'Henüz kayıtlı skor yok.\nİlk oyunu oynayıp zirveye yerleş!';

  @override
  String get kelimeIslemSoloShort => 'Tek';

  @override
  String get appLanguageTooltip => 'Uygulama dili';

  @override
  String get guestPlayer => 'Misafir';

  @override
  String welcomeNamedPlayer(String player) {
    return 'Hoş geldin, $player!';
  }

  @override
  String readyNamedPlayer(String player) {
    return 'Hazır mısın, $player?';
  }

  @override
  String roomInviteSignIn(String code) {
    return 'Oda daveti alındı (kod: $code). Katılmak için giriş yap.';
  }

  @override
  String get roomInviteDetected =>
      'Davet algılandı! Odaya yönlendiriliyorsunuz...';

  @override
  String get roomInviteFailed => 'Davet açılamadı.';

  @override
  String get roomInviteShareFailed =>
      'Davet paylaşılamadı. Oda kodunu kopyalayabilirsin.';

  @override
  String namedGameInviteTitle(String game) {
    return '🎮 $game Daveti';
  }

  @override
  String namedGameInviteBody(String player, String game) {
    return '$player seni $game oyununa davet ediyor.';
  }

  @override
  String get profileNicknamePrompt => 'Başlamak için bir takma ad girin';

  @override
  String get nicknameLabel => 'Takma Adınız';

  @override
  String get continueButton => 'Devam Et';

  @override
  String get nicknameTaken =>
      'Bu takma ad zaten alınmış! Farklı bir isim deneyiniz.';

  @override
  String get nicknameDialogTitle => 'Yarışmacı Adın Ne Olsun?';

  @override
  String get nicknameExample => 'Örn: Oyuncu123';

  @override
  String get nicknameRequired => 'Lütfen bir isim girin';

  @override
  String nicknameMinLength(int count) {
    return 'Takma ad en az $count karakter olmalı.';
  }

  @override
  String get beginButton => 'BAŞLA';

  @override
  String get tournamentFinished => '🏆 TURNUVA BİTTİ 🏆';

  @override
  String get tournamentChampions => 'İşte Şampiyonlar!';

  @override
  String scoreWithPoints(int points) {
    return '$points Puan';
  }

  @override
  String get commonSelfInvite => 'Kendine arkadaşlık isteği gönderemezsin.';

  @override
  String get commonInviteFailed => 'İstek gönderilemedi. Tekrar dene.';

  @override
  String get commonActionFailed => 'İşlem başarısız. Tekrar dene.';

  @override
  String get commonPlayWithFriends => 'Arkadaşlarınla Yarış (2–10 Kişi)';

  @override
  String get commonCreateRoom => 'Oda Kur';

  @override
  String get commonJoinByCode => 'Kodla Katıl';

  @override
  String get commonFriendName => 'Arkadaşının kullanıcı adı…';

  @override
  String get commonSendRequest => 'İstek Gönder';

  @override
  String get commonSentFriendRequest => 'Arkadaşlık isteği gönderdi';

  @override
  String get commonInviteFriends => 'Arkadaşların (Oda Kur ve Davet Et)';

  @override
  String get commonCreateRoomFailed => 'Oda kurulamadı. Tekrar dene.';

  @override
  String get commonJoinRoom => 'Odaya Katıl';

  @override
  String get commonConnectionFailed => 'Bağlantı kurulamadı. Tekrar dene.';

  @override
  String get commonShareCodeInstructions =>
      'Arkadaşların aşağıdaki kodu kullanarak odaya katılabilir.';

  @override
  String get commonInviteWhatsApp => 'WhatsApp ile Davet Gönder';

  @override
  String get commonSendInviteCode => 'Kodu Davet Olarak Gönder';

  @override
  String get commonStartFailed => 'Oyun başlatılamadı. Tekrar dene.';

  @override
  String get commonWaitingForPlayers => 'En az 2 kişi bekleniyor…';

  @override
  String get commonWaitingForHost => 'Kurucunun oyunu başlatması bekleniyor…';

  @override
  String get commonLeaveFailed => 'Odadan ayrılamadın. Tekrar dene.';

  @override
  String get commonLeaveRoom => 'Odadan Ayrıl';

  @override
  String get commonClose => 'Kapat';

  @override
  String get commonLeaderboard => 'Liderlik Tablosu';

  @override
  String get commonLeaderboardFailed => 'Sıralama yüklenemedi.';

  @override
  String get commonNoScores => 'Henüz kayıtlı puan yok.';

  @override
  String get commonTotal => 'Toplam';

  @override
  String get commonSolo => 'Tek Kişilik';

  @override
  String get commonMultiplayer => 'Çoklu (Arena)';

  @override
  String get commonRetry => 'Tekrar Dene';

  @override
  String get commonSubmit => 'GÖNDER';

  @override
  String get commonDelete => 'Sil';

  @override
  String get commonRoundOver => 'Tur Bitti';

  @override
  String get commonFinalResults => 'Final Sonuçlarını Göster';

  @override
  String get commonNextRoundFailed => 'Sonraki tur başlatılamadı. Tekrar dene.';

  @override
  String get commonConnectionTimedOut =>
      'Bağlantı zaman aşımı nedeniyle odadan ayrıldın.';

  @override
  String get commonScoreSaveFailed => 'Liderlik puanı kaydedilemedi.';

  @override
  String get commonReadPackFailed => 'Kelime paketi okunamadı. Tekrar dene.';

  @override
  String commonAlreadyFriend(String name) {
    return '$name zaten arkadaş listende!';
  }

  @override
  String commonPendingRequest(String name) {
    return '$name için zaten bekleyen bir isteğin var.';
  }

  @override
  String commonRequestSent(String name) {
    return '$name kişisine arkadaşlık isteği gönderildi!';
  }

  @override
  String commonFriendAdded(String name) {
    return '$name artık arkadaş listende!';
  }

  @override
  String commonIncomingRequests(int count) {
    return 'Gelen Arkadaşlık İstekleri ($count)';
  }

  @override
  String commonStartGame(int count) {
    return 'Oyunu Başlat ($count Kişi)';
  }

  @override
  String commonRoomTitle(int count) {
    return 'Oyun Odası ($count/10)';
  }

  @override
  String commonInvitation(String game, String code) {
    return '$game oyunuma katıl! Oda kodu: $code';
  }

  @override
  String get gameSelectionTitle => 'Oyun Seçimi';

  @override
  String get gameSelectionPrompt => 'Hangi oyunu oynamak istersin?';

  @override
  String get categoriesCardDescription => 'Kelime ve kategori oyunu';

  @override
  String get playGameButton => 'OYNA';

  @override
  String get hangmanTitle => 'Adam Asmaca';

  @override
  String get hangmanCardDescription => 'Kelimeleri tahmin et';

  @override
  String get wordleTitle => 'Kelime Bul (Wordle)';

  @override
  String get wordleCardDescription => '5 harfli gizli kelimeyi 6 hakta bul';

  @override
  String get harfAlTitle => 'Harf Al';

  @override
  String get harfAlCardDescription => 'Harf alarak kelimeleri hızlıca bil';

  @override
  String get sonHarfTitle => 'Son Harf Zinciri';

  @override
  String get sonHarfCardDescription =>
      'Son harften kelime türet, bombayı pasla';

  @override
  String get tabooTitle => 'Tabu';

  @override
  String get tabooCardDescription => 'Yasaklı kelimeleri kullanmadan anlat';

  @override
  String get userAgreementText =>
      'Kullanıcı Sözleşmesini okudum. Uygulama içinde uygunsuz, küfürlü veya rahatsız edici içeriklere kesinlikle tolerans gösterilmeyeceğini kabul ediyorum.';

  @override
  String get userAgreementRequired =>
      'Oyuna girmek için Kullanıcı Sözleşmesini kabul etmelisiniz.';

  @override
  String get reportPlayerTitle => 'Şikayet Et / Engelle';

  @override
  String reportPlayerDescription(String player) {
    return '\'$player\' adlı kullanıcıyı uygunsuz içerik nedeniyle şikayet etmek ve engellemek istiyor musunuz?\n\nBu şikayet 24 saat içinde incelenecek ve kullanıcı ekranınızdan gizlenecektir.';
  }

  @override
  String get reportPlayerBlock => 'Engelle';

  @override
  String get reportPlayerSuccess => 'Kullanıcı engellendi. Artık görünmeyecek.';

  @override
  String get reportPlayerTooltip => 'Şikayet Et ve Engelle';

  @override
  String hangmanDefinitionHint(String clue) {
    return 'İpucu: $clue';
  }
}
