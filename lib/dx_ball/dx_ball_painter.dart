import 'dart:math';

import 'package:flutter/material.dart';

import 'dx_ball_engine.dart';

/// High-contrast neon space CustomPainter for Tuğla Kırıcı (DX-Ball).
class DxBallPainter extends CustomPainter {
  DxBallPainter({
    required this.engine,
    required this.elapsedSeconds,
  });

  final DxBallEngine engine;
  final double elapsedSeconds;

  static final List<({double x, double y, double r, double phase})> _stars = () {
    final rng = Random(2026);
    return List.generate(48, (_) {
      return (
        x: rng.nextDouble(),
        y: rng.nextDouble() * DxBallEngine.worldHeight,
        r: 0.6 + rng.nextDouble() * 1.4,
        phase: rng.nextDouble() * pi * 2,
      );
    });
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final scaleX = size.width / DxBallEngine.worldWidth;
    final scaleY = size.height / DxBallEngine.worldHeight;
    final scale = min(scaleX, scaleY);

    canvas.save();

    // Screen-shake offset on bomb explosions
    if (engine.shakeTimer > 0) {
      final decay = (engine.shakeTimer / 0.14).clamp(0.0, 1.0);
      final amp = engine.shakeIntensity * decay;
      final dx = sin(engine.shakeTimer * 180) * amp;
      final dy = cos(engine.shakeTimer * 220) * amp * 0.7;
      canvas.translate(dx, dy);
    }

    _drawSpaceBackdrop(canvas, size, scaleX, scaleY);
    _drawBricks(canvas, scaleX, scaleY);
    _drawLasers(canvas, scaleX, scaleY);
    _drawPowerUps(canvas, scaleX, scaleY);
    _drawPaddle(canvas, scaleX, scaleY);
    _drawBalls(canvas, scaleX, scaleY, scale);
    _drawParticles(canvas, scaleX, scaleY, scale);

    canvas.restore();
  }

  void _drawSpaceBackdrop(
      Canvas canvas, Size size, double scaleX, double scaleY) {
    final rect = Offset.zero & size;
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF060A1B),
          Color(0xFF0D1430),
          Color(0xFF070C1F),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    // Subtle deep-space grid lines
    final gridPaint = Paint()
      ..color = const Color(0xFF38BDF8).withValues(alpha: 0.045)
      ..strokeWidth = 1;
    const gridSteps = 10;
    for (var i = 1; i < gridSteps; i++) {
      final gx = size.width * (i / gridSteps);
      canvas.drawLine(Offset(gx, 0), Offset(gx, size.height), gridPaint);
    }
    const rowSteps = 14;
    for (var j = 1; j < rowSteps; j++) {
      final gy = size.height * (j / rowSteps);
      canvas.drawLine(Offset(0, gy), Offset(size.width, gy), gridPaint);
    }

    // Twinkling stars
    final starPaint = Paint();
    for (final s in _stars) {
      final twinkle = 0.35 + 0.55 * (0.5 + 0.5 * sin(elapsedSeconds * 2.2 + s.phase));
      starPaint.color = const Color(0xFFE2E8F0).withValues(alpha: twinkle);
      canvas.drawCircle(
        Offset(s.x * scaleX, s.y * scaleY),
        s.r,
        starPaint,
      );
    }

    // Neon arena frame
    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = const Color(0xFF38BDF8).withValues(alpha: 0.35);
    canvas.drawRect(rect.deflate(1), borderPaint);
  }

  void _drawBricks(Canvas canvas, double scaleX, double scaleY) {
    for (final brick in engine.bricks) {
      if (!brick.alive) continue;

      final rect = Rect.fromLTWH(
        brick.left * scaleX,
        brick.top * scaleY,
        brick.width * scaleX,
        brick.height * scaleY,
      );
      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(5));

      // Soft outer glow
      final glowPaint = Paint()
        ..color = brick.color.withValues(alpha: brick.explosive ? 0.42 : 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
      canvas.drawRRect(rrect, glowPaint);

      // Beveled gradient body
      final bodyPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(brick.color, Colors.white, 0.25)!,
            brick.color,
            Color.lerp(brick.color, Colors.black, 0.32)!,
          ],
        ).createShader(rect);
      canvas.drawRRect(rrect, bodyPaint);

      // Top glossy highlight bar
      final glossRect = Rect.fromLTWH(
        rect.left + 2.5,
        rect.top + 2,
        max(0, rect.width - 5),
        max(2, rect.height * 0.26),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(glossRect, const Radius.circular(2.5)),
        Paint()..color = Colors.white.withValues(alpha: 0.28),
      );

      // Border stroke
      canvas.drawRRect(
        rrect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..color = Colors.white.withValues(alpha: 0.32),
      );

      if (brick.indestructible) {
        // Metallic titanium rivets in the 4 corners
        final rivetPaint = Paint()..color = const Color(0xFFCBD5E1);
        final inset = min(rect.width, rect.height) * 0.22;
        for (final pt in [
          Offset(rect.left + inset, rect.top + inset),
          Offset(rect.right - inset, rect.top + inset),
          Offset(rect.left + inset, rect.bottom - inset),
          Offset(rect.right - inset, rect.bottom - inset),
        ]) {
          canvas.drawCircle(pt, 1.8, rivetPaint);
        }
      } else if (brick.explosive) {
        // Pulsing bomb core
        final pulse = 0.65 + 0.35 * sin(elapsedSeconds * 9);
        final cx = rect.center.dx;
        final cy = rect.center.dy;
        final r = min(rect.width, rect.height) * 0.28;
        canvas.drawCircle(
          Offset(cx, cy),
          r * 1.35,
          Paint()..color = const Color(0xFFFFD166).withValues(alpha: 0.35 * pulse),
        );
        canvas.drawCircle(
          Offset(cx, cy),
          r,
          Paint()..color = const Color(0xFFFFF3B0).withValues(alpha: 0.9),
        );
        final crossPaint = Paint()
          ..color = const Color(0xFFFF2E63)
          ..strokeWidth = 1.6;
        canvas.drawLine(Offset(cx - r * 0.55, cy), Offset(cx + r * 0.55, cy), crossPaint);
        canvas.drawLine(Offset(cx, cy - r * 0.55), Offset(cx, cy + r * 0.55), crossPaint);
      } else if (brick.maxHp > 1) {
        // Armored badge & cracks when damaged
        if (brick.hp < brick.maxHp) {
          final crackPaint = Paint()
            ..color = const Color(0xFF0F172A).withValues(alpha: 0.78)
            ..strokeWidth = 1.6
            ..style = PaintingStyle.stroke;
          final path = Path()
            ..moveTo(rect.left + rect.width * 0.22, rect.top + 1)
            ..lineTo(rect.left + rect.width * 0.44, rect.center.dy)
            ..lineTo(rect.left + rect.width * 0.36, rect.bottom - 1);
          if (brick.maxHp - brick.hp >= 2) {
            path
              ..moveTo(rect.right - rect.width * 0.24, rect.top + 1)
              ..lineTo(rect.right - rect.width * 0.40, rect.center.dy + 2)
              ..lineTo(rect.right - rect.width * 0.28, rect.bottom - 1);
          }
          canvas.drawPath(path, crackPaint);
        } else {
          // Intact armor inner frame
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect.deflate(3), const Radius.circular(3)),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.1
              ..color = Colors.white.withValues(alpha: 0.45),
          );
        }
      }
    }
  }

  void _drawPaddle(Canvas canvas, double scaleX, double scaleY) {
    final left = (engine.paddleX - engine.paddleWidth / 2) * scaleX;
    final top = (DxBallEngine.paddleY - DxBallEngine.paddleHeight / 2) * scaleY;
    final width = engine.paddleWidth * scaleX;
    final height = DxBallEngine.paddleHeight * scaleY;
    final rect = Rect.fromLTWH(left, top, width, height);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(height / 2));

    final Color accent;
    if (engine.hasLaser) {
      accent = const Color(0xFFF43F5E);
    } else if (engine.isWide) {
      accent = const Color(0xFF22E58B);
    } else if (engine.isNarrow) {
      accent = const Color(0xFFF59E0B);
    } else {
      accent = const Color(0xFF38BDF8);
    }

    // Neon underglow
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = accent.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );

    // Metallic body gradient
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white,
            accent,
            Color.lerp(accent, const Color(0xFF0F172A), 0.55)!,
          ],
        ).createShader(rect),
    );

    // Chrome end-caps
    final capW = min(width * 0.16, height * 1.15);
    final capPaint = Paint()..color = const Color(0xFFE2E8F0);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left, top, capW, height),
        Radius.circular(height / 2),
      ),
      capPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left + width - capW, top, capW, height),
        Radius.circular(height / 2),
      ),
      capPaint,
    );

    // Twin laser cannons when Laser power-up is active
    if (engine.hasLaser) {
      final turretPaint = Paint()..color = const Color(0xFFFF2E63);
      final turretH = height * 0.72;
      final turretW = max(4.0, height * 0.34);
      final inset = capW * 0.55;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left + inset - turretW / 2, top - turretH * 0.7, turretW, turretH),
          const Radius.circular(2),
        ),
        turretPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
              left + width - inset - turretW / 2, top - turretH * 0.7, turretW, turretH),
          const Radius.circular(2),
        ),
        turretPaint,
      );
    }
  }

  void _drawBalls(
      Canvas canvas, double scaleX, double scaleY, double scale) {
    final fire = engine.hasFireball;
    for (final ball in engine.balls) {
      final r = ball.radius * scale;

      // Motion comet trail
      for (var i = 0; i < ball.trail.length; i++) {
        final t = (i + 1) / (ball.trail.length + 1);
        final pt = ball.trail[i];
        final trailColor = fire
            ? Color.lerp(const Color(0xFFFF3B30), const Color(0xFFFFD166), t)!
            : const Color(0xFF38BDF8);
        canvas.drawCircle(
          Offset(pt.dx * scaleX, pt.dy * scaleY),
          r * (0.45 + 0.45 * t),
          Paint()..color = trailColor.withValues(alpha: t * (fire ? 0.55 : 0.28)),
        );
      }

      final center = Offset(ball.x * scaleX, ball.y * scaleY);

      // Outer glow
      canvas.drawCircle(
        center,
        r * (fire ? 1.8 : 1.5),
        Paint()
          ..color = (fire ? const Color(0xFFFF6B00) : const Color(0xFF38BDF8))
              .withValues(alpha: fire ? 0.55 : 0.38)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );

      // Ball sphere
      final ballRect = Rect.fromCircle(center: center, radius: r);
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.35),
            colors: fire
                ? const [Color(0xFFFFFFCC), Color(0xFFFFB703), Color(0xFFFF3B30)]
                : const [Colors.white, Color(0xFFE0F2FE), Color(0xFF38BDF8)],
          ).createShader(ballRect),
      );
    }
  }

  void _drawPowerUps(Canvas canvas, double scaleX, double scaleY) {
    for (final cap in engine.powerUps) {
      final w = DxPowerUp.width * scaleX;
      final h = DxPowerUp.height * scaleY;
      final rect = Rect.fromCenter(
        center: Offset(cap.x * scaleX, cap.y * scaleY),
        width: w,
        height: h,
      );
      final rrect = RRect.fromRectAndRadius(rect, Radius.circular(h / 2));

      final (color, label) = switch (cap.type) {
        DxPowerUpType.widePaddle => (const Color(0xFF22E58B), '↔'),
        DxPowerUpType.narrowPaddle => (const Color(0xFFF59E0B), '»«'),
        DxPowerUpType.multiBall => (const Color(0xFF38BDF8), '×3'),
        DxPowerUpType.fireball => (const Color(0xFFFF5722), 'FIRE'),
        DxPowerUpType.laser => (const Color(0xFFEC4899), 'LSR'),
      };

      canvas.drawRRect(
        rrect,
        Paint()
          ..color = color.withValues(alpha: 0.42)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      canvas.drawRRect(
        rrect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(color, Colors.white, 0.25)!,
              color,
              Color.lerp(color, Colors.black, 0.3)!,
            ],
          ).createShader(rect),
      );
      canvas.drawRRect(
        rrect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = Colors.white.withValues(alpha: 0.85),
      );

      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: Colors.white,
            fontSize: max(9.5, h * 0.56),
            fontWeight: FontWeight.w900,
            letterSpacing: 0.4,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(rect.center.dx - tp.width / 2, rect.center.dy - tp.height / 2),
      );
    }
  }

  void _drawLasers(Canvas canvas, double scaleX, double scaleY) {
    final glowPaint = Paint()
      ..color = const Color(0xFFFF2E63).withValues(alpha: 0.65)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    final corePaint = Paint()..color = const Color(0xFFFFF1F2);

    for (final bolt in engine.lasers) {
      final w = max(3.0, DxLaserBolt.width * scaleX);
      final h = DxLaserBolt.height * scaleY;
      final rect = Rect.fromLTWH(
        bolt.x * scaleX - w / 2,
        bolt.y * scaleY,
        w,
        h,
      );
      final rrect = RRect.fromRectAndRadius(rect, Radius.circular(w / 2));
      canvas.drawRRect(rrect, glowPaint);
      canvas.drawRRect(rrect, corePaint);
    }
  }

  void _drawParticles(
      Canvas canvas, double scaleX, double scaleY, double scale) {
    final paint = Paint();
    for (final p in engine.particles) {
      final sz = max(2.5, p.size * scale);
      paint.color = p.color.withValues(alpha: p.opacity);
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(p.x * scaleX, p.y * scaleY),
          width: sz,
          height: sz,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant DxBallPainter oldDelegate) => true;
}
