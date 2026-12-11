// ==========================================
// BÖLÜM 1: KÜTÜPHANELER VE İÇE AKTARMALAR (IMPORTS)
// ==========================================
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'database_helper.dart';
import 'services/sozluk_service.dart';
import 'login_page.dart';
import 'multiplayer_navigation.dart';
import 'services/app_language.dart';
import 'services/multiplayer_rooms.dart';
import 'services/play_time_ad_gate.dart';
import 'services/room_invites.dart';
import 'auth_service.dart';
import 'services/global_social_service.dart';
import 'deep_link_service.dart';
import 'firebase_options.dart';
import 'ad_service.dart';
import 'l10n/app_localizations.dart';
import 'widgets/room_invite_landing_page.dart';
import 'widgets/game_ui_text.dart';

export 'services/app_language.dart' show appLocale;
// ============================================================================
// BÖLÜM 1 SONU
// ============================================================================

// ==========================================
// BÖLÜM 2: TEMEL BAŞLATMA VE ÇEVRE DEĞİŞKENLERİ (.env)
// ==========================================
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadAppLanguage();

  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWeb;
  }

  try {
    //await dotenv.load(fileName: ".env");
  } catch (e) {
    debugPrint("🚨 .env dosyası bulunamadı: $e");
  }
// ============================================================================
// BÖLÜM 2 SONU
// ============================================================================

// ==========================================
// BÖLÜM 3: FIREBASE, CRASHLYTICS VE KİMLİK DOĞRULAMA (AUTH)
// ==========================================
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint("⚠️ Firebase zaten çalışıyor (Android Otomatik Başlatma). Hata yoksayıldı!");
  }

  if (!kIsWeb) {
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
  }

  FirebaseAuth.instance.signInAnonymously().then((_) {
    debugPrint("✅ Firebase Anonim Giriş Başarılı!");
  }).catchError((e) {
    debugPrint("🚨 Firebase Anonim Giriş Hatası: $e");
  });
// ============================================================================
// BÖLÜM 3 SONU
// ============================================================================

// ==========================================
// BÖLÜM 4: REKLAM MOTORU, YEREL VERİTABANI VE UYGULAMA BAŞLATMA
// ==========================================
  if (AdService.instance.interstitialAdUnitId.isNotEmpty) {
    await PlayTimeAdGate.instance.initialize();
  }
  runApp(const MyApp());

  WidgetsBinding.instance.addPostFrameCallback((_) async {
    try {
      await AdService.instance.initializeAds();
    } catch (error) {
      debugPrint('AdMob başlatılamadı: $error');
    }
  });

  WidgetsBinding.instance.addPostFrameCallback((_) async {
    try {
      await DatabaseHelper.instance.database;
      await SozlukService().database;
      debugPrint("✅ Türkçe Sözlük (38.266 kelime) hazır!");
    } catch (e) {
      debugPrint("SQLite hatası: $e");
    }

  });
}
// ============================================================================
// BÖLÜM 4 SONU
// ============================================================================

// ==========================================
// BÖLÜM 5: UYGULAMA KÖK SINIFI (MYAPP) VE ARAYÜZ YAPILANDIRMASI
// ==========================================
String? globalBekleyenOdaKodu;
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  // ==========================================================================
  // ALT BÖLÜM 5.1: BAŞLANGIÇ VE DERİN BAĞLANTI DİNLEYİCİSİ
  // ==========================================================================
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _updateAdClock(WidgetsBinding.instance.lifecycleState);

    GlobalSocialService.instance.configure(
      navigatorKey: navigatorKey,
      onAcceptInviteWithGameType: _acceptRoomInvite,
    );

    DeepLinkService.initDeepLinks((odaKodu) async {
      debugPrint("Gelen Otomatik Oda Kodu: $odaKodu");
      if (GlobalSocialService.instance.hasActiveProfile) {
        try {
          await _acceptRoomInvite(odaKodu, null, null);
        } catch (e) {
          final context = navigatorKey.currentContext;
          if (context != null && context.mounted) {
            final copy = GameUiText.of(context);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(e is RoomException ? e.message : copy.connectionFailed)),
            );
          }
        }
        return;
      }
      globalBekleyenOdaKodu = odaKodu;

      final routeContext = navigatorKey.currentContext;
      if (routeContext != null) {
        ScaffoldMessenger.of(routeContext).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(routeContext)!.roomInviteSignIn(odaKodu)),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    });
  }
  // ==========================================================================
  // ALT BÖLÜM 5.1 SONU
  // ==========================================================================

  Future<void> _acceptRoomInvite(
    String code,
    String? gameType,
    String? matchId,
  ) async {
    final profile = await AuthService().getSavedProfile();
    final nickname = profile?['nickname'] as String?;
    if (profile == null || nickname == null || nickname == 'Misafir') {
      throw const RoomException.localized(
        'Önce oyuncu profiline giriş yapmalısın.',
        'Sign in to your player profile first.',
        'Melde dich zuerst bei deinem Spielerprofil an.',
        'Inicia sesión en tu perfil de jugador primero.',
      );
    }

    final nav = navigatorKey.currentState;
    if (nav == null || !nav.mounted) {
      throw const RoomException.localized(
        'Uygulama henüz hazır değil.',
        'The app is still loading.',
        'Die App wird noch geladen.',
        'La aplicación aún está cargando.',
      );
    }
    final room = await MultiplayerRooms.join(
      code: code,
      player: nickname,
      language: appLocale.value.languageCode,
      expectedGame: gameType,
      expectedMatch: matchId,
    );
    if (!nav.mounted) return;
    nav.push(multiplayerLobbyRoute(
      room: room,
      name: nickname,
      face: profile['yuzIndex'] as int,
      accessory: profile['aksesuarIndex'] as int,
      color: profile['renkIndex'] as int,
    ));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _updateAdClock(state);
    if (state == AppLifecycleState.resumed) {
      GlobalSocialService.instance.setForeground(true);
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      GlobalSocialService.instance.setForeground(false);
    }
  }

  void _updateAdClock(AppLifecycleState? state) {
    if (AdService.instance.interstitialAdUnitId.isEmpty) return;
    final foreground = state == AppLifecycleState.resumed;
    PlayTimeAdGate.instance.setForeground(foreground);
    if (foreground) AdService.instance.loadInterstitialAd();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _updateAdClock(AppLifecycleState.detached);
    DeepLinkService.dispose();
    super.dispose();
  }
  // ==========================================================================
  // ALT BÖLÜM 5.3 SONU
  // ==========================================================================

  // ==========================================================================
  // ALT BÖLÜM 5.4: MATERIALAPP VE ÇOKLU DİL YAPILANDIRMASI
  // ==========================================================================
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: appLocale,
      builder: (context, locale, child) {
        return MaterialApp(
          navigatorKey: navigatorKey,
          onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
          debugShowCheckedModeBanner: false,
          builder: (context, child) {
            if (kIsWeb) {
              return LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth > 600) {
                    return Container(
                      color: Colors.blueGrey.shade50,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 800),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withAlpha(15),
                                  blurRadius: 15,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: child,
                          ),
                        ),
                      ),
                    );
                  }
                  return child!;
                },
              );
            }
            return child!;
          },
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.indigo,
              primary: Colors.indigo,
            ),
            useMaterial3: true,
            scaffoldBackgroundColor: Colors.white,
            scrollbarTheme: ScrollbarThemeData(
              thumbVisibility: WidgetStateProperty.all(true),
              trackVisibility: WidgetStateProperty.all(true),
              thickness: WidgetStateProperty.all(8),
              radius: const Radius.circular(8),
              thumbColor: WidgetStateProperty.all(
                Colors.indigo.withValues(alpha: 0.55),
              ),
            ),
          ),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const YnlendirmePolisi(),
        );
      },
    );
  }
// ==========================================================================
// ALT BÖLÜM 5.4 SONU
// ==========================================================================
}
// ============================================================================
// BÖLÜM 5 SONU
// ============================================================================

// ==========================================
// BÖLÜM 6: WEB & MOBİL ÇAKIŞMA POLİSİ (YENİ)
// ==========================================
class YnlendirmePolisi extends StatelessWidget {
  const YnlendirmePolisi({super.key});

  @override
  Widget build(BuildContext context) {
    final platform = defaultTargetPlatform;
    final isMobileWeb = kIsWeb &&
        (platform == TargetPlatform.iOS || platform == TargetPlatform.android);
    final inviteCode = roomCodeFromInvite(Uri.base, allowLocal: kDebugMode);
    if (kIsWeb && inviteCode != null) {
      if (isMobileWeb) {
        return RoomInviteLandingPage(
          isIOS: platform == TargetPlatform.iOS,
          roomCode: inviteCode,
          onContinueOnWeb: () {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute<void>(builder: (_) => const LoginPage()),
            );
          },
        );
      }
      return const LoginPage();
    }
    if (isMobileWeb) {
      final language = GameUiText.of(context).language;
      return Scaffold(
        backgroundColor: Colors.purple.shade900,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.phonelink_ring_rounded, color: Colors.greenAccent, size: 80),
                const SizedBox(height: 20),
                Text(
                  language.text('Uygulama açılıyor…', 'Opening the app…',
                    'Die App wird geöffnet …', 'Abriendo la aplicación…'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 15),
                Text(
                  language.text(
                    'Tarayıcıdaki oyun duraklatıldı. Açılan uygulamada devam et.',
                    'Play in the app that opened. The browser game is paused.',
                    'Spiele in der geöffneten App weiter. Das Browserspiel ist pausiert.',
                    'Continúa en la aplicación que se abrió. La partida del navegador está en pausa.',
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 15, height: 1.5),
                ),
                const SizedBox(height: 40),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.purple.shade900,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (context) => const LoginPage()),
                    );
                  },
                  child: Text(AppLocalizations.of(context)!.inviteContinueOnWeb, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                )
              ],
            ),
          ),
        ),
      );
    }

    return const LoginPage();
  }
}
// ============================================================================
// BÖLÜM 6 SONU
// ============================================================================
// DOSYA SONU
