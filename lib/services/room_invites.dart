import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/app_localizations.dart';

const roomInviteHost = 'www.isimsehiroyunu.com';
const _inviteHosts = {
  roomInviteHost,
  'isimsehiroyunu.com',
  'isim-sehir-multiplayer.web.app',
  'isim-sehir-multiplayer.firebaseapp.com',
  'oyun.ortaokulingilizce.org',
  'ortaokulingilizce.org',
};
final _roomCodePattern = RegExp(r'^\d{4}$');

Uri roomInviteUrl(String code) {
  if (!_roomCodePattern.hasMatch(code)) {
    throw ArgumentError.value(code, 'code', 'Oda kodu dört haneli olmalı.');
  }
  return Uri.https(roomInviteHost, '/join', {'code': code});
}

String? roomCodeFromInvite(Uri url, {bool allowLocal = false}) {
  final supportedSite =
      url.scheme == 'https' && _inviteHosts.contains(url.host);
  final localPreview = allowLocal &&
      (url.scheme == 'http' || url.scheme == 'https') &&
      const {'127.0.0.1', 'localhost', '::1'}.contains(url.host);
  if (!supportedSite && !localPreview) return null;
  if (url.path.isNotEmpty &&
      url.path != '/join' &&
      url.path != '/join/' &&
      url.path != '/') {
    return null;
  }

  List<String>? codes;
  try {
    codes = url.queryParametersAll['code'];
  } on FormatException {
    return null;
  }
  if (codes == null ||
      codes.length != 1 ||
      !_roomCodePattern.hasMatch(codes.single)) {
    return null;
  }
  return codes.single;
}

String roomInviteMessage(String text, String code) =>
    '$text\n${roomInviteUrl(code)}';

Uri whatsappInviteUrl(String message, {bool native = false}) {
  if (native) {
    return Uri(
      scheme: 'whatsapp',
      host: 'send',
      query: 'text=${Uri.encodeComponent(message)}',
    );
  }
  return Uri.https('api.whatsapp.com', '/send', {'text': message});
}

Future<void> shareRoomInvite(BuildContext context, String message,
    {String? subject, String? failureMessage}) async {
  final box = context.findRenderObject();
  final Rect? origin = box is RenderBox && box.hasSize
      ? box.localToGlobal(Offset.zero) & box.size
      : null;
  try {
    await SharePlus.instance.share(ShareParams(
      text: message,
      subject: subject,
      sharePositionOrigin: origin,
    ));
  } catch (error) {
    debugPrint('Oda daveti paylaşılamadı: $error');
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(failureMessage ??
                AppLocalizations.of(context)!.roomInviteShareFailed)),
      );
    }
  }
}

Future<void> shareRoomInviteOnWhatsApp(BuildContext context, String message,
    {String? failureMessage}) async {
  final native = !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  for (final url in [
    if (native) whatsappInviteUrl(message, native: true),
    whatsappInviteUrl(message)
  ]) {
    try {
      if (await launchUrl(url, mode: LaunchMode.externalApplication)) return;
    } catch (error) {
      debugPrint('WhatsApp daveti açılamadı: $error');
    }
  }
  if (context.mounted) {
    await shareRoomInvite(context, message, failureMessage: failureMessage);
  }
}
