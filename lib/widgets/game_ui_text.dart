import 'package:flutter/widgets.dart';

import '../database/database_manifest.dart';
import '../l10n/app_localizations.dart';

class GameUiText {
  const GameUiText(this.language);

  GameUiText.of(BuildContext context)
      : language = DatabaseLanguage.fromCode(
            Localizations.localeOf(context).languageCode);

  final DatabaseLanguage language;

  AppLocalizations get _l10n => lookupAppLocalizations(Locale(language.name));

  String seconds(int value) => _l10n.secondsLeft(value);

  String playerName(String name) =>
      name == 'Misafir' ? _l10n.guestPlayer : name;

  String welcome(String name) => _l10n.welcomeNamedPlayer(playerName(name));

  String ready(String name) => _l10n.readyNamedPlayer(playerName(name));

  String get selfInvite => _l10n.commonSelfInvite;

  String get inviteFailed => _l10n.commonInviteFailed;

  String get actionFailed => _l10n.commonActionFailed;

  String get playWithFriends => _l10n.commonPlayWithFriends;

  String get createRoom => _l10n.commonCreateRoom;

  String get joinByCode => _l10n.commonJoinByCode;

  String get friendName => _l10n.commonFriendName;

  String get sendRequest => _l10n.commonSendRequest;

  String get sentFriendRequest => _l10n.commonSentFriendRequest;

  String get inviteFriends => _l10n.commonInviteFriends;

  String get createRoomFailed => _l10n.commonCreateRoomFailed;

  String get joinRoom => _l10n.commonJoinRoom;

  String get cancel => _l10n.cancelButton;

  String get join => _l10n.joinButton;

  String get connectionFailed => _l10n.commonConnectionFailed;

  String get shareCodeInstructions => _l10n.commonShareCodeInstructions;

  String get codeCopied => _l10n.roomCodeCopied;

  String get inviteWhatsApp => _l10n.commonInviteWhatsApp;

  String get sendInviteCode => _l10n.commonSendInviteCode;

  String get startFailed => _l10n.commonStartFailed;

  String get waitingForPlayers => _l10n.commonWaitingForPlayers;

  String get waitingForHost => _l10n.commonWaitingForHost;

  String get leaveFailed => _l10n.commonLeaveFailed;

  String get leaveRoom => _l10n.commonLeaveRoom;

  String get close => _l10n.commonClose;

  String get leaderboard => _l10n.commonLeaderboard;

  String get leaderboardFailed => _l10n.commonLeaderboardFailed;

  String get noScores => _l10n.commonNoScores;

  String get total => _l10n.commonTotal;

  String get solo => _l10n.commonSolo;

  String get multiplayer => _l10n.commonMultiplayer;

  String get retry => _l10n.commonRetry;

  String get submit => _l10n.commonSubmit;

  String get delete => _l10n.commonDelete;

  String get points => _l10n.pointsSuffix;

  String get roundOver => _l10n.commonRoundOver;

  String get finalResults => _l10n.commonFinalResults;

  String get nextRoundFailed => _l10n.commonNextRoundFailed;

  String get connectionTimedOut => _l10n.commonConnectionTimedOut;

  String get scoreSaveFailed => _l10n.commonScoreSaveFailed;

  String get readPackFailed => _l10n.commonReadPackFailed;

  String alreadyFriend(String name) => _l10n.commonAlreadyFriend(name);

  String pendingRequest(String name) => _l10n.commonPendingRequest(name);

  String requestSent(String name) => _l10n.commonRequestSent(name);

  String friendAdded(String name) => _l10n.commonFriendAdded(name);

  String incomingRequests(int count) => _l10n.commonIncomingRequests(count);

  String startGame(int count) => _l10n.commonStartGame(count);

  String roomTitle(int count) => _l10n.commonRoomTitle(count);

  String invitation(String game, String code) =>
      _l10n.commonInvitation(game, code);
}
