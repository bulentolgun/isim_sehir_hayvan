// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get gameTitle => 'Word Categories';

  @override
  String get gameSubtitle => 'Test your knowledge, beat your opponent!';

  @override
  String get readyButton => 'READY 👍';

  @override
  String get finishTurnButton => 'STOP!';

  @override
  String get nameTooShortError => 'Your name must be at least 2 characters!';

  @override
  String get profanityNameError =>
      'Inappropriate nickname detected! Please choose another name.';

  @override
  String get connectionTimeoutError =>
      'Connection timed out! Please check your internet.';

  @override
  String get serverConnectionError =>
      'Could not connect to the server. Please try again.';

  @override
  String get defaultPlayerName => 'Player';

  @override
  String get menuTooltip => 'Menu';

  @override
  String get welcomeContestant => 'Welcome Contestant! 🎮';

  @override
  String get gameRules => 'Game Rules';

  @override
  String get gameRulesSubtitle => 'Scoring and competition guide';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get privacyPolicySubtitle => 'Data usage and your privacy rights';

  @override
  String get contactUs => 'Contact Us';

  @override
  String get contactUsSubtitle => 'Complaints, suggestions, and support';

  @override
  String get versionText => 'Version 1.0.0';

  @override
  String get lastLoggedInPlayer => 'Last Logged In Player';

  @override
  String get continueWithSamePlayer => 'Continue with the Same Player';

  @override
  String get loginWithDifferentName => 'Login with a different name';

  @override
  String get returnToProfile => 'Return to profile';

  @override
  String get playerNameLabel => 'Your Player Name';

  @override
  String get customizeAvatar => 'Customize Your Avatar';

  @override
  String get chooseExpression => 'Choose Expression:';

  @override
  String get chooseAccessory => 'Choose Accessory:';

  @override
  String get chooseThemeColor => 'Choose Theme Color:';

  @override
  String get aiProfanityError =>
      'This username contains inappropriate expressions! Please choose another.';

  @override
  String get loginAndStart => 'Login and Start';

  @override
  String get chooseGameMode => 'CHOOSE GAME MODE';

  @override
  String get welcomePlayer => 'Welcome';

  @override
  String get howToPlay => 'How would you like to play?';

  @override
  String get playWithFriends => 'Play with Friends (2-10 Players)';

  @override
  String get findOpponent => 'Find Opponent (Quick Match)';

  @override
  String get returnToLogin => 'Return to Login Page';

  @override
  String get scoreText => 'Score';

  @override
  String get rankText => 'Rank';

  @override
  String get friendRoomTitle => 'FRIEND ROOM';

  @override
  String get tournamentRoundsTitle => 'TOURNAMENT ROUNDS';

  @override
  String friendRoomSubtitle(String playerName) {
    return 'Welcome $playerName! You can create a room and invite friends.';
  }

  @override
  String tournamentRoundsSubtitle(String playerName) {
    return 'Welcome $playerName, how many rounds do you want to play?';
  }

  @override
  String get createRoomButton => 'Create Room (2-10 Players)';

  @override
  String get joinWithCodeButton => 'Join with Code';

  @override
  String get quickMatch => 'Quick Match';

  @override
  String get standardLeague => 'Standard League';

  @override
  String get marathonGiants => 'Marathon Giants';

  @override
  String get goBackButton => 'Go Back';

  @override
  String get roundText => 'ROUND';

  @override
  String get searchingOpponent => 'Searching for Opponent';

  @override
  String get waitingForOpponent => 'Waiting for opponent...';

  @override
  String get matchFound => 'Match Found!';

  @override
  String get timeText => 'Time';

  @override
  String get roomClosedOrNotFound => 'Room closed or not found.';

  @override
  String get gameRoom => 'Game Room';

  @override
  String get roomCode => 'ROOM CODE';

  @override
  String get copyButton => 'Copy';

  @override
  String get roomCodeCopied => 'Room code copied to clipboard!';

  @override
  String get inviteFriend => 'Invite Friend';

  @override
  String get joinedPlayers => 'Joined Players';

  @override
  String get youText => 'You';

  @override
  String get leaveButton => 'Leave';

  @override
  String get startGameButton => 'Start Game';

  @override
  String get enterRoomCode => 'Enter Room Code';

  @override
  String get cancelButton => 'Cancel';

  @override
  String get joinButton => 'Join';

  @override
  String get roomFullError => 'Room is full (Maximum 10 players)!';

  @override
  String get roomNotFoundError => 'Room not found!';

  @override
  String get rulesPageTitle => '📜 Game Rules';

  @override
  String get rule1Title => '1. The Letter Rule';

  @override
  String get rule1Desc =>
      'A random letter is chosen at the start of each round. All your words must begin with this letter.';

  @override
  String get rule2Title => '2. Category Scoring';

  @override
  String get rule2Desc =>
      '• If both players write the same correct word: 5 Points\n• If players write different correct words: 10 Points\n• If only one player writes a correct word: 20 Points\n• Longest correct word: +2 Bonus Points\n• The match winner gets +100 Points.';

  @override
  String get rule3Title => '3. Ending Early & 20 Sec Rule';

  @override
  String get rule3Desc =>
      'You can press \'FINISH TURN\' when you fill at least 5 categories. The timer instantly drops to 20 seconds and you gain a +10 Time Bonus at the end of the round.';

  @override
  String get rule4Title => '4. 🏆 Match Win Bonus';

  @override
  String get rule4Desc =>
      '• When the match ends, +100 Victory Bonus is added to the winner\'s overall score and leaderboard.\n• In case of a tie, no extra +100 is added; only raw match points are reflected in the overall score.';

  @override
  String get rule5Title => '5. Valid Words';

  @override
  String get rule5Desc =>
      'Only real and concrete words are accepted in Object, Animal, Plant, and Country categories. Abstract or invalid words according to the official dictionary will not score.';

  @override
  String get understoodButton => 'UNDERSTOOD, RETURN TO GAME 👍';

  @override
  String get contactUsTitle => 'Contact Us';

  @override
  String get feedbackSuccess =>
      'Your feedback has been sent successfully. Thank you! 🎉';

  @override
  String get feedbackError => 'Error sending message:';

  @override
  String get anonymousPlayer => 'Anonymous Player';

  @override
  String get feedbackHeader => 'Your Feedback is Valuable to Us!';

  @override
  String feedbackSubtitle(String playerName) {
    return 'Welcome $playerName! You can send us complaints, suggestions, or report bugs regarding the game.';
  }

  @override
  String get feedbackSubjectLabel => 'Subject / Feedback Type';

  @override
  String get emailLabel => 'Your E-Mail (For reply)';

  @override
  String get invalidEmailError => 'Please enter a valid e-mail address.';

  @override
  String get messageLabel => 'Your Message';

  @override
  String get messageHint =>
      'You can write your thoughts or the issue you encountered in detail...';

  @override
  String get emptyMessageError => 'Please write your message.';

  @override
  String get shortMessageError =>
      'Please write a description of at least 10 characters.';

  @override
  String get sendingButton => 'Sending...';

  @override
  String get sendMessageButton => 'Send Message';

  @override
  String get feedbackTypeSuggestion => 'Suggestion';

  @override
  String get feedbackTypeComplaint => 'Complaint';

  @override
  String get feedbackTypeBug => 'Bug Report';

  @override
  String get feedbackTypeOther => 'Other';

  @override
  String get cheatingWarning =>
      'Your paper was confiscated for leaving the game screen for more than 5 seconds!';

  @override
  String playerEliminatedWarning(String playerName) {
    return '⚠️ $playerName was eliminated for submitting a blank paper (or disconnecting)!';
  }

  @override
  String get newHostWarning =>
      '👑 The host has left. You are the new room host!';

  @override
  String get winByForfeitTitle => 'Victory by Forfeit! 🏆';

  @override
  String get winByForfeitDesc =>
      'You won the game by forfeit because all other players disconnected!';

  @override
  String get goToResultsButton => 'Go to Results Page';

  @override
  String get eliminatedTitle => 'Eliminated! ❌';

  @override
  String get eliminatedDesc =>
      'You were eliminated for not writing any words in any category (or you disconnected).';

  @override
  String get returnToMainMenuButton => 'Return to Main Menu';

  @override
  String wrongLetterWarning(String letter) {
    return 'The word you entered must start with the letter \'$letter\'!';
  }

  @override
  String get inappropriateWordWarning => 'Inappropriate word detected!';

  @override
  String get singleNameWarning =>
      'You can only enter a single name in the name section!';

  @override
  String get connectionError => 'Connection error!';

  @override
  String get checkingWords => 'Checking Words... 🚀';

  @override
  String get answersSavedWaiting =>
      'Your answers are saved! 🚀\nWaiting for other players...';

  @override
  String get noOpponent => 'No Opponent';

  @override
  String roundNumberLabel(int roundNo) {
    return 'ROUND $roundNo';
  }

  @override
  String get timeBonus => 'TIME BONUS';

  @override
  String get everyoneReady => ' Everyone is Ready! Proceeding...';

  @override
  String playersReady(int ready, int total) {
    return '⏳ $ready / $total Players Ready';
  }

  @override
  String get waitingReady => 'WAITING...';

  @override
  String seeResultsWithTimer(int time) {
    return 'SEE RESULTS 🏆 ($time sec)';
  }

  @override
  String readyWithTimer(int time) {
    return 'I\'M READY 👍 ($time sec)';
  }

  @override
  String get appTitle => 'Word Categories';

  @override
  String tourProgress(int current, int total) {
    return 'Round: $current / $total';
  }

  @override
  String secondsLeft(int sec) {
    return '$sec sec';
  }

  @override
  String currentLetterLabel(String letter) {
    return 'Letter: $letter';
  }

  @override
  String categoryLabel(String category) {
    return '$category Category';
  }

  @override
  String get typeYourWordHint => 'Type your word here...';

  @override
  String get twentySecondsRule => '⚡ 20 SECONDS RULE INITIATED!';

  @override
  String get waitingForTimeEnd => 'Waiting for time to end...';

  @override
  String get last20SecondsNoBonus => 'LAST 20 SECONDS (NO BONUS)';

  @override
  String get finishTurnWithBonus => 'FINISH TURN (+10 TIME BONUS)';

  @override
  String get finishTurnMinWords => 'FINISH TURN (WRITE AT LEAST 5 WORDS)';

  @override
  String get previousButton => '◄ Previous';

  @override
  String get nextButton => 'Next ►';

  @override
  String get catName => 'Name';

  @override
  String get catCity => 'City';

  @override
  String get catAnimal => 'Animal';

  @override
  String get catPlant => 'Plant';

  @override
  String get catObject => 'Object';

  @override
  String get catCountry => 'Country';

  @override
  String get matchWinnerTitle => 'YOU ARE THE WINNER! 🎉';

  @override
  String get matchTieTitle => 'YOU SHARED THE LEAD!';

  @override
  String get matchLoserTitle => 'YOU LOST THE MATCH!';

  @override
  String get matchRankingTitle => 'MATCH RANKING';

  @override
  String get youLabel => '(You)';

  @override
  String get overallStatsTitle => 'YOUR OVERALL STATISTICS';

  @override
  String get overallScoreLabel => 'Overall Score:';

  @override
  String get rankingLabel => 'Your Rank:';

  @override
  String wentUpLabel(int diff) {
    return '(▲ Went up $diff)';
  }

  @override
  String wentDownLabel(int diff) {
    return '(▼ Went down $diff)';
  }

  @override
  String get noChangeLabel => '(- No change)';

  @override
  String get returnToHomeButton => 'Return to Home';

  @override
  String get pointsSuffix => 'Pts';

  @override
  String get privacyPolicyTitle => 'Privacy Policy';

  @override
  String get privacyLastUpdate => 'Last Updated: August 9, 2026';

  @override
  String get privacyIntro =>
      'This privacy policy explains our commitment to protecting the privacy of our players using the Name City mobile application. By using our app, you agree to the data processing practices outlined in this policy.';

  @override
  String get privacySection1Title => '1. Collected Data and Purpose';

  @override
  String get privacySection1Text =>
      '• Personal Data: Our app does not collect, store on your device, or request personal data such as email address, real name, ID number, or precise location.\n\n• Nickname and Scores: Random nicknames chosen by users and game scores are safely stored on Firebase solely for the purpose of matchmaking and displaying rankings on the leaderboard.';

  @override
  String get privacySection2Title => '2. Ads and Third Parties';

  @override
  String get privacySection2Text =>
      'Google AdMob is used to keep our app free. AdMob may use device advertising IDs to provide relevant ads. Additionally, Firebase Crashlytics is used, which collects anonymous data to detect and fix bugs.';

  @override
  String get privacySection3Title => '3. Children\'s Privacy';

  @override
  String get privacySection3Text =>
      'Name City game appeals to all ages. Our app does not knowingly collect any personal data (name, email, location) from children under the age of 13.';

  @override
  String get privacySection4Title => '4. Data Security and Contact';

  @override
  String get privacySection4Text =>
      'No collected data is sold or shared for marketing purposes. If you wish your nicknames and scores in the system to be deleted, you can contact us via bulentolgun75@gmail.com.';

  @override
  String get closeButton => 'Close and Return';

  @override
  String get inviteTitle => 'You are invited to play Name City Animal! 🎮';

  @override
  String get inviteBody => 'Come and compete!';

  @override
  String get inviteRoomCode => '📌 Room Code:';

  @override
  String get inviteLink => '🔗 Join Now:';

  @override
  String get friendsButton => 'Friends';

  @override
  String get tabMyList => 'My List';

  @override
  String get tabRequests => 'Requests';

  @override
  String get tabSearch => 'Search';

  @override
  String get emptyFriendList =>
      'You have no friends yet.\nYou can add from the \'Search\' tab!';

  @override
  String get emptyRequests => 'You have no pending requests.';

  @override
  String get searchFriendHint => 'Type your friend\'s exact name...';

  @override
  String get searchUserButton => 'SEARCH USER';

  @override
  String get cannotAddSelf => 'You cannot send a request to yourself!';

  @override
  String get newOpponent => 'New Opponent';

  @override
  String get addButton => 'Add';

  @override
  String get wantsToBeFriend => 'Wants to be friends';

  @override
  String get onlineStatus => 'Online';

  @override
  String get offlineStatus => 'Offline';

  @override
  String get inviteButton => 'Invite';

  @override
  String get inviteSentText => 'has been invited!';

  @override
  String get gameInviteTitle => 'GAME INVITE!';

  @override
  String get gameInviteBody =>
      'is inviting you to a match!\nDo you want to join?';

  @override
  String get rejectButton => 'Decline';

  @override
  String get acceptButton => 'Accept';

  @override
  String get roomExpired => 'Room is no longer available!';

  @override
  String get inviteDownloadAppStore => 'Download from the App Store';

  @override
  String get inviteDownloadGooglePlay => 'Download from Google Play';

  @override
  String get inviteContinueOnWeb => 'Continue on the web';

  @override
  String kelimeIslemPoints(int points) {
    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: '$points points',
      one: '1 point',
    );
    return '$_temp0';
  }

  @override
  String kelimeIslemGainedPoints(int points) {
    return '+$points points';
  }

  @override
  String get kelimeIslemNumberGoal => 'Reach the target number';

  @override
  String kelimeIslemExampleWord(String word) {
    return 'Example word: $word';
  }

  @override
  String get kelimeIslemGuest => 'Guest';

  @override
  String kelimeIslemInviteTitle(String game) {
    return '🎮 $game invitation';
  }

  @override
  String kelimeIslemInviteBody(String player, String game) {
    return '$player invites you to play $game.';
  }

  @override
  String get kelimeIslemInviteFailed => 'Could not open the invitation.';

  @override
  String get kelimeIslemShareFailed =>
      'Could not share the invitation. You can copy the room code.';

  @override
  String get kelimeIslemCardSubtitle => 'Word and math challenge';

  @override
  String get kelimeIslemOpenPackError => 'Could not open the word pack.';

  @override
  String get kelimeIslemChooseJokerLetter => '★ Pick a Letter for Joker';

  @override
  String kelimeIslemNoValidWord(int points, String sampleWord) {
    return 'No valid word was formed ($points points). Example word: $sampleWord';
  }

  @override
  String kelimeIslemValidWord(String word, int points) {
    return 'Great! “$word” is valid (+$points points) 🎉';
  }

  @override
  String kelimeIslemInvalidWord(int points, String word, String sampleWord) {
    return '“$word” was not found in the dictionary ($points points). Example word: $sampleWord';
  }

  @override
  String get kelimeIslemInvalidOperation =>
      'Invalid operation for these numbers!';

  @override
  String kelimeIslemExactResult(int target, int points) {
    return 'Exact hit! You reached $target (+$points points) 🎯';
  }

  @override
  String kelimeIslemClosestResult(int result, int difference, int points) {
    return 'Closest result: $result (Difference: $difference → +$points points)';
  }

  @override
  String get kelimeIslemHeader => 'LETTERS & NUMBERS';

  @override
  String get kelimeIslemLongestWords => 'Longest possible words';

  @override
  String get kelimeIslemShowResults => 'SEE RESULTS';

  @override
  String get kelimeIslemNextRoundHeader => 'NEXT ROUND';

  @override
  String get kelimeIslemWordRound => 'LETTERS ROUND';

  @override
  String get kelimeIslemWordHint => 'Tap the letters to form a word ...';

  @override
  String get kelimeIslemUndo => 'Undo';

  @override
  String get kelimeIslemConfirmWord => 'Confirm word';

  @override
  String get kelimeIslemNumberRound => 'NUMBERS ROUND';

  @override
  String get kelimeIslemTarget => 'TARGET NUMBER';

  @override
  String get kelimeIslemConfirmResult => 'Confirm result';

  @override
  String kelimeIslemRoundsComplete(int rounds) {
    return '$rounds ROUNDS COMPLETE!';
  }

  @override
  String get kelimeIslemGuestScoreNote => 'Guest scores are not saved online.';

  @override
  String get kelimeIslemScoreSaveFailed => 'Score not saved. Try again.';

  @override
  String get kelimeIslemRetrySave => 'RETRY SAVE';

  @override
  String get kelimeIslemSoloScoreSaved => 'Saved to Solo & Total score ✓';

  @override
  String get kelimeIslemPlayAgain => 'PLAY AGAIN';

  @override
  String get kelimeIslemBackToMenu => 'Back to menu';

  @override
  String get kelimeIslemWordTooShort =>
      'Build a word of at least 3 letters. Choose a letter for the wildcard if you used it.';

  @override
  String get kelimeIslemCheckingPack => 'Checking the word pack…';

  @override
  String kelimeIslemUnknownWord(String word) {
    return '❌ “$word” is not in the dictionary. Try again!';
  }

  @override
  String get kelimeIslemSubmissionFailed =>
      'Could not submit the answer. Try again.';

  @override
  String get kelimeIslemInvalidSubtraction =>
      'Subtraction must give a positive whole number.';

  @override
  String kelimeIslemInvalidDivision(int dividend, int divisor) {
    return '$dividend cannot be divided evenly by $divisor.';
  }

  @override
  String kelimeIslemBoardReset(int result) {
    return 'Board cleared. Your saved result of $result is still available. 📌';
  }

  @override
  String get kelimeIslemMatchResults => '🏆 MATCH RESULTS';

  @override
  String get kelimeIslemRoomPackError =>
      'Could not verify the room’s word pack.';

  @override
  String kelimeIslemSubmittedCount(int submitted, int total) {
    return 'Submitted: $submitted/$total';
  }

  @override
  String kelimeIslemYourScore(int points) {
    return 'Your score: $points';
  }

  @override
  String get kelimeIslemWordGoal => 'Build the longest word';

  @override
  String get kelimeIslemJoker => 'Wildcard';

  @override
  String get kelimeIslemClear => 'Clear';

  @override
  String get kelimeIslemCheckingAnswer => 'Checking…';

  @override
  String kelimeIslemBoardResult(int result, int difference) {
    return 'Board: $result (difference: $difference)';
  }

  @override
  String kelimeIslemSavedResult(int result, int difference) {
    return '📌 Saved: $result (difference: $difference)';
  }

  @override
  String kelimeIslemConfirmBestResult(int result) {
    return 'Confirm best result ($result)';
  }

  @override
  String get kelimeIslemSaveAndReset => 'Save and reset';

  @override
  String kelimeIslemAnswerSaved(int points) {
    return 'Answer saved! +$points pts 🎉';
  }

  @override
  String kelimeIslemWaitingForPlayers(int submitted, int total) {
    return 'Waiting for the other players ($submitted/$total)…';
  }

  @override
  String kelimeIslemExactWinner(String player) {
    return '🎯 $player reached the exact target!';
  }

  @override
  String kelimeIslemRoundResultsNumbered(int round) {
    return '⏱ Round $round results';
  }

  @override
  String kelimeIslemExampleSolution(String solution) {
    return 'Example solution: $solution';
  }

  @override
  String get kelimeIslemNoAnswer => 'No answer submitted';

  @override
  String kelimeIslemTotalScore(int points) {
    return 'Total: $points';
  }

  @override
  String get kelimeIslemNextRound => 'Next round';

  @override
  String get kelimeIslemWaitingForNextRound =>
      'Waiting for the host to start the next round…';

  @override
  String get kelimeIslemTitle => 'Letters & Numbers';

  @override
  String get kelimeIslemInviteOnWhatsApp => 'Invite via WhatsApp';

  @override
  String get kelimeIslemWaitingForHost => 'Waiting for the host to start...';

  @override
  String get kelimeIslemLeaveRoom => 'Leave room';

  @override
  String get kelimeIslemArenaSubtitle => 'LETTERS & NUMBERS ARENA';

  @override
  String kelimeIslemWelcome(String player) {
    return 'Welcome, $player!';
  }

  @override
  String get kelimeIslemInstructions =>
      'Build the longest word with eight letters and a wildcard. Then reach the target with six numbers.';

  @override
  String get kelimeIslemMultiplayer => 'Multiplayer';

  @override
  String get kelimeIslemDifficulty => 'Word difficulty';

  @override
  String get kelimeIslemPlaySolo => 'Play solo';

  @override
  String get kelimeIslemPlayWithFriends => 'Play with friends (2–10 players)';

  @override
  String get kelimeIslemRoomPackChanged => 'The room’s word pack changed.';

  @override
  String get kelimeIslemInvalidIntegerOperation => 'Invalid integer operation!';

  @override
  String kelimeIslemPvpInvalidWord(int points, String word) {
    return '$word (invalid, $points points)';
  }

  @override
  String kelimeIslemPvpNoWord(int points) {
    return 'No valid word was formed ($points points)';
  }

  @override
  String kelimeIslemPvpWin(int points) {
    return 'You Won! 🏆\n+$points Points';
  }

  @override
  String kelimeIslemPvpLoss(int points) {
    return 'Opponent Won! 😢\nYour Score: $points';
  }

  @override
  String kelimeIslemPvpTie(int points) {
    return 'It\'s a Tie! 🤝\nScore: $points';
  }

  @override
  String get kelimeIslemMatchOver => 'MATCH OVER!';

  @override
  String get kelimeIslemBackToLobby => 'Back to Lobby';

  @override
  String kelimeIslemWaitingForPlayer(String player) {
    return 'Waiting for $player...';
  }

  @override
  String get kelimeIslemRoundResults => 'ROUND RESULTS';

  @override
  String get kelimeIslemFinishMatch => 'Finish Match';

  @override
  String get kelimeIslemLeaderboardTitle => 'LEADERBOARD';

  @override
  String get kelimeIslemOverall => 'Total';

  @override
  String get kelimeIslemPvp => 'PvP';

  @override
  String get kelimeIslemLeaderboardError => 'Error loading leaderboard.';

  @override
  String get kelimeIslemEmptyLeaderboard =>
      'No scores yet.\nPlay the first game to take the lead!';

  @override
  String get kelimeIslemSoloShort => 'Solo';

  @override
  String get appLanguageTooltip => 'App language';

  @override
  String get guestPlayer => 'Guest';

  @override
  String welcomeNamedPlayer(String player) {
    return 'Welcome, $player!';
  }

  @override
  String readyNamedPlayer(String player) {
    return 'Ready, $player?';
  }

  @override
  String roomInviteSignIn(String code) {
    return 'Room invitation received (code: $code). Sign in to join.';
  }

  @override
  String get roomInviteDetected =>
      'Invitation detected! Taking you to the room…';

  @override
  String get roomInviteFailed => 'Could not open the invitation.';

  @override
  String get roomInviteShareFailed =>
      'Could not share the invitation. You can copy the room code.';

  @override
  String namedGameInviteTitle(String game) {
    return '🎮 $game invitation';
  }

  @override
  String namedGameInviteBody(String player, String game) {
    return '$player invites you to play $game.';
  }

  @override
  String get profileNicknamePrompt => 'Enter a nickname to get started';

  @override
  String get nicknameLabel => 'Your nickname';

  @override
  String get continueButton => 'Continue';

  @override
  String get nicknameTaken =>
      'This nickname is already taken. Try another name.';

  @override
  String get nicknameDialogTitle => 'What should we call you?';

  @override
  String get nicknameExample => 'E.g. Player123';

  @override
  String get nicknameRequired => 'Enter a nickname';

  @override
  String nicknameMinLength(int count) {
    return 'Your nickname must be at least $count characters long.';
  }

  @override
  String get beginButton => 'START';

  @override
  String get tournamentFinished => '🏆 TOURNAMENT COMPLETE 🏆';

  @override
  String get tournamentChampions => 'Meet the champions!';

  @override
  String scoreWithPoints(int points) {
    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: '$points points',
      one: '1 point',
    );
    return '$_temp0';
  }

  @override
  String get commonSelfInvite => 'You cannot send yourself a friend request.';

  @override
  String get commonInviteFailed => 'Could not send the request. Try again.';

  @override
  String get commonActionFailed => 'Could not complete the action. Try again.';

  @override
  String get commonPlayWithFriends => 'Play with friends (2–10 players)';

  @override
  String get commonCreateRoom => 'Create room';

  @override
  String get commonJoinByCode => 'Join by code';

  @override
  String get commonFriendName => 'Friend’s username…';

  @override
  String get commonSendRequest => 'Send request';

  @override
  String get commonSentFriendRequest => 'Sent a friend request';

  @override
  String get commonInviteFriends => 'Your friends (create a room and invite)';

  @override
  String get commonCreateRoomFailed => 'Could not create the room. Try again.';

  @override
  String get commonJoinRoom => 'Join room';

  @override
  String get commonConnectionFailed => 'Could not connect. Try again.';

  @override
  String get commonShareCodeInstructions =>
      'Your friends can join the room using the code below.';

  @override
  String get commonInviteWhatsApp => 'Invite via WhatsApp';

  @override
  String get commonSendInviteCode => 'Send code as an invitation';

  @override
  String get commonStartFailed => 'Could not start the game. Try again.';

  @override
  String get commonWaitingForPlayers => 'Waiting for at least 2 players…';

  @override
  String get commonWaitingForHost => 'Waiting for the host to start…';

  @override
  String get commonLeaveFailed => 'Could not leave the room. Try again.';

  @override
  String get commonLeaveRoom => 'Leave room';

  @override
  String get commonClose => 'Close';

  @override
  String get commonLeaderboard => 'Leaderboard';

  @override
  String get commonLeaderboardFailed => 'Could not load the leaderboard.';

  @override
  String get commonNoScores => 'No scores yet.';

  @override
  String get commonTotal => 'Total';

  @override
  String get commonSolo => 'Solo';

  @override
  String get commonMultiplayer => 'Multiplayer (Arena)';

  @override
  String get commonRetry => 'Try again';

  @override
  String get commonSubmit => 'SUBMIT';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonRoundOver => 'Round over';

  @override
  String get commonFinalResults => 'Show final results';

  @override
  String get commonNextRoundFailed =>
      'Could not start the next round. Try again.';

  @override
  String get commonConnectionTimedOut =>
      'You left the room because the connection timed out.';

  @override
  String get commonScoreSaveFailed => 'Could not save your leaderboard score.';

  @override
  String get commonReadPackFailed => 'Could not read the word pack. Try again.';

  @override
  String commonAlreadyFriend(String name) {
    return '$name is already on your friends list!';
  }

  @override
  String commonPendingRequest(String name) {
    return 'You already have a pending request for $name.';
  }

  @override
  String commonRequestSent(String name) {
    return 'Friend request sent to $name!';
  }

  @override
  String commonFriendAdded(String name) {
    return '$name is now on your friends list!';
  }

  @override
  String commonIncomingRequests(int count) {
    return 'Incoming friend requests ($count)';
  }

  @override
  String commonStartGame(int count) {
    return 'Start game ($count players)';
  }

  @override
  String commonRoomTitle(int count) {
    return 'Game room ($count/10)';
  }

  @override
  String commonInvitation(String game, String code) {
    return 'Join my $game game! Room code: $code';
  }

  @override
  String get gameSelectionTitle => 'Choose a Game';

  @override
  String get gameSelectionPrompt => 'Which game would you like to play?';

  @override
  String get categoriesCardDescription => 'Categories and word game';

  @override
  String get playGameButton => 'PLAY';

  @override
  String get hangmanTitle => 'Hangman';

  @override
  String get hangmanCardDescription => 'Guess the hidden word';

  @override
  String get wordleTitle => 'Word Find (Wordle)';

  @override
  String get wordleCardDescription => 'Guess the 5-letter word in 6 tries';

  @override
  String get harfAlTitle => 'Letter Reveal';

  @override
  String get harfAlCardDescription => 'Reveal letters and solve fast';

  @override
  String get sonHarfTitle => 'Word Chain';

  @override
  String get sonHarfCardDescription => 'Build word chains before time runs out';

  @override
  String get tabooTitle => 'Taboo';

  @override
  String get tabooCardDescription => 'Describe words without forbidden clues';

  @override
  String get userAgreementText =>
      'I have read the User Agreement. I accept that there is strictly zero tolerance for objectionable, abusive, or offensive content.';

  @override
  String get userAgreementRequired =>
      'You must accept the User Agreement to enter the game.';

  @override
  String get reportPlayerTitle => 'Report / Block';

  @override
  String reportPlayerDescription(String player) {
    return 'Do you want to report and block the user \'$player\' for inappropriate content?\n\nThis will be reviewed within 24 hours, and the user will be instantly hidden.';
  }

  @override
  String get reportPlayerBlock => 'Block';

  @override
  String get reportPlayerSuccess => 'User blocked. They will no longer appear.';

  @override
  String get reportPlayerTooltip => 'Report and Block';

  @override
  String hangmanDefinitionHint(String clue) {
    return 'Hint: $clue';
  }
}
