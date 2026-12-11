// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get gameTitle => 'Stadt Land Fluss';

  @override
  String get gameSubtitle => 'Teste dein Wissen, besiege deine Gegner!';

  @override
  String get readyButton => 'BEREIT 👍';

  @override
  String get finishTurnButton => 'STOP!';

  @override
  String get nameTooShortError =>
      'Dein Name muss aus mindestens 2 Buchstaben bestehen!';

  @override
  String get profanityNameError =>
      'Unangemessener Spitzname erkannt! Bitte wähle einen anderen Namen.';

  @override
  String get connectionTimeoutError =>
      'Zeitüberschreitung der Verbindung! Bitte überprüfe deine Internetverbindung.';

  @override
  String get serverConnectionError =>
      'Verbindung zum Server fehlgeschlagen. Bitte versuche es erneut.';

  @override
  String get defaultPlayerName => 'Spieler';

  @override
  String get menuTooltip => 'Menü';

  @override
  String get welcomeContestant => 'Willkommen Teilnehmer! 🎮';

  @override
  String get gameRules => 'Spielregeln';

  @override
  String get gameRulesSubtitle => 'Punkte- und Wettbewerbsleitfaden';

  @override
  String get privacyPolicy => 'Datenschutzerklärung';

  @override
  String get privacyPolicySubtitle => 'Datennutzung und deine Rechte';

  @override
  String get contactUs => 'Kontaktiere uns';

  @override
  String get contactUsSubtitle => 'Beschwerden, Vorschläge und Support';

  @override
  String get versionText => 'Version 1.0.0';

  @override
  String get lastLoggedInPlayer => 'Zuletzt angemeldeter Spieler';

  @override
  String get continueWithSamePlayer => 'Mit demselben Spieler fortfahren';

  @override
  String get loginWithDifferentName => 'Mit einem anderen Namen anmelden';

  @override
  String get returnToProfile => 'Profil zurückkehren';

  @override
  String get playerNameLabel => 'Dein Spielername';

  @override
  String get customizeAvatar => 'Passe deinen Avatar an';

  @override
  String get chooseExpression => 'Gesichtsausdruck wählen:';

  @override
  String get chooseAccessory => 'Accessoire wählen:';

  @override
  String get chooseThemeColor => 'Themenfarbe wählen:';

  @override
  String get aiProfanityError =>
      'Dieser Benutzername enthält unangemessene Ausdrücke! Bitte wähle einen anderen Namen.';

  @override
  String get loginAndStart => 'Anmelden und Starten';

  @override
  String get chooseGameMode => 'SPIELMODUS WÄHLEN';

  @override
  String get welcomePlayer => 'Willkommen';

  @override
  String get howToPlay => 'Wie möchtest du spielen?';

  @override
  String get playWithFriends => 'Mit Freunden spielen (2-10 Spieler)';

  @override
  String get findOpponent => 'Gegner finden (Schnelles Spiel)';

  @override
  String get returnToLogin => 'Zurück zur Startseite';

  @override
  String get scoreText => 'Punkte';

  @override
  String get rankText => 'Rang';

  @override
  String get friendRoomTitle => 'FREUNDESRAUM';

  @override
  String get tournamentRoundsTitle => 'TURNIERRUNDEN';

  @override
  String friendRoomSubtitle(String playerName) {
    return 'Willkommen $playerName! Erstelle einen Raum und lade Freunde ein.';
  }

  @override
  String tournamentRoundsSubtitle(String playerName) {
    return 'Willkommen $playerName, wie viele Runden möchtest du spielen?';
  }

  @override
  String get createRoomButton => 'Raum erstellen (2-10 Spieler)';

  @override
  String get joinWithCodeButton => 'Mit Code beitreten';

  @override
  String get quickMatch => 'Schnelles Spiel';

  @override
  String get standardLeague => 'Standardliga';

  @override
  String get marathonGiants => 'Marathon-Giganten';

  @override
  String get goBackButton => 'Zurück';

  @override
  String get roundText => 'RUNDE';

  @override
  String get searchingOpponent => 'Gegner wird gesucht';

  @override
  String get waitingForOpponent => 'Warte auf Gegner...';

  @override
  String get matchFound => 'Gegner gefunden!';

  @override
  String get timeText => 'Zeit';

  @override
  String get roomClosedOrNotFound => 'Raum geschlossen oder nicht gefunden.';

  @override
  String get gameRoom => 'Spielraum';

  @override
  String get roomCode => 'RAUMCODE';

  @override
  String get copyButton => 'Kopieren';

  @override
  String get roomCodeCopied => 'Raumcode in die Zwischenablage kopiert!';

  @override
  String get inviteFriend => 'Freund einladen';

  @override
  String get joinedPlayers => 'Beigetretene Spieler';

  @override
  String get youText => 'Du';

  @override
  String get leaveButton => 'Verlassen';

  @override
  String get startGameButton => 'Spiel starten';

  @override
  String get enterRoomCode => 'Raumcode eingeben';

  @override
  String get cancelButton => 'Abbrechen';

  @override
  String get joinButton => 'Beitreten';

  @override
  String get roomFullError => 'Raum ist voll (Maximal 10 Spieler)!';

  @override
  String get roomNotFoundError => 'Raum nicht gefunden!';

  @override
  String get rulesPageTitle => '📜 Spielregeln';

  @override
  String get rule1Title => '1. Die Buchstabenregel';

  @override
  String get rule1Desc =>
      'Zu Beginn jeder Runde wird ein zufälliger Buchstabe gewählt. Alle deine Wörter müssen mit diesem Buchstaben beginnen.';

  @override
  String get rule2Title => '2. Kategorie-Bewertung';

  @override
  String get rule2Desc =>
      '• Wenn beide Spieler dasselbe richtige Wort schreiben: 5 Punkte\n• Wenn Spieler unterschiedliche richtige Wörter schreiben: 10 Punkte\n• Wenn nur ein Spieler ein richtiges Wort schreibt: 20 Punkte\n• Längstes richtiges Wort: +2 Bonuspunkte\n• Der Gewinner des Spiels erhält +100 Punkte.';

  @override
  String get rule3Title => '3. Frühes Beenden & 20-Sekunden-Regel';

  @override
  String get rule3Desc =>
      'Du kannst auf \'RUNDE BEENDEN\' drücken, wenn du mindestens 5 Kategorien ausgefüllt hast. Der Timer fällt sofort auf 20 Sekunden und du erhältst am Ende der Runde einen +10 Zeitbonus.';

  @override
  String get rule4Title => '4. 🏆 Siegbonus am Spielende';

  @override
  String get rule4Desc =>
      '• Wenn das Spiel endet, werden dem Gesamtergebnis und der Rangliste des Gewinners +100 Siegbonus hinzugefügt.\n• Bei einem Unentschieden werden keine extra +100 hinzugefügt; nur die im Spiel gesammelten Rohpunkte fließen in die Gesamtwertung ein.';

  @override
  String get rule5Title => '5. Gültige Wörter';

  @override
  String get rule5Desc =>
      'In den Kategorien Gegenstand, Tier, Pflanze und Land werden nur reale und konkrete Wörter akzeptiert. Abstrakte oder ungültige Wörter laut offiziellem Wörterbuch bringen keine Punkte.';

  @override
  String get understoodButton => 'VERSTANDEN, ZURÜCK ZUM SPIEL 👍';

  @override
  String get contactUsTitle => 'Kontaktiere uns';

  @override
  String get feedbackSuccess =>
      'Dein Feedback wurde erfolgreich gesendet. Vielen Dank! 🎉';

  @override
  String get feedbackError => 'Fehler beim Senden der Nachricht:';

  @override
  String get anonymousPlayer => 'Anonymer Spieler';

  @override
  String get feedbackHeader => 'Dein Feedback ist uns wichtig!';

  @override
  String feedbackSubtitle(String playerName) {
    return 'Willkommen $playerName! Du kannst uns Beschwerden, Vorschläge oder Fehlerberichte zum Spiel senden.';
  }

  @override
  String get feedbackSubjectLabel => 'Betreff / Art des Feedbacks';

  @override
  String get emailLabel => 'Deine E-Mail (Für Antwort)';

  @override
  String get invalidEmailError => 'Bitte gib eine gültige E-Mail-Adresse ein.';

  @override
  String get messageLabel => 'Deine Nachricht';

  @override
  String get messageHint =>
      'Du kannst deine Gedanken oder das Problem im Detail beschreiben...';

  @override
  String get emptyMessageError => 'Bitte schreibe deine Nachricht.';

  @override
  String get shortMessageError =>
      'Bitte schreibe eine Beschreibung von mindestens 10 Zeichen.';

  @override
  String get sendingButton => 'Wird gesendet...';

  @override
  String get sendMessageButton => 'Nachricht senden';

  @override
  String get feedbackTypeSuggestion => 'Vorschlag';

  @override
  String get feedbackTypeComplaint => 'Beschwerde';

  @override
  String get feedbackTypeBug => 'Fehlerbericht';

  @override
  String get feedbackTypeOther => 'Sonstiges';

  @override
  String get cheatingWarning =>
      'Dein Blatt wurde eingezogen, da du den Spielbildschirm länger als 5 Sekunden verlassen hast!';

  @override
  String playerEliminatedWarning(String playerName) {
    return '⚠️ $playerName wurde eliminiert (leeres Blatt oder Verbindungsabbruch)!';
  }

  @override
  String get newHostWarning =>
      '👑 Der Host hat das Spiel verlassen. Du bist der neue Host!';

  @override
  String get winByForfeitTitle => 'Sieg durch Aufgabe! 🏆';

  @override
  String get winByForfeitDesc =>
      'Du hast gewonnen, da alle anderen Spieler die Verbindung verloren haben!';

  @override
  String get goToResultsButton => 'Zur Ergebnisseite';

  @override
  String get eliminatedTitle => 'Eliminiert! ❌';

  @override
  String get eliminatedDesc =>
      'Du wurdest eliminiert, weil du keine Wörter eingetragen hast (oder die Verbindung abbrach).';

  @override
  String get returnToMainMenuButton => 'Zurück zum Hauptmenü';

  @override
  String wrongLetterWarning(String letter) {
    return 'Das Wort muss mit dem Buchstaben \'$letter\' beginnen!';
  }

  @override
  String get inappropriateWordWarning => 'Unangemessenes Wort erkannt!';

  @override
  String get singleNameWarning =>
      'Du darfst hier nur einen einzigen Namen eingeben!';

  @override
  String get connectionError => 'Verbindungsfehler!';

  @override
  String get checkingWords => 'Wörter werden geprüft... 🚀';

  @override
  String get answersSavedWaiting =>
      'Antworten gespeichert! 🚀\nWarte auf andere Spieler...';

  @override
  String get noOpponent => 'Kein Gegner';

  @override
  String roundNumberLabel(int roundNo) {
    return 'RUNDE $roundNo';
  }

  @override
  String get timeBonus => 'ZEITBONUS';

  @override
  String get everyoneReady => ' Alle sind bereit! Weiter geht\'s...';

  @override
  String playersReady(int ready, int total) {
    return '⏳ $ready / $total Spieler bereit';
  }

  @override
  String get waitingReady => 'WARTEN...';

  @override
  String seeResultsWithTimer(int time) {
    return 'ERGEBNISSE 🏆 ($time sek)';
  }

  @override
  String readyWithTimer(int time) {
    return 'BEREIT 👍 ($time sek)';
  }

  @override
  String get appTitle => 'Stadt Land Fluss';

  @override
  String tourProgress(int current, int total) {
    return 'Runde: $current / $total';
  }

  @override
  String secondsLeft(int sec) {
    return '$sec sek';
  }

  @override
  String currentLetterLabel(String letter) {
    return 'Buchstabe: $letter';
  }

  @override
  String categoryLabel(String category) {
    return '$category Kategorie';
  }

  @override
  String get typeYourWordHint => 'Tippe dein Wort hier...';

  @override
  String get twentySecondsRule => '⚡ 20-SEKUNDEN-REGEL GESTARTET!';

  @override
  String get waitingForTimeEnd => 'Warten auf das Ende der Zeit...';

  @override
  String get last20SecondsNoBonus => 'LETZTE 20 SEKUNDEN (KEIN BONUS)';

  @override
  String get finishTurnWithBonus => 'RUNDE BEENDEN (+10 ZEITBONUS)';

  @override
  String get finishTurnMinWords => 'RUNDE BEENDEN (MIN. 5 WÖRTER)';

  @override
  String get previousButton => '◄ Zurück';

  @override
  String get nextButton => 'Weiter ►';

  @override
  String get catName => 'Name';

  @override
  String get catCity => 'Stadt';

  @override
  String get catAnimal => 'Tier';

  @override
  String get catPlant => 'Pflanze';

  @override
  String get catObject => 'Gegenstand';

  @override
  String get catCountry => 'Land';

  @override
  String get matchWinnerTitle => 'DU BIST DER GEWINNER! 🎉';

  @override
  String get matchTieTitle => 'DU HAST DIR DIE FÜHRUNG GETEILT!';

  @override
  String get matchLoserTitle => 'DU HAST VERLOREN!';

  @override
  String get matchRankingTitle => 'SPIELRANGLISTE';

  @override
  String get youLabel => '(Du)';

  @override
  String get overallStatsTitle => 'DEINE GESAMTSTATISTIK';

  @override
  String get overallScoreLabel => 'Gesamtpunktzahl:';

  @override
  String get rankingLabel => 'Dein Rang:';

  @override
  String wentUpLabel(int diff) {
    return '(▲ $diff aufgestiegen)';
  }

  @override
  String wentDownLabel(int diff) {
    return '(▼ $diff abgestiegen)';
  }

  @override
  String get noChangeLabel => '(- Keine Änderung)';

  @override
  String get returnToHomeButton => 'Zur Startseite';

  @override
  String get pointsSuffix => 'Pkt';

  @override
  String get privacyPolicyTitle => 'Datenschutzrichtlinie';

  @override
  String get privacyLastUpdate => 'Zuletzt aktualisiert: 9. August 2026';

  @override
  String get privacyIntro =>
      'Diese Datenschutzrichtlinie erläutert unser Engagement zum Schutz der Privatsphäre unserer Spieler. Durch die Nutzung unserer App stimmen Sie den hier beschriebenen Datenverarbeitungspraktiken zu.';

  @override
  String get privacySection1Title => '1. Erhobene Daten und Zweck';

  @override
  String get privacySection1Text =>
      '• Personenbezogene Daten: Unsere App sammelt, speichert und fragt keine persönlichen Daten wie E-Mail, echten Namen, ID-Nummer oder genauen Standort ab.\n\n• Spitznamen und Punkte: Zufällige Spitznamen und Spielstände werden sicher auf Firebase gespeichert, nur um Matchmaking zu ermöglichen und Rankings anzuzeigen.';

  @override
  String get privacySection2Title => '2. Werbung und Dritte';

  @override
  String get privacySection2Text =>
      'Google AdMob wird verwendet, um unsere App kostenlos anzubieten. AdMob kann Werbe-IDs verwenden, um relevante Anzeigen zu schalten. Zudem wird Firebase Crashlytics genutzt, um Fehler durch anonyme Daten zu beheben.';

  @override
  String get privacySection3Title => '3. Privatsphäre von Kindern';

  @override
  String get privacySection3Text =>
      'Unser Spiel ist für alle Altersgruppen geeignet. Wir sammeln wissentlich keine personenbezogenen Daten von Kindern unter 13 Jahren.';

  @override
  String get privacySection4Title => '4. Datensicherheit & Kontakt';

  @override
  String get privacySection4Text =>
      'Keine gesammelten Daten werden für Marketingzwecke verkauft oder geteilt. Wenn Sie Ihre Daten löschen lassen möchten, kontaktieren Sie uns unter bulentolgun75@gmail.com.';

  @override
  String get closeButton => 'Schließen und Zurück';

  @override
  String get inviteTitle =>
      'Du bist eingeladen, Stadt Land Fluss zu spielen! 🎮';

  @override
  String get inviteBody => 'Komm und mach mit!';

  @override
  String get inviteRoomCode => '📌 Raumcode:';

  @override
  String get inviteLink => '🔗 Jetzt beitreten:';

  @override
  String get friendsButton => 'Freunde';

  @override
  String get tabMyList => 'Meine Liste';

  @override
  String get tabRequests => 'Anfragen';

  @override
  String get tabSearch => 'Suchen';

  @override
  String get emptyFriendList =>
      'Du hast noch keine Freunde.\nFüge sie über \'Suchen\' hinzu!';

  @override
  String get emptyRequests => 'Keine ausstehenden Anfragen.';

  @override
  String get searchFriendHint => 'Gib den genauen Namen ein...';

  @override
  String get searchUserButton => 'BENUTZER SUCHEN';

  @override
  String get cannotAddSelf => 'Du kannst dir selbst keine Anfrage senden!';

  @override
  String get newOpponent => 'Neuer Gegner';

  @override
  String get addButton => 'Hinzufügen';

  @override
  String get wantsToBeFriend => 'Möchte dein Freund sein';

  @override
  String get onlineStatus => 'Online';

  @override
  String get offlineStatus => 'Offline';

  @override
  String get inviteButton => 'Einladen';

  @override
  String get inviteSentText => 'wurde eingeladen!';

  @override
  String get gameInviteTitle => 'SPIELEINLADUNG!';

  @override
  String get gameInviteBody =>
      'lädt dich zu einem Spiel ein!\nMöchtest du beitreten?';

  @override
  String get rejectButton => 'Ablehnen';

  @override
  String get acceptButton => 'Annehmen';

  @override
  String get roomExpired => 'Raum ist nicht mehr verfügbar!';

  @override
  String get inviteDownloadAppStore => 'Im App Store laden';

  @override
  String get inviteDownloadGooglePlay => 'Bei Google Play herunterladen';

  @override
  String get inviteContinueOnWeb => 'Im Browser fortfahren';

  @override
  String kelimeIslemPoints(int points) {
    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: '$points Punkte',
      one: '1 Punkt',
    );
    return '$_temp0';
  }

  @override
  String kelimeIslemGainedPoints(int points) {
    return '+$points Punkte';
  }

  @override
  String get kelimeIslemNumberGoal => 'Erreiche die Zielzahl';

  @override
  String kelimeIslemExampleWord(String word) {
    return 'Beispielwort: $word';
  }

  @override
  String get kelimeIslemGuest => 'Gast';

  @override
  String kelimeIslemInviteTitle(String game) {
    return '🎮 Einladung zu $game';
  }

  @override
  String kelimeIslemInviteBody(String player, String game) {
    return '$player lädt dich zu $game ein.';
  }

  @override
  String get kelimeIslemInviteFailed =>
      'Die Einladung konnte nicht geöffnet werden.';

  @override
  String get kelimeIslemShareFailed =>
      'Die Einladung konnte nicht geteilt werden. Du kannst den Raumcode kopieren.';

  @override
  String get kelimeIslemCardSubtitle => 'Wort- und Mathewettbewerb';

  @override
  String get kelimeIslemOpenPackError =>
      'Das Wortpaket konnte nicht geöffnet werden.';

  @override
  String get kelimeIslemChooseJokerLetter => '★ Jokerbuchstaben wählen';

  @override
  String kelimeIslemNoValidWord(int points, String sampleWord) {
    return 'Es wurde kein gültiges Wort gebildet ($points Punkte). Beispielwort: $sampleWord';
  }

  @override
  String kelimeIslemValidWord(String word, int points) {
    return 'Richtig! „$word“ ist gültig (+$points Punkte) 🎉';
  }

  @override
  String kelimeIslemInvalidWord(int points, String word, String sampleWord) {
    return '„$word“ steht nicht im Wörterbuch ($points Punkte). Beispielwort: $sampleWord';
  }

  @override
  String get kelimeIslemInvalidOperation =>
      'Ungültige Rechenoperation für diese Zahlen!';

  @override
  String kelimeIslemExactResult(int target, int points) {
    return 'Volltreffer! Du hast $target erreicht (+$points Punkte) 🎯';
  }

  @override
  String kelimeIslemClosestResult(int result, int difference, int points) {
    return 'Nächstes Ergebnis: $result (Differenz: $difference → +$points Punkte)';
  }

  @override
  String get kelimeIslemHeader => 'WORT UND ZAHL';

  @override
  String get kelimeIslemLongestWords => 'Längste mögliche Wörter';

  @override
  String get kelimeIslemShowResults => 'ERGEBNISSE ANSEHEN';

  @override
  String get kelimeIslemNextRoundHeader => 'NÄCHSTE RUNDE';

  @override
  String get kelimeIslemWordRound => 'WORTRUNDE';

  @override
  String get kelimeIslemWordHint =>
      'Tippe auf die Buchstaben, um ein Wort zu bilden ...';

  @override
  String get kelimeIslemUndo => 'Rückgängig';

  @override
  String get kelimeIslemConfirmWord => 'Wort bestätigen';

  @override
  String get kelimeIslemNumberRound => 'ZAHLENRUNDE';

  @override
  String get kelimeIslemTarget => 'ZIELZAHL';

  @override
  String get kelimeIslemConfirmResult => 'Ergebnis bestätigen';

  @override
  String kelimeIslemRoundsComplete(int rounds) {
    return '$rounds RUNDEN ABGESCHLOSSEN!';
  }

  @override
  String get kelimeIslemGuestScoreNote =>
      'Gastpunkte werden nicht online gespeichert.';

  @override
  String get kelimeIslemScoreSaveFailed =>
      'Punkte konnten nicht gespeichert werden. Versuche es erneut.';

  @override
  String get kelimeIslemRetrySave => 'ERNEUT SPEICHERN';

  @override
  String get kelimeIslemSoloScoreSaved =>
      'Unter Einzelspiel und Gesamt gespeichert ✓';

  @override
  String get kelimeIslemPlayAgain => 'ERNEUT SPIELEN';

  @override
  String get kelimeIslemBackToMenu => 'Zum Menü';

  @override
  String get kelimeIslemWordTooShort =>
      'Bilde ein Wort mit mindestens 3 Buchstaben. Wähle einen Buchstaben für den Joker, falls du ihn benutzt hast.';

  @override
  String get kelimeIslemCheckingPack => 'Wortpaket wird geprüft …';

  @override
  String kelimeIslemUnknownWord(String word) {
    return '❌ „$word“ steht nicht im Wörterbuch. Versuche es erneut!';
  }

  @override
  String get kelimeIslemSubmissionFailed =>
      'Die Antwort konnte nicht gesendet werden. Versuche es erneut.';

  @override
  String get kelimeIslemInvalidSubtraction =>
      'Das Ergebnis der Subtraktion muss eine positive ganze Zahl sein.';

  @override
  String kelimeIslemInvalidDivision(int dividend, int divisor) {
    return '$dividend ist nicht ohne Rest durch $divisor teilbar.';
  }

  @override
  String kelimeIslemBoardReset(int result) {
    return 'Das Spielfeld wurde geleert. Dein Ergebnis $result ist gespeichert. 📌';
  }

  @override
  String get kelimeIslemMatchResults => '🏆 SPIELERGEBNIS';

  @override
  String get kelimeIslemRoomPackError =>
      'Das Wortpaket des Raums konnte nicht geprüft werden.';

  @override
  String kelimeIslemSubmittedCount(int submitted, int total) {
    return 'Abgegeben: $submitted/$total';
  }

  @override
  String kelimeIslemYourScore(int points) {
    return 'Deine Punkte: $points';
  }

  @override
  String get kelimeIslemWordGoal => 'Bilde das längste Wort';

  @override
  String get kelimeIslemJoker => 'Joker';

  @override
  String get kelimeIslemClear => 'Leeren';

  @override
  String get kelimeIslemCheckingAnswer => 'Wird geprüft …';

  @override
  String kelimeIslemBoardResult(int result, int difference) {
    return 'Spielfeld: $result (Differenz: $difference)';
  }

  @override
  String kelimeIslemSavedResult(int result, int difference) {
    return '📌 Gespeichert: $result (Differenz: $difference)';
  }

  @override
  String kelimeIslemConfirmBestResult(int result) {
    return 'Bestes Ergebnis bestätigen ($result)';
  }

  @override
  String get kelimeIslemSaveAndReset => 'Speichern und zurücksetzen';

  @override
  String kelimeIslemAnswerSaved(int points) {
    return 'Antwort gespeichert! +$points Pkt. 🎉';
  }

  @override
  String kelimeIslemWaitingForPlayers(int submitted, int total) {
    return 'Warte auf die anderen Spieler ($submitted/$total) …';
  }

  @override
  String kelimeIslemExactWinner(String player) {
    return '🎯 $player hat die Zielzahl genau erreicht!';
  }

  @override
  String kelimeIslemRoundResultsNumbered(int round) {
    return '⏱ Ergebnisse für Runde $round';
  }

  @override
  String kelimeIslemExampleSolution(String solution) {
    return 'Beispiellösung: $solution';
  }

  @override
  String get kelimeIslemNoAnswer => 'Keine Antwort abgegeben';

  @override
  String kelimeIslemTotalScore(int points) {
    return 'Gesamt: $points';
  }

  @override
  String get kelimeIslemNextRound => 'Nächste Runde';

  @override
  String get kelimeIslemWaitingForNextRound =>
      'Warte darauf, dass der Gastgeber die nächste Runde startet …';

  @override
  String get kelimeIslemTitle => 'Wort und Zahl';

  @override
  String get kelimeIslemInviteOnWhatsApp => 'Über WhatsApp einladen';

  @override
  String get kelimeIslemWaitingForHost =>
      'Warte auf den Spielstart durch den Gastgeber …';

  @override
  String get kelimeIslemLeaveRoom => 'Raum verlassen';

  @override
  String get kelimeIslemArenaSubtitle => 'BUCHSTABEN UND ZAHLEN: ARENA';

  @override
  String kelimeIslemWelcome(String player) {
    return 'Willkommen, $player!';
  }

  @override
  String get kelimeIslemInstructions =>
      'Bilde aus acht Buchstaben und einem Joker das längste Wort. Erreiche dann mit sechs Zahlen die Zielzahl.';

  @override
  String get kelimeIslemMultiplayer => 'Mehrspieler';

  @override
  String get kelimeIslemDifficulty => 'Wortschwierigkeit';

  @override
  String get kelimeIslemPlaySolo => 'Allein spielen';

  @override
  String get kelimeIslemPlayWithFriends =>
      'Mit Freunden spielen (2–10 Personen)';

  @override
  String get kelimeIslemRoomPackChanged =>
      'Das Wortpaket des Raums hat sich geändert.';

  @override
  String get kelimeIslemInvalidIntegerOperation =>
      'Ungültige Ganzzahloperation!';

  @override
  String kelimeIslemPvpInvalidWord(int points, String word) {
    return '$word (ungültig, $points Punkte)';
  }

  @override
  String kelimeIslemPvpNoWord(int points) {
    return 'Es wurde kein gültiges Wort gebildet ($points Punkte)';
  }

  @override
  String kelimeIslemPvpWin(int points) {
    return 'Du hast gewonnen! 🏆\n+$points Punkte';
  }

  @override
  String kelimeIslemPvpLoss(int points) {
    return 'Dein Gegner hat gewonnen! 😢\nDeine Punkte: $points';
  }

  @override
  String kelimeIslemPvpTie(int points) {
    return 'Unentschieden! 🤝\nPunkte: $points';
  }

  @override
  String get kelimeIslemMatchOver => 'PARTIE BEENDET!';

  @override
  String get kelimeIslemBackToLobby => 'Zur Lobby';

  @override
  String kelimeIslemWaitingForPlayer(String player) {
    return 'Warte auf $player …';
  }

  @override
  String get kelimeIslemRoundResults => 'RUNDENERGEBNISSE';

  @override
  String get kelimeIslemFinishMatch => 'Partie beenden';

  @override
  String get kelimeIslemLeaderboardTitle => 'BESTENLISTE';

  @override
  String get kelimeIslemOverall => 'Gesamt';

  @override
  String get kelimeIslemPvp => 'PvP';

  @override
  String get kelimeIslemLeaderboardError =>
      'Bestenliste konnte nicht geladen werden.';

  @override
  String get kelimeIslemEmptyLeaderboard =>
      'Noch keine Punkte.\nSpiele die erste Partie!';

  @override
  String get kelimeIslemSoloShort => 'Einzelspiel';

  @override
  String get appLanguageTooltip => 'App-Sprache';

  @override
  String get guestPlayer => 'Gast';

  @override
  String welcomeNamedPlayer(String player) {
    return 'Willkommen, $player!';
  }

  @override
  String readyNamedPlayer(String player) {
    return 'Bereit, $player?';
  }

  @override
  String roomInviteSignIn(String code) {
    return 'Raumeinladung erhalten (Code: $code). Melde dich an, um beizutreten.';
  }

  @override
  String get roomInviteDetected =>
      'Einladung erkannt! Du wirst zum Raum weitergeleitet …';

  @override
  String get roomInviteFailed => 'Die Einladung konnte nicht geöffnet werden.';

  @override
  String get roomInviteShareFailed =>
      'Die Einladung konnte nicht geteilt werden. Du kannst den Raumcode kopieren.';

  @override
  String namedGameInviteTitle(String game) {
    return '🎮 Einladung zu $game';
  }

  @override
  String namedGameInviteBody(String player, String game) {
    return '$player lädt dich zu $game ein.';
  }

  @override
  String get profileNicknamePrompt =>
      'Gib einen Spitznamen ein, um zu beginnen';

  @override
  String get nicknameLabel => 'Dein Spitzname';

  @override
  String get continueButton => 'Weiter';

  @override
  String get nicknameTaken =>
      'Dieser Spitzname ist bereits vergeben. Versuche es mit einem anderen Namen.';

  @override
  String get nicknameDialogTitle => 'Wie möchtest du heißen?';

  @override
  String get nicknameExample => 'Z. B. Spieler123';

  @override
  String get nicknameRequired => 'Gib einen Spitznamen ein';

  @override
  String nicknameMinLength(int count) {
    return 'Dein Spitzname muss mindestens $count Zeichen lang sein.';
  }

  @override
  String get beginButton => 'STARTEN';

  @override
  String get tournamentFinished => '🏆 TURNIER BEENDET 🏆';

  @override
  String get tournamentChampions => 'Das sind die Sieger!';

  @override
  String scoreWithPoints(int points) {
    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: '$points Punkte',
      one: '1 Punkt',
    );
    return '$_temp0';
  }

  @override
  String get commonSelfInvite =>
      'Du kannst dir selbst keine Freundschaftsanfrage senden.';

  @override
  String get commonInviteFailed =>
      'Die Anfrage konnte nicht gesendet werden. Versuche es erneut.';

  @override
  String get commonActionFailed =>
      'Die Aktion konnte nicht abgeschlossen werden. Versuche es erneut.';

  @override
  String get commonPlayWithFriends => 'Mit Freunden spielen (2–10 Personen)';

  @override
  String get commonCreateRoom => 'Raum erstellen';

  @override
  String get commonJoinByCode => 'Mit Code beitreten';

  @override
  String get commonFriendName => 'Benutzername deines Freundes …';

  @override
  String get commonSendRequest => 'Anfrage senden';

  @override
  String get commonSentFriendRequest =>
      'Hat eine Freundschaftsanfrage gesendet';

  @override
  String get commonInviteFriends =>
      'Deine Freunde (Raum erstellen und einladen)';

  @override
  String get commonCreateRoomFailed =>
      'Der Raum konnte nicht erstellt werden. Versuche es erneut.';

  @override
  String get commonJoinRoom => 'Raum beitreten';

  @override
  String get commonConnectionFailed =>
      'Die Verbindung ist fehlgeschlagen. Versuche es erneut.';

  @override
  String get commonShareCodeInstructions =>
      'Deine Freunde können dem Raum mit dem folgenden Code beitreten.';

  @override
  String get commonInviteWhatsApp => 'Über WhatsApp einladen';

  @override
  String get commonSendInviteCode => 'Code als Einladung senden';

  @override
  String get commonStartFailed =>
      'Das Spiel konnte nicht gestartet werden. Versuche es erneut.';

  @override
  String get commonWaitingForPlayers => 'Warte auf mindestens 2 Personen …';

  @override
  String get commonWaitingForHost =>
      'Warte darauf, dass der Gastgeber startet …';

  @override
  String get commonLeaveFailed =>
      'Der Raum konnte nicht verlassen werden. Versuche es erneut.';

  @override
  String get commonLeaveRoom => 'Raum verlassen';

  @override
  String get commonClose => 'Schließen';

  @override
  String get commonLeaderboard => 'Bestenliste';

  @override
  String get commonLeaderboardFailed =>
      'Die Bestenliste konnte nicht geladen werden.';

  @override
  String get commonNoScores => 'Noch keine Punkte gespeichert.';

  @override
  String get commonTotal => 'Gesamt';

  @override
  String get commonSolo => 'Einzelspiel';

  @override
  String get commonMultiplayer => 'Mehrspieler (Arena)';

  @override
  String get commonRetry => 'Erneut versuchen';

  @override
  String get commonSubmit => 'SENDEN';

  @override
  String get commonDelete => 'Löschen';

  @override
  String get commonRoundOver => 'Runde beendet';

  @override
  String get commonFinalResults => 'Endergebnis anzeigen';

  @override
  String get commonNextRoundFailed =>
      'Die nächste Runde konnte nicht gestartet werden. Versuche es erneut.';

  @override
  String get commonConnectionTimedOut =>
      'Du hast den Raum wegen einer Zeitüberschreitung verlassen.';

  @override
  String get commonScoreSaveFailed =>
      'Deine Punktzahl konnte nicht gespeichert werden.';

  @override
  String get commonReadPackFailed =>
      'Das Wortpaket konnte nicht gelesen werden. Versuche es erneut.';

  @override
  String commonAlreadyFriend(String name) {
    return '$name steht bereits in deiner Freundesliste!';
  }

  @override
  String commonPendingRequest(String name) {
    return 'Du hast bereits eine offene Anfrage an $name.';
  }

  @override
  String commonRequestSent(String name) {
    return 'Freundschaftsanfrage an $name gesendet!';
  }

  @override
  String commonFriendAdded(String name) {
    return '$name steht jetzt in deiner Freundesliste!';
  }

  @override
  String commonIncomingRequests(int count) {
    return 'Eingehende Freundschaftsanfragen ($count)';
  }

  @override
  String commonStartGame(int count) {
    return 'Spiel starten ($count Personen)';
  }

  @override
  String commonRoomTitle(int count) {
    return 'Spielraum ($count/10)';
  }

  @override
  String commonInvitation(String game, String code) {
    return 'Spiel mit mir $game! Raumcode: $code';
  }

  @override
  String get gameSelectionTitle => 'Spiel auswählen';

  @override
  String get gameSelectionPrompt => 'Welches Spiel möchtest du spielen?';

  @override
  String get categoriesCardDescription => 'Kategorien- und Wortspiel';

  @override
  String get playGameButton => 'SPIELEN';

  @override
  String get hangmanTitle => 'Galgenmännchen';

  @override
  String get hangmanCardDescription => 'Errate das Wort';

  @override
  String get wordleTitle => 'Wort Finden (Wordle)';

  @override
  String get wordleCardDescription =>
      'Errate das Wort mit 5 Buchstaben in 6 Versuchen';

  @override
  String get harfAlTitle => 'Buchstaben-Quiz';

  @override
  String get harfAlCardDescription => 'Buchstaben aufdecken und lösen';

  @override
  String get sonHarfTitle => 'Wortkette';

  @override
  String get sonHarfCardDescription => 'Bilde Wortketten vor Ablauf der Zeit';

  @override
  String get tabooTitle => 'Tabu';

  @override
  String get tabooCardDescription => 'Erkläre Wörter ohne Tabu-Begriffe';

  @override
  String get userAgreementText =>
      'Ich habe die Nutzungsbedingungen gelesen. Ich akzeptiere, dass es null Toleranz für anstößige oder beleidigende Inhalte gibt.';

  @override
  String get userAgreementRequired =>
      'Sie müssen die Nutzungsbedingungen akzeptieren, um zu spielen.';

  @override
  String get reportPlayerTitle => 'Melden / Blockieren';

  @override
  String reportPlayerDescription(String player) {
    return 'Möchten Sie den Benutzer \'$player\' wegen unangemessener Inhalte melden und blockieren?\n\nDies wird innerhalb von 24 Stunden überprüft und der Benutzer wird ausgeblendet.';
  }

  @override
  String get reportPlayerBlock => 'Blockieren';

  @override
  String get reportPlayerSuccess =>
      'Benutzer blockiert. Er wird nicht mehr angezeigt.';

  @override
  String get reportPlayerTooltip => 'Melden und Blockieren';

  @override
  String hangmanDefinitionHint(String clue) {
    return 'Hinweis: $clue';
  }
}
