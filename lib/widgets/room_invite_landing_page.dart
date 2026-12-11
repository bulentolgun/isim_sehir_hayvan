import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../database/database_manifest.dart';
import '../l10n/app_localizations.dart';

class RoomInviteLandingPage extends StatelessWidget {
  const RoomInviteLandingPage({
    super.key,
    required this.isIOS,
    required this.onContinueOnWeb,
    this.roomCode,
    this.onOpenStore,
  });

  static final Uri iosStoreUri =
      Uri.parse('https://apps.apple.com/app/id6800477424');
  static final Uri androidStoreUri = Uri.https(
    'play.google.com',
    '/store/apps/details',
    {'id': 'com.tamam.isim_sehir_hayvan'},
  );

  final bool isIOS;
  final VoidCallback onContinueOnWeb;
  final String? roomCode;
  final Future<bool> Function(Uri uri)? onOpenStore;

  Uri get storeUri => isIOS ? iosStoreUri : androidStoreUri;

  Future<void> _launchStore() async {
    final handler = onOpenStore;
    if (handler != null) {
      await handler(storeUri);
      return;
    }
    try {
      final launched = await launchUrl(
        storeUri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        await launchUrl(storeUri, mode: LaunchMode.platformDefault);
      }
    } catch (_) {
      try {
        await launchUrl(storeUri, mode: LaunchMode.platformDefault);
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context);
    final lang = DatabaseLanguage.fromCode(locale.languageCode);

    final liveBadgeText = lang.text(
      'CANLI ODA DAVETİ',
      'LIVE ROOM INVITE',
      'LIVE-RAUMEINLADUNG',
      'INVITACIÓN EN VIVO',
    );
    final roomPrefix = lang.text('ODA', 'ROOM', 'RAUM', 'SALA');
    final subtitle = lang.text(
      'Arkadaşın seni odaya bekliyor! Uygulamayı indirerek daha akıcı oyna veya anında tarayıcıdan katıl.',
      'Your friend is waiting in the room! Download the app for the smoothest experience or join right away on the web.',
      'Dein Freund wartet im Raum! Lade die App für das beste Erlebnis herunter oder spiele direkt im Browser mit.',
      '¡Tu amigo te espera en la sala! Descarga la app para jugar sin cortes o únete al instante desde la web.',
    );
    final recommendedBadge = lang.text(
      'EN İYİ DENEYİM',
      'BEST EXPERIENCE',
      'BESTES ERLEBNIS',
      'MEJOR EXPERIENCIA',
    );
    final orDivider = lang.text('veya', 'or', 'oder', 'o');
    final webHint = lang.text(
      'Kurulum gerektirmez · Odaya hemen bağlan',
      'No install required · Join the room instantly',
      'Keine Installation nötig · Sofort beitreten',
      'Sin instalación · Únete a la sala al instante',
    );

    final perks = [
      (
        Icons.bolt_rounded,
        const Color(0xFFFFD166),
        lang.text('Anında Katıl', 'Instant Join', 'Sofort dabei', 'Acceso rápido'),
      ),
      (
        Icons.sports_esports_rounded,
        const Color(0xFF38BDF8),
        lang.text('10 Oyun', '10 Games', '10 Spiele', '10 Juegos'),
      ),
      (
        Icons.emoji_events_rounded,
        const Color(0xFF34D399),
        lang.text('Liderlik', 'Rankings', 'Rangliste', 'Ranking'),
      ),
    ];

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Rich deep cosmic indigo-violet gradient background
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF101336),
                  Color(0xFF231B63),
                  Color(0xFF3B1A78),
                  Color(0xFF161A42),
                ],
              ),
            ),
          ),
          // Ambient glowing orbs
          Positioned(
            top: -80,
            right: -60,
            child: _GlowOrb(
              size: 260,
              color: const Color(0xFF38BDF8).withValues(alpha: 0.22),
            ),
          ),
          Positioned(
            bottom: -90,
            left: -70,
            child: _GlowOrb(
              size: 280,
              color: const Color(0xFFF59E0B).withValues(alpha: 0.18),
            ),
          ),
          Positioned(
            top: 180,
            left: -50,
            child: _GlowOrb(
              size: 180,
              color: const Color(0xFFA855F7).withValues(alpha: 0.22),
            ),
          ),

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: 0.13),
                          Colors.white.withValues(alpha: 0.06),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.22),
                        width: 1.4,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.35),
                          blurRadius: 32,
                          offset: const Offset(0, 14),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // App emblem
                        Center(
                          child: Container(
                            width: 72,
                            height: 72,
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Color(0xFFFFD166),
                                  Color(0xFFF59E0B),
                                  Color(0xFF38BDF8),
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFF59E0B)
                                      .withValues(alpha: 0.38),
                                  blurRadius: 22,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: Container(
                                color: const Color(0xFF171A42),
                                child: Image.asset(
                                  'assets/logo_game_zone.webp',
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Icon(
                                    Icons.sports_esports_rounded,
                                    color: Color(0xFFFFD166),
                                    size: 44,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Live invite badge + optional Room Code chip
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFF10B981)
                                    .withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: const Color(0xFF34D399)
                                      .withValues(alpha: 0.65),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF34D399),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 7),
                                  Text(
                                    liveBadgeText,
                                    style: const TextStyle(
                                      color: Color(0xFFA7F3D0),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.7,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (roomCode != null && roomCode!.trim().isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF38BDF8)
                                      .withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: const Color(0xFF38BDF8)
                                        .withValues(alpha: 0.7),
                                  ),
                                ),
                                child: Text(
                                  '$roomPrefix #${roomCode!.trim()}',
                                  style: const TextStyle(
                                    color: Color(0xFFE0F2FE),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.9,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Title & inviting copy
                        Text(
                          strings.gameInviteTitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          subtitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.82),
                            fontSize: 13.5,
                            height: 1.4,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Compact feature micro-pills
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final (icon, color, label) in perks)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.14),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(icon, size: 15, color: color),
                                    const SizedBox(width: 5),
                                    Text(
                                      label,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 18),

                        // Primary Store CTA (Golden glowing gradient button)
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFFFFD166),
                                Color(0xFFF59E0B),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFF59E0B)
                                    .withValues(alpha: 0.42),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: _launchStore,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 18, vertical: 15),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      isIOS
                                          ? Icons.apple
                                          : Icons.shop_rounded,
                                      color: const Color(0xFF1E1B4B),
                                      size: 26,
                                    ),
                                    const SizedBox(width: 10),
                                    Flexible(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            isIOS
                                                ? strings.inviteDownloadAppStore
                                                : strings
                                                    .inviteDownloadGooglePlay,
                                            style: const TextStyle(
                                              color: Color(0xFF1E1B4B),
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                          Text(
                                            recommendedBadge,
                                            style: TextStyle(
                                              color: const Color(0xFF1E1B4B)
                                                  .withValues(alpha: 0.72),
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 0.6,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    const Icon(
                                      Icons.arrow_forward_rounded,
                                      color: Color(0xFF1E1B4B),
                                      size: 20,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Divider
                        Row(
                          children: [
                            Expanded(
                              child: Divider(
                                color: Colors.white.withValues(alpha: 0.2),
                              ),
                            ),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              child: Text(
                                orDivider,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.65),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Divider(
                                color: Colors.white.withValues(alpha: 0.2),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Secondary Web CTA
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.09),
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.48),
                              width: 1.4,
                            ),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 18, vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          onPressed: onContinueOnWeb,
                          icon: const Icon(
                            Icons.language_rounded,
                            color: Color(0xFF38BDF8),
                            size: 22,
                          ),
                          label: Text(
                            strings.inviteContinueOnWeb,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          webHint,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.58),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0.0)],
          ),
        ),
      ),
    );
  }
}
