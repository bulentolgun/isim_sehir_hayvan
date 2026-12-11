// ============================================================================
// BÖLÜM 1: KÜTÜPHANELER VE BAĞLANTI DİNLEME SERVİSİ
// ============================================================================
import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';

import 'services/room_invites.dart';

class DeepLinkService {
  static final AppLinks _appLinks = AppLinks();
  static StreamSubscription<Uri>? _linkSubscription;
  static String? _sonKod;
  static DateTime? _sonIslemZamani;

  // ========================================================================
  // ALT BÖLÜM 1.1: UYGULAMA KAPALIYKEN VE AÇIKKEN LİNK DİNLEME
  // ========================================================================
  static void initDeepLinks(void Function(String odaKodu) onOdaKoduAlindi) {
    // Tekrarlı init çağrılarında eski dinleyiciyi kapat.
    _linkSubscription?.cancel();
    _linkSubscription = null;

    if (kIsWeb) {
      _odaKoduAyristir(Uri.base, onOdaKoduAlindi);
      return;
    }

    _appLinks.getInitialLink().then((uri) {
      if (uri != null) {
        _odaKoduAyristir(uri, onOdaKoduAlindi);
      }
    }).catchError((Object e) {
      debugPrint('İlk bağlantı alınamadı: $e');
    });

    _linkSubscription = _appLinks.uriLinkStream.listen(
          (uri) => _odaKoduAyristir(uri, onOdaKoduAlindi),
      onError: (Object e) => debugPrint('Bağlantı dinleme hatası: $e'),
    );
  }
  // ========================================================================
  // ALT BÖLÜM 1.1 SONU
  // ========================================================================

  // ========================================================================
  // ALT BÖLÜM 1.2: DİNLEYİCİYİ KAPATMA
  // ========================================================================
  static Future<void> dispose() async {
    await _linkSubscription?.cancel();
    _linkSubscription = null;
    _sonKod = null;
    _sonIslemZamani = null;
  }
  // ========================================================================
  // ALT BÖLÜM 1.2 SONU
  // ========================================================================
  // ============================================================================
  // BÖLÜM 1 SONU
  // ============================================================================

  // ============================================================================
  // BÖLÜM 2: LİNK AYRIŞTIRMA VE ODA KODU DOĞRULAMA
  // ============================================================================
  // ========================================================================
  // ALT BÖLÜM 2.1: URL PARAMETRESİNDEN ODA KODUNU OKUMA
  // ========================================================================
  static void _odaKoduAyristir(
      Uri uri,
      void Function(String odaKodu) onOdaKoduAlindi,
      ) {
    final code = roomCodeFromInvite(uri, allowLocal: kDebugMode);
    if (code == null) return;

    // Aynı linkin ilk açılış ve stream üzerinden iki kez gelmesini önle.
    final now = DateTime.now();
    if (_sonKod == code &&
        _sonIslemZamani != null &&
        now.difference(_sonIslemZamani!) < const Duration(seconds: 3)) {
      debugPrint('ℹ️ Tekrarlanan davet bağlantısı atlandı: $code');
      return;
    }

    _sonKod = code;
    _sonIslemZamani = now;
    debugPrint('✅ Oda kodu yakalandı: $code');
    onOdaKoduAlindi(code);
  }
// ========================================================================
// ALT BÖLÜM 2.1 SONU
// ========================================================================
// ============================================================================
// BÖLÜM 2 SONU
// ============================================================================
}
// ============================================================================
// DOSYA SONU
// ============================================================================
