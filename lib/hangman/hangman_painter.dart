// ==========================================
// BÖLÜM 1: KÜTÜPHANELER VE İÇE AKTARMALAR (IMPORTS)
// ==========================================
import 'dart:math' as math;
import 'package:flutter/material.dart';
// ============================================================================
// BÖLÜM 1 SONU
// ============================================================================

// ==========================================
// BÖLÜM 2: ADAM ASMACA ÖZEL ÇİZİM SINIFI (HANGMAN PAINTER)
// ==========================================
/// Fixed logical coordinates (240x190) prevent distortion on wide screens.
class HangmanPainter extends CustomPainter {
  final int mistakes;
  const HangmanPainter({required this.mistakes});

  @override
  void paint(Canvas canvas, Size size) {
    // ========================================================================
    // ALT BÖLÜM 2.1: EKRAN ÖLÇEKLENDİRME VE KOORDİNAT HİZALAMA
    // ========================================================================
    final scale = (size.width / 240).clamp(0.0, 10.0) <
        (size.height / 190).clamp(0.0, 10.0)
        ? size.width / 240
        : size.height / 190;

    canvas.save();
    canvas.translate(
      (size.width - 240 * scale) / 2,
      (size.height - 190 * scale) / 2,
    );
    canvas.scale(scale);
    // ========================================================================
    // ALT BÖLÜM 2.1 SONU
    // ========================================================================

    // ========================================================================
    // ALT BÖLÜM 2.2: ARKA PLAN HALESİ VE ZEMİN PLATFORMU
    // ========================================================================
    // Yumuşak arka plan ambient ışığı
    final ambientGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF8B5CF6).withValues(alpha: 0.14),
          const Color(0xFF8B5CF6).withValues(alpha: 0.0),
        ],
      ).createShader(
          Rect.fromCircle(center: const Offset(125, 98), radius: 85));
    canvas.drawCircle(const Offset(125, 98), 85, ambientGlow);

    // Zemin altı yumuşak gölge
    final platformShadow = Paint()
      ..color = const Color(0xFF4C1D95).withValues(alpha: 0.18)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(18, 174, 204, 14), const Radius.circular(7)),
      platformShadow,
    );

    // Ana zemin platformu
    final platform = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFF5EEFF), Color(0xFFD8C2FF)],
      ).createShader(const Rect.fromLTWH(16, 170, 208, 14));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(16, 170, 208, 14), const Radius.circular(7)),
      platform,
    );

    // Platform üst parlama ve alt kenar çizgisi
    canvas.drawLine(
      const Offset(24, 171.2),
      const Offset(216, 171.2),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.9)
        ..strokeWidth = 1.4,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(16, 170, 208, 14), const Radius.circular(7)),
      Paint()
        ..color = const Color(0xFFB39DDB).withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );
    // ========================================================================
    // ALT BÖLÜM 2.2 SONU
    // ========================================================================

    // ========================================================================
    // ALT BÖLÜM 2.3: DARAĞACI İSKELESİ, PERÇİNLER VE ÖRGÜLÜ HALAT
    // ========================================================================
    final woodShadow = Paint()
      ..color = const Color(0xFF4C1D95).withValues(alpha: 0.22)
      ..strokeWidth = 8.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final woodMain = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF9F7AEA), Color(0xFF6D28D9)],
      ).createShader(const Rect.fromLTWH(35, 15, 125, 160))
      ..strokeWidth = 7.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    // İskele gölgeleri
    canvas.drawLine(const Offset(42, 171.5), const Offset(126, 171.5), woodShadow);
    canvas.drawLine(const Offset(67.5, 170), const Offset(67.5, 19), woodShadow);
    canvas.drawLine(const Offset(67.5, 19), const Offset(153, 19), woodShadow);

    // Ana direkler ve köşe destek çıtası
    canvas.drawLine(const Offset(40, 170), const Offset(124, 170), woodMain);
    canvas.drawLine(const Offset(65, 170), const Offset(65, 17), woodMain);
    canvas.drawLine(const Offset(65, 17), const Offset(151, 17), woodMain);

    // Köşe destek çıtası
    canvas.drawLine(
      const Offset(65, 46),
      const Offset(94, 17),
      Paint()
        ..color = const Color(0xFF7C3AED)
        ..strokeWidth = 5.5
        ..strokeCap = StrokeCap.round,
    );

    // Direk içi parlama çizgileri
    final woodHighlight = Paint()
      ..color = const Color(0xFFD8B4FE).withValues(alpha: 0.85)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
        const Offset(63.2, 165), const Offset(63.2, 21), woodHighlight);
    canvas.drawLine(
        const Offset(69, 15.2), const Offset(147, 15.2), woodHighlight);

    // Metalik birleşim perçinleri
    final rivet = Paint()..color = const Color(0xFFEDE9FE);
    canvas.drawCircle(const Offset(65, 17), 1.6, rivet);
    canvas.drawCircle(const Offset(65, 46), 1.3, rivet);
    canvas.drawCircle(const Offset(94, 17), 1.3, rivet);
    canvas.drawCircle(const Offset(65, 170), 1.6, rivet);

    // Örgülü Halat ve Düğüm
    final ropeBase = Paint()
      ..color = const Color(0xFFD97706)
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(151, 17), const Offset(151, 36), ropeBase);

    // Halat boğum çizgileri
    final ropeWrap = Paint()
      ..color = const Color(0xFF92400E)
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    for (double y = 20; y <= 34; y += 3.5) {
      canvas.drawLine(Offset(149.2, y), Offset(152.8, y + 1.5), ropeWrap);
    }

    // Düğüm halkası
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(147.8, 31.5, 6.4, 6), const Radius.circular(3)),
      Paint()..color = const Color(0xFFB45309),
    );
    // ========================================================================
    // ALT BÖLÜM 2.3 SONU
    // ========================================================================

    // ========================================================================
    // ALT BÖLÜM 2.4: KARAKTER ÇİZİMİ (GİYİMLİ, EKLEMLİ VE MİMİKLİ)
    // ========================================================================
    const skinLight = Color(0xFFFFEDD5);
    const skinDark = Color(0xFFFED7AA);
    const outlineColor = Color(0xFF4C1D95);

    final limbOutline = Paint()
      ..color = outlineColor
      ..strokeWidth = 6.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    // 5. Hata: Sol Bacak ve Ayakkabı
    if (mistakes >= 5) {
      canvas.drawLine(
          const Offset(146, 120), const Offset(131, 152), limbOutline);
      canvas.drawLine(
        const Offset(146, 120),
        const Offset(131, 152),
        Paint()
          ..color = const Color(0xFF5B21B6)
          ..strokeWidth = 3.8
          ..strokeCap = StrokeCap.round,
      );
      // Sol Ayakkabı
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(121, 149, 13, 6.5), const Radius.circular(3.2)),
        Paint()..color = const Color(0xFF4C1D95),
      );
      canvas.drawLine(
        const Offset(122.5, 154.5),
        const Offset(132.5, 154.5),
        Paint()
          ..color = Colors.white
          ..strokeWidth = 1.3
          ..strokeCap = StrokeCap.round,
      );
    }

    // 6. Hata: Sağ Bacak ve Ayakkabı
    if (mistakes >= 6) {
      canvas.drawLine(
          const Offset(156, 120), const Offset(171, 152), limbOutline);
      canvas.drawLine(
        const Offset(156, 120),
        const Offset(171, 152),
        Paint()
          ..color = const Color(0xFF5B21B6)
          ..strokeWidth = 3.8
          ..strokeCap = StrokeCap.round,
      );
      // Sağ Ayakkabı
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(168, 149, 13, 6.5), const Radius.circular(3.2)),
        Paint()..color = const Color(0xFF4C1D95),
      );
      canvas.drawLine(
        const Offset(169.5, 154.5),
        const Offset(179.5, 154.5),
        Paint()
          ..color = Colors.white
          ..strokeWidth = 1.3
          ..strokeCap = StrokeCap.round,
      );
    }

    // 3. Hata: Sol Kol ve El
    if (mistakes >= 3) {
      final leftArmPath = Path()
        ..moveTo(143, 83)
        ..quadraticBezierTo(131, 95, 126, 108);
      canvas.drawPath(leftArmPath, limbOutline);
      canvas.drawPath(
        leftArmPath,
        Paint()
          ..color = const Color(0xFF8B5CF6)
          ..strokeWidth = 3.8
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
      // Sol El
      canvas.drawCircle(
          const Offset(125.5, 109), 2.8, Paint()..color = skinDark);
      canvas.drawCircle(
        const Offset(125.5, 109),
        2.8,
        Paint()
          ..color = outlineColor
          ..strokeWidth = 1.3
          ..style = PaintingStyle.stroke,
      );
    }

    // 4. Hata: Sağ Kol ve El
    if (mistakes >= 4) {
      final rightArmPath = Path()
        ..moveTo(159, 83)
        ..quadraticBezierTo(171, 95, 176, 108);
      canvas.drawPath(rightArmPath, limbOutline);
      canvas.drawPath(
        rightArmPath,
        Paint()
          ..color = const Color(0xFF8B5CF6)
          ..strokeWidth = 3.8
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
      // Sağ El
      canvas.drawCircle(
          const Offset(176.5, 109), 2.8, Paint()..color = skinDark);
      canvas.drawCircle(
        const Offset(176.5, 109),
        2.8,
        Paint()
          ..color = outlineColor
          ..strokeWidth = 1.3
          ..style = PaintingStyle.stroke,
      );
    }

    // 2. Hata: Gövde (Tişört Formu ve Yaka Detayı)
    if (mistakes >= 2) {
      final torsoRect = RRect.fromRectAndCorners(
        const Rect.fromLTWH(141, 78, 20, 44),
        topLeft: const Radius.circular(9),
        topRight: const Radius.circular(9),
        bottomLeft: const Radius.circular(6),
        bottomRight: const Radius.circular(6),
      );

      // Gövde gölgesi
      canvas.drawRRect(
        torsoRect.shift(const Offset(1.8, 2)),
        Paint()..color = outlineColor.withValues(alpha: 0.16),
      );

      // Tişört dolgusu
      canvas.drawRRect(
        torsoRect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
          ).createShader(const Rect.fromLTWH(141, 78, 20, 44)),
      );

      // Tişört dış çizgisi
      canvas.drawRRect(
        torsoRect,
        Paint()
          ..color = outlineColor
          ..strokeWidth = 2.2
          ..style = PaintingStyle.stroke,
      );

      // Yaka detayı
      canvas.drawArc(
        const Rect.fromLTWH(146, 76, 10, 6),
        0,
        math.pi,
        false,
        Paint()
          ..color = const Color(0xFFEDE9FE)
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
    }

    // 1. Hata: Kafa, Saç Tutamı, Yanaklar ve Dinamik Yüz İfadesi
    if (mistakes >= 1) {
      // Kafa gölgesi
      canvas.drawCircle(
        const Offset(152.5, 58.5),
        19.5,
        Paint()..color = outlineColor.withValues(alpha: 0.16),
      );

      // Kafa ten dolgusu
      canvas.drawCircle(
        const Offset(151, 57),
        19.5,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.35, -0.35),
            colors: [skinLight, skinDark],
          ).createShader(
              Rect.fromCircle(center: const Offset(151, 57), radius: 19.5)),
      );

      // Kafa dış konturu
      canvas.drawCircle(
        const Offset(151, 57),
        19.5,
        Paint()
          ..color = outlineColor
          ..strokeWidth = 2.4
          ..style = PaintingStyle.stroke,
      );

      // Üst saç tutamı
      final hairPath = Path()
        ..moveTo(145, 38)
        ..quadraticBezierTo(150, 31, 156, 37)
        ..quadraticBezierTo(159, 32, 162, 39);
      canvas.drawPath(
        hairPath,
        Paint()
          ..color = outlineColor
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );

      // Yanak allıkları
      final blush = Paint()
        ..color = const Color(0xFFF43F5E).withValues(alpha: 0.28);
      canvas.drawOval(const Rect.fromLTWH(137, 58, 5.5, 3.2), blush);
      canvas.drawOval(const Rect.fromLTWH(159.5, 58, 5.5, 3.2), blush);

      final faceStroke = Paint()
        ..color = outlineColor
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;

      if (mistakes >= 6) {
        // 6 Hata (Oyun Bitti): X gözler, çatık kaşlar ve şaşkın/üzgün ağız
        canvas.drawLine(
            const Offset(141, 48.5), const Offset(146.5, 50.5), faceStroke);
        canvas.drawLine(
            const Offset(161, 48.5), const Offset(155.5, 50.5), faceStroke);

        canvas.drawLine(
            const Offset(141.5, 52), const Offset(146.5, 57), faceStroke);
        canvas.drawLine(
            const Offset(146.5, 52), const Offset(141.5, 57), faceStroke);

        canvas.drawLine(
            const Offset(155.5, 52), const Offset(160.5, 57), faceStroke);
        canvas.drawLine(
            const Offset(160.5, 52), const Offset(155.5, 57), faceStroke);

        canvas.drawArc(
          const Rect.fromLTWH(145, 62.5, 12, 6.5),
          math.pi + 0.2,
          math.pi - 0.4,
          false,
          faceStroke,
        );
      } else {
        // Canlı gözler + beyaz parlama noktası
        final eyeFill = Paint()..color = outlineColor;
        canvas.drawCircle(const Offset(144, 54.5), 2.3, eyeFill);
        canvas.drawCircle(const Offset(158, 54.5), 2.3, eyeFill);

        final eyeSparkle = Paint()..color = Colors.white;
        canvas.drawCircle(const Offset(143.2, 53.7), 0.8, eyeSparkle);
        canvas.drawCircle(const Offset(157.2, 53.7), 0.8, eyeSparkle);

        if (mistakes <= 3) {
          // 1-3 Hata: Rahat kaşlar ve gülümseme
          canvas.drawArc(
            const Rect.fromLTWH(144.5, 58, 13, 7.5),
            0.2,
            2.74,
            false,
            faceStroke,
          );
        } else {
          // 4-5 Hata: Endişeli kaşlar, düz ağız ve ter damlası
          canvas.drawLine(
              const Offset(141, 50.5), const Offset(146.5, 49), faceStroke);
          canvas.drawLine(
              const Offset(161, 50.5), const Offset(155.5, 49), faceStroke);
          canvas.drawLine(
              const Offset(145.5, 63.5), const Offset(156.5, 63.5), faceStroke);

          // Alında mavi ter damlası
          final sweat = Paint()..color = const Color(0xFF38BDF8);
          canvas.drawCircle(const Offset(165.5, 48.5), 1.8, sweat);
          final sweatTip = Path()
            ..moveTo(163.8, 48)
            ..lineTo(165.5, 44.5)
            ..lineTo(167.2, 48)
            ..close();
          canvas.drawPath(sweatTip, sweat);
        }
      }
    }

    canvas.restore();
    // ========================================================================
    // ALT BÖLÜM 2.4 SONU
    // ========================================================================
  }

  // ==========================================================================
  // ALT BÖLÜM 2.5: YENİDEN ÇİZİM KONTROLÜ (SHOULD REPAINT)
  // ==========================================================================
  @override
  bool shouldRepaint(covariant HangmanPainter oldDelegate) =>
      oldDelegate.mistakes != mistakes;
// ==========================================================================
// ALT BÖLÜM 2.5 SONU
// ==========================================================================
}
// ============================================================================
// BÖLÜM 2 SONU
// ============================================================================
// DOSYA SONU