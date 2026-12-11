import 'dart:math';

import 'package:flutter/material.dart';

import 'dx_ball_levels.dart';

enum DxPowerUpType {
  widePaddle,
  narrowPaddle,
  multiBall,
  fireball,
  laser,
}

enum DxSoundEvent {
  paddle,
  wall,
  brick,
  armor,
  explode,
  powerUp,
  laser,
  loseLife,
  win,
  gameOver,
}

enum DxGameStatus { ready, playing, paused, levelCleared, gameOver }

class DxBrick {
  DxBrick({
    required this.row,
    required this.col,
    required this.type,
    required this.hp,
    required this.maxHp,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    required this.color,
  });

  final int row;
  final int col;
  final int type;
  int hp;
  final int maxHp;
  final double left;
  final double top;
  final double width;
  final double height;
  final Color color;

  bool get indestructible => type == 5;
  bool get explosive => type == 4;
  bool get alive => hp > 0 || indestructible;
  double get right => left + width;
  double get bottom => top + height;
  double get centerX => left + width / 2;
  double get centerY => top + height / 2;
}

class DxBall {
  DxBall({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    this.radius = DxBallEngine.ballRadius,
  });

  double x;
  double y;
  double vx;
  double vy;
  final double radius;
  final List<Offset> trail = [];

  double get speed => sqrt(vx * vx + vy * vy);
}

class DxPowerUp {
  DxPowerUp({
    required this.x,
    required this.y,
    required this.type,
    this.vy = 0.36,
  });

  double x;
  double y;
  final DxPowerUpType type;
  final double vy;

  static const double width = 0.13;
  static const double height = 0.046;
}

class DxLaserBolt {
  DxLaserBolt({required this.x, required this.y, this.vy = -1.65});

  final double x;
  double y;
  final double vy;

  static const double width = 0.012;
  static const double height = 0.045;
}

class DxParticle {
  DxParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.color,
    required this.life,
    required this.maxLife,
  });

  double x;
  double y;
  double vx;
  double vy;
  final double size;
  final Color color;
  double life;
  final double maxLife;

  double get opacity => (life / maxLife).clamp(0.0, 1.0);
}

/// Pure normalized-space DX-Ball / Arkanoid game engine.
/// World width = 1.0, world height = 1.4.
class DxBallEngine {
  DxBallEngine({
    int levelIndex = 0,
    Random? random,
  }) : _rng = random ?? Random() {
    loadLevel(levelIndex, resetRunScore: true);
  }

  static const double worldWidth = 1.0;
  static const double worldHeight = 1.4;
  static const double ballRadius = 0.019;
  static const double paddleY = 1.29;
  static const double paddleHeight = 0.030;
  static const double basePaddleWidth = 0.22;
  static const double widePaddleWidth = 0.33;
  static const double narrowPaddleWidth = 0.14;
  static const int maxBalls = 9;
  static const int initialLives = 3;

  static const double _gridMarginX = 0.03;
  static const double _gridTop = 0.08;
  static const double _brickGap = 0.010;
  static const double _brickHeight = 0.048;

  static const List<Color> _rowColors = [
    Color(0xFFFF3B6B), // Neon Coral
    Color(0xFFFF7A2F), // Solar Orange
    Color(0xFFFFC933), // Gold Yellow
    Color(0xFF22E58B), // Mint Emerald
    Color(0xFF00D4FF), // Electric Cyan
    Color(0xFF6366F1), // Neon Indigo
    Color(0xFFA855F7), // Plasma Purple
    Color(0xFFEC4899), // Hot Magenta
  ];

  final Random _rng;

  int levelIndex = 0;
  DxGameStatus status = DxGameStatus.ready;
  int lives = initialLives;
  int score = 0;
  int levelScore = 0;
  int combo = 0;

  double paddleX = 0.5;
  double paddleWidth = basePaddleWidth;
  double _baseSpeed = 0.78;

  double wideTimer = 0;
  double narrowTimer = 0;
  double fireballTimer = 0;
  double laserTimer = 0;
  double _laserCooldown = 0;

  double shakeTimer = 0;
  double shakeIntensity = 0;

  final List<DxBrick> bricks = [];
  final List<DxBall> balls = [];
  final List<DxPowerUp> powerUps = [];
  final List<DxLaserBolt> lasers = [];
  final List<DxParticle> particles = [];
  final List<DxSoundEvent> pendingSounds = [];

  String? lastPowerUpBanner;
  DxPowerUpType? lastPowerUpType;
  double powerUpBannerTimer = 0;

  DxBallLevel get currentLevel => DxBallLevels.all[levelIndex];
  bool get hasFireball => fireballTimer > 0;
  bool get hasLaser => laserTimer > 0;
  bool get isWide => wideTimer > 0;
  bool get isNarrow => narrowTimer > 0;
  int get remainingBricks =>
      bricks.where((b) => !b.indestructible && b.hp > 0).length;

  int get earnedStars {
    if (status != DxGameStatus.levelCleared) return 0;
    if (lives >= 3) return 3;
    if (lives == 2) return 2;
    return 1;
  }

  void loadLevel(int index, {bool resetRunScore = false}) {
    levelIndex = index.clamp(0, DxBallLevels.all.length - 1);
    final level = currentLevel;
    _baseSpeed = level.baseSpeed;
    if (resetRunScore) {
      score = 0;
    }
    levelScore = 0;
    lives = initialLives;
    combo = 0;
    paddleX = 0.5;
    paddleWidth = basePaddleWidth;
    wideTimer = 0;
    narrowTimer = 0;
    fireballTimer = 0;
    laserTimer = 0;
    _laserCooldown = 0;
    shakeTimer = 0;
    shakeIntensity = 0;
    powerUpBannerTimer = 0;
    lastPowerUpType = null;

    bricks.clear();
    powerUps.clear();
    lasers.clear();
    particles.clear();
    pendingSounds.clear();

    const usableW = worldWidth - _gridMarginX * 2;
    const brickW =
        (usableW - _brickGap * (DxBallLevels.columns - 1)) / DxBallLevels.columns;

    for (var r = 0; r < level.grid.length; r++) {
      final row = level.grid[r];
      for (var c = 0; c < row.length && c < DxBallLevels.columns; c++) {
        final type = row[c];
        if (type == 0) continue;
        final hp = switch (type) {
          2 => 2,
          3 => 3,
          5 => 9999,
          _ => 1,
        };
        final color = switch (type) {
          2 => const Color(0xFF38BDF8),
          3 => const Color(0xFFF59E0B),
          4 => const Color(0xFFFF2E63),
          5 => const Color(0xFF64748B),
          _ => _rowColors[r % _rowColors.length],
        };
        bricks.add(DxBrick(
          row: r,
          col: c,
          type: type,
          hp: hp,
          maxHp: hp,
          left: _gridMarginX + c * (brickW + _brickGap),
          top: _gridTop + r * (_brickHeight + _brickGap),
          width: brickW,
          height: _brickHeight,
          color: color,
        ));
      }
    }

    _spawnReadyBall();
    status = DxGameStatus.ready;
  }

  void _spawnReadyBall() {
    balls
      ..clear()
      ..add(DxBall(
        x: paddleX,
        y: paddleY - paddleHeight / 2 - ballRadius - 0.002,
        vx: 0,
        vy: 0,
      ));
  }

  void launchBall() {
    if (status != DxGameStatus.ready || balls.isEmpty) return;
    final angle = (_rng.nextDouble() * 0.56 - 0.28); // subtle launch angle
    balls.first.vx = sin(angle) * _baseSpeed;
    balls.first.vy = -cos(angle) * _baseSpeed;
    status = DxGameStatus.playing;
    pendingSounds.add(DxSoundEvent.paddle);
  }

  void movePaddleBy(double deltaX) {
    if (status == DxGameStatus.paused ||
        status == DxGameStatus.levelCleared ||
        status == DxGameStatus.gameOver) {
      return;
    }
    setPaddleX(paddleX + deltaX);
  }

  void setPaddleX(double targetX) {
    final half = paddleWidth / 2;
    paddleX = targetX.clamp(half + 0.01, worldWidth - half - 0.01);
    if (status == DxGameStatus.ready && balls.isNotEmpty) {
      balls.first.x = paddleX;
      balls.first.y = paddleY - paddleHeight / 2 - ballRadius - 0.002;
    }
  }

  void togglePause() {
    if (status == DxGameStatus.playing) {
      status = DxGameStatus.paused;
    } else if (status == DxGameStatus.paused) {
      status = DxGameStatus.playing;
    }
  }

  List<DxSoundEvent> drainSounds() {
    if (pendingSounds.isEmpty) return const [];
    final out = List<DxSoundEvent>.from(pendingSounds);
    pendingSounds.clear();
    return out;
  }

  void step(double dt) {
    final clampedDt = dt.clamp(0.0, 0.04);
    if (clampedDt <= 0) return;

    // Keep particles & shake animating even briefly after win/loss.
    _updateParticles(clampedDt);
    if (shakeTimer > 0) {
      shakeTimer = max(0, shakeTimer - clampedDt);
    }
    if (powerUpBannerTimer > 0) {
      powerUpBannerTimer = max(0, powerUpBannerTimer - clampedDt);
    }

    if (status != DxGameStatus.playing) return;

    _updateTimers(clampedDt);
    _updateLasers(clampedDt);
    _updatePowerUps(clampedDt);

    // Sub-step ball motion so high speeds never tunnel through bricks.
    const int subSteps = 3;
    final subDt = clampedDt / subSteps;
    for (var s = 0; s < subSteps; s++) {
      _stepBalls(subDt);
      if (status != DxGameStatus.playing) break;
    }

    if (status == DxGameStatus.playing && remainingBricks == 0) {
      final livesBonus = lives * 150;
      score += livesBonus;
      levelScore += livesBonus;
      status = DxGameStatus.levelCleared;
      pendingSounds.add(DxSoundEvent.win);
    }
  }

  void _updateTimers(double dt) {
    if (wideTimer > 0) {
      wideTimer = max(0, wideTimer - dt);
      if (wideTimer == 0 && narrowTimer == 0) {
        paddleWidth = basePaddleWidth;
        setPaddleX(paddleX);
      }
    }
    if (narrowTimer > 0) {
      narrowTimer = max(0, narrowTimer - dt);
      if (narrowTimer == 0 && wideTimer == 0) {
        paddleWidth = basePaddleWidth;
        setPaddleX(paddleX);
      }
    }
    if (fireballTimer > 0) {
      fireballTimer = max(0, fireballTimer - dt);
    }
    if (laserTimer > 0) {
      laserTimer = max(0, laserTimer - dt);
      _laserCooldown -= dt;
      if (_laserCooldown <= 0 && laserTimer > 0) {
        _laserCooldown = 0.36;
        final half = paddleWidth / 2 - 0.015;
        lasers.add(DxLaserBolt(
            x: paddleX - half, y: paddleY - paddleHeight / 2 - 0.01));
        lasers.add(DxLaserBolt(
            x: paddleX + half, y: paddleY - paddleHeight / 2 - 0.01));
        pendingSounds.add(DxSoundEvent.laser);
      }
    }
  }

  void _stepBalls(double dt) {
    final lostBalls = <DxBall>[];

    for (final ball in balls) {
      ball.x += ball.vx * dt;
      ball.y += ball.vy * dt;

      // Record subtle motion trail
      ball.trail.add(Offset(ball.x, ball.y));
      if (ball.trail.length > (hasFireball ? 12 : 6)) {
        ball.trail.removeAt(0);
      }

      // Left & right walls
      if (ball.x - ball.radius < 0) {
        ball.x = ball.radius;
        ball.vx = ball.vx.abs();
        pendingSounds.add(DxSoundEvent.wall);
      } else if (ball.x + ball.radius > worldWidth) {
        ball.x = worldWidth - ball.radius;
        ball.vx = -ball.vx.abs();
        pendingSounds.add(DxSoundEvent.wall);
      }

      // Ceiling
      if (ball.y - ball.radius < 0) {
        ball.y = ball.radius;
        ball.vy = ball.vy.abs();
        pendingSounds.add(DxSoundEvent.wall);
      }

      // Paddle collision (DX-Ball angle control based on hit offset!)
      const paddleTop = paddleY - paddleHeight / 2;
      const paddleBottom = paddleY + paddleHeight / 2;
      final paddleLeft = paddleX - paddleWidth / 2;
      final paddleRight = paddleX + paddleWidth / 2;

      if (ball.vy > 0 &&
          ball.y + ball.radius >= paddleTop &&
          ball.y - ball.radius <= paddleBottom &&
          ball.x + ball.radius >= paddleLeft &&
          ball.x - ball.radius <= paddleRight) {
        bounceOffPaddle(ball);
      }

      // Brick collisions
      for (final brick in bricks) {
        if (!brick.alive) continue;
        final closestX = ball.x.clamp(brick.left, brick.right);
        final closestY = ball.y.clamp(brick.top, brick.bottom);
        final dx = ball.x - closestX;
        final dy = ball.y - closestY;
        if (dx * dx + dy * dy <= ball.radius * ball.radius) {
          final shouldBounce = !hasFireball || brick.indestructible;
          if (shouldBounce) {
            final overlapLeft = (ball.x + ball.radius) - brick.left;
            final overlapRight = brick.right - (ball.x - ball.radius);
            final overlapTop = (ball.y + ball.radius) - brick.top;
            final overlapBottom = brick.bottom - (ball.y - ball.radius);
            final minX = min(overlapLeft, overlapRight);
            final minY = min(overlapTop, overlapBottom);
            if (minX < minY) {
              if (overlapLeft < overlapRight) {
                ball.vx = -ball.vx.abs();
                ball.x = brick.left - ball.radius - 0.0005;
              } else {
                ball.vx = ball.vx.abs();
                ball.x = brick.right + ball.radius + 0.0005;
              }
            } else {
              if (overlapTop < overlapBottom) {
                ball.vy = -ball.vy.abs();
                ball.y = brick.top - ball.radius - 0.0005;
              } else {
                ball.vy = ball.vy.abs();
                ball.y = brick.bottom + ball.radius + 0.0005;
              }
            }
            _enforceMinimumVerticalSpeed(ball);
          }

          _hitBrick(brick, instantKill: hasFireball);
          if (shouldBounce) break;
        }
      }

      // Fell below bottom edge
      if (ball.y - ball.radius > worldHeight + 0.03) {
        lostBalls.add(ball);
      }
    }

    if (lostBalls.isNotEmpty) {
      balls.removeWhere(lostBalls.contains);
      if (balls.isEmpty) {
        lives--;
        combo = 0;
        wideTimer = 0;
        narrowTimer = 0;
        fireballTimer = 0;
        laserTimer = 0;
        paddleWidth = basePaddleWidth;
        setPaddleX(paddleX);

        if (lives <= 0) {
          status = DxGameStatus.gameOver;
          pendingSounds.add(DxSoundEvent.gameOver);
        } else {
          pendingSounds.add(DxSoundEvent.loseLife);
          _spawnReadyBall();
          status = DxGameStatus.ready;
        }
      }
    }
  }

  /// DX-Ball paddle bounce: center bounces steeply up; edges send ball at
  /// wider horizontal angles (up to ~64° from vertical).
  void bounceOffPaddle(DxBall ball) {
    final speed = max(_baseSpeed, ball.speed);
    final hitOffset =
        ((ball.x - paddleX) / (paddleWidth / 2)).clamp(-1.0, 1.0);
    const maxBounceAngle = 1.12; // ~64 degrees
    final angle = hitOffset * maxBounceAngle;
    ball.vx = sin(angle) * speed;
    ball.vy = -cos(angle) * speed;
    ball.y = paddleY - paddleHeight / 2 - ball.radius - 0.001;
    combo = 0;
    pendingSounds.add(DxSoundEvent.paddle);
  }

  void _enforceMinimumVerticalSpeed(DxBall ball) {
    final speed = max(_baseSpeed, ball.speed);
    final minVy = speed * 0.25;
    if (ball.vy.abs() < minVy) {
      final signY = ball.vy == 0 ? -1.0 : ball.vy.sign;
      final signX = ball.vx == 0 ? 1.0 : ball.vx.sign;
      ball.vy = signY * minVy;
      ball.vx = signX * sqrt(max(0.0, speed * speed - ball.vy * ball.vy));
    }
  }

  void _hitBrick(DxBrick brick, {bool instantKill = false}) {
    if (brick.indestructible) {
      pendingSounds.add(DxSoundEvent.armor);
      _spawnParticles(brick.centerX, brick.centerY, const Color(0xFFCBD5E1), 4);
      return;
    }

    brick.hp = instantKill ? 0 : brick.hp - 1;
    if (brick.hp > 0) {
      score += 10;
      levelScore += 10;
      pendingSounds.add(DxSoundEvent.armor);
      _spawnParticles(brick.centerX, brick.centerY, brick.color, 4);
      return;
    }

    combo++;
    final basePts = switch (brick.type) {
      2 => 30,
      3 => 50,
      4 => 40,
      _ => 20,
    };
    final gained = basePts + min(combo - 1, 8) * 5;
    score += gained;
    levelScore += gained;

    _spawnParticles(brick.centerX, brick.centerY, brick.color, 8);
    _maybeDropPowerUp(brick);

    if (brick.explosive) {
      _detonateAround(brick);
    } else {
      pendingSounds.add(DxSoundEvent.brick);
    }
  }

  void _detonateAround(DxBrick origin) {
    shakeTimer = 0.14;
    shakeIntensity = 7.0;
    pendingSounds.add(DxSoundEvent.explode);
    _spawnParticles(
        origin.centerX, origin.centerY, const Color(0xFFFFB703), 14);

    for (final other in bricks) {
      if (!other.alive || other.indestructible) continue;
      if ((other.row - origin.row).abs() <= 1 &&
          (other.col - origin.col).abs() <= 1) {
        other.hp = 0;
        score += 25;
        levelScore += 25;
        _spawnParticles(other.centerX, other.centerY, other.color, 6);
        _maybeDropPowerUp(other);
        if (other.explosive && other != origin) {
          _detonateAround(other);
        }
      }
    }
  }

  void _maybeDropPowerUp(DxBrick brick) {
    if (powerUps.length >= 4) return;
    if (_rng.nextDouble() > 0.18) return;

    final roll = _rng.nextDouble();
    final DxPowerUpType type;
    if (roll < 0.28) {
      type = DxPowerUpType.multiBall;
    } else if (roll < 0.52) {
      type = DxPowerUpType.widePaddle;
    } else if (roll < 0.72) {
      type = DxPowerUpType.fireball;
    } else if (roll < 0.88) {
      type = DxPowerUpType.laser;
    } else {
      type = DxPowerUpType.narrowPaddle;
    }
    powerUps.add(DxPowerUp(x: brick.centerX, y: brick.centerY, type: type));
  }

  void _updatePowerUps(double dt) {
    const paddleTop = paddleY - paddleHeight / 2;
    const paddleBottom = paddleY + paddleHeight / 2;
    final paddleLeft = paddleX - paddleWidth / 2;
    final paddleRight = paddleX + paddleWidth / 2;

    powerUps.removeWhere((cap) {
      cap.y += cap.vy * dt;
      final caught = cap.y + DxPowerUp.height / 2 >= paddleTop &&
          cap.y - DxPowerUp.height / 2 <= paddleBottom &&
          cap.x + DxPowerUp.width / 2 >= paddleLeft &&
          cap.x - DxPowerUp.width / 2 <= paddleRight;
      if (caught) {
        applyPowerUp(cap.type);
        return true;
      }
      return cap.y - DxPowerUp.height > worldHeight + 0.05;
    });
  }

  void applyPowerUp(DxPowerUpType type) {
    pendingSounds.add(DxSoundEvent.powerUp);
    lastPowerUpType = type;
    powerUpBannerTimer = 1.8;

    switch (type) {
      case DxPowerUpType.widePaddle:
        narrowTimer = 0;
        wideTimer = 12.0;
        paddleWidth = widePaddleWidth;
        setPaddleX(paddleX);
      case DxPowerUpType.narrowPaddle:
        wideTimer = 0;
        narrowTimer = 9.0;
        paddleWidth = narrowPaddleWidth;
        score += 50;
        levelScore += 50;
        setPaddleX(paddleX);
      case DxPowerUpType.multiBall:
        final snapshot = List<DxBall>.from(balls);
        for (final b in snapshot) {
          if (balls.length >= maxBalls) break;
          final baseAngle = atan2(b.vx, -b.vy);
          final spd = max(_baseSpeed, b.speed);
          for (final offset in const [-0.35, 0.35]) {
            if (balls.length >= maxBalls) break;
            final a = baseAngle + offset;
            balls.add(DxBall(
              x: b.x,
              y: b.y,
              vx: sin(a) * spd,
              vy: -cos(a) * spd,
            ));
          }
        }
      case DxPowerUpType.fireball:
        fireballTimer = 8.0;
      case DxPowerUpType.laser:
        laserTimer = 9.0;
        _laserCooldown = 0.05;
    }
  }

  void _updateLasers(double dt) {
    lasers.removeWhere((bolt) {
      bolt.y += bolt.vy * dt;
      if (bolt.y + DxLaserBolt.height < 0) return true;
      for (final brick in bricks) {
        if (!brick.alive) continue;
        if (bolt.x + DxLaserBolt.width / 2 >= brick.left &&
            bolt.x - DxLaserBolt.width / 2 <= brick.right &&
            bolt.y <= brick.bottom &&
            bolt.y + DxLaserBolt.height >= brick.top) {
          _hitBrick(brick);
          return true;
        }
      }
      return false;
    });
  }

  void _spawnParticles(double x, double y, Color color, int count) {
    for (var i = 0; i < count; i++) {
      final angle = _rng.nextDouble() * pi * 2;
      final speed = 0.16 + _rng.nextDouble() * 0.42;
      final life = 0.25 + _rng.nextDouble() * 0.30;
      particles.add(DxParticle(
        x: x,
        y: y,
        vx: cos(angle) * speed,
        vy: sin(angle) * speed - 0.08,
        size: 0.010 + _rng.nextDouble() * 0.010,
        color: color,
        life: life,
        maxLife: life,
      ));
    }
    if (particles.length > 140) {
      particles.removeRange(0, particles.length - 140);
    }
  }

  void _updateParticles(double dt) {
    particles.removeWhere((p) {
      p.life -= dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vy += 0.9 * dt; // subtle gravity
      return p.life <= 0;
    });
  }
}
