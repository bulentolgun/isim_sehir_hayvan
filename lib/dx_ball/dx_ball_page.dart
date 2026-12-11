import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../ad_service.dart';
import '../database/database_manifest.dart';
import '../services/play_time_ad_gate.dart';
import 'dx_ball_engine.dart';
import 'dx_ball_levels.dart';
import 'dx_ball_leaderboard_page.dart';
import 'dx_ball_painter.dart';
import 'dx_ball_scores.dart';
import 'dx_ball_sfx.dart';
import 'dx_ball_strings.dart';

class DxBallPage extends StatefulWidget {
  const DxBallPage({super.key, this.oyuncuAdi = ''});

  final String oyuncuAdi;

  @override
  State<DxBallPage> createState() => _DxBallPageState();
}

class _DxBallPageState extends State<DxBallPage>
    with SingleTickerProviderStateMixin {
  static const Color _bgDark = Color(0xFF070B1E);
  static const Color _panelDark = Color(0xFF111A3A);
  static const Color _cyan = Color(0xFF38BDF8);
  static const Color _indigo = Color(0xFF6366F1);
  static const Color _gold = Color(0xFFFFC933);

  late final Ticker _ticker;
  late final DxBallEngine _engine;
  late final DxBallSfx _sfx;
  final FocusNode _focusNode = FocusNode();

  DxBallScores? _scores;
  DatabaseLanguage? _boundLanguage;
  DxBallProgress _progress =
      const DxBallProgress(unlockedLevel: 1, starsByLevel: {});

  bool _inGame = false;
  bool _soundEnabled = true;
  bool _levelResultSaved = false;
  Duration _lastTick = Duration.zero;
  double _elapsedSeconds = 0;

  bool _leftKeyHeld = false;
  bool _rightKeyHeld = false;

  @override
  void initState() {
    super.initState();
    _engine = DxBallEngine(levelIndex: 0);
    _sfx = DxBallSfx(enabled: _soundEnabled);
    _ticker = createTicker(_onTick);
    unawaited(_loadLocalState());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final lang =
        DatabaseLanguage.fromCode(Localizations.localeOf(context).languageCode);
    if (_boundLanguage != lang || _scores == null) {
      _boundLanguage = lang;
      _scores = DxBallScores(widget.oyuncuAdi, language: lang);
      unawaited(_scores!.syncPendingScores());
    }
  }

  @override
  void dispose() {
    _ticker.stop();
    _ticker.dispose();
    _focusNode.dispose();
    unawaited(_sfx.dispose());
    super.dispose();
  }

  Future<void> _loadLocalState() async {
    final progress = await DxBallScores.loadProgress();
    final sound = await DxBallScores.loadSoundEnabled();
    if (!mounted) return;
    setState(() {
      _progress = progress;
      _soundEnabled = sound;
      _sfx.enabled = sound;
    });
  }

  void _toggleSound() {
    final next = !_soundEnabled;
    setState(() {
      _soundEnabled = next;
      _sfx.enabled = next;
    });
    unawaited(DxBallScores.saveSoundEnabled(next));
  }

  void _startLevel(int levelIndex, {bool resetRunScore = true}) {
    _engine.loadLevel(levelIndex, resetRunScore: resetRunScore);
    _levelResultSaved = false;
    _leftKeyHeld = false;
    _rightKeyHeld = false;
    _lastTick = Duration.zero;
    setState(() => _inGame = true);
    if (!_ticker.isActive) {
      _ticker.start();
    }
    _focusNode.requestFocus();
  }

  Future<void> _startLevelAfterAdBreak(
    int levelIndex, {
    bool resetRunScore = true,
  }) async {
    if (!await waitForAdBreak(context) || !mounted) return;
    _startLevel(levelIndex, resetRunScore: resetRunScore);
  }

  void _exitToLevelSelect() {
    if (_ticker.isActive) _ticker.stop();
    _leftKeyHeld = false;
    _rightKeyHeld = false;
    setState(() => _inGame = false);
  }

  void _onTick(Duration elapsed) {
    if (!mounted || !_inGame) return;

    final double dt;
    if (_lastTick == Duration.zero) {
      dt = 1 / 60;
    } else {
      dt = (elapsed - _lastTick).inMicroseconds / 1e6;
    }
    _lastTick = elapsed;
    _elapsedSeconds += dt.clamp(0.0, 0.05);

    // Keyboard paddle control
    if (_leftKeyHeld != _rightKeyHeld) {
      final dir = _rightKeyHeld ? 1.0 : -1.0;
      _engine.movePaddleBy(dir * 0.92 * dt.clamp(0.0, 0.04));
    }

    final prevStatus = _engine.status;
    _engine.step(dt);

    for (final sound in _engine.drainSounds()) {
      unawaited(_sfx.play(sound));
    }

    if (!_levelResultSaved &&
        prevStatus != _engine.status &&
        (_engine.status == DxGameStatus.levelCleared ||
            _engine.status == DxGameStatus.gameOver)) {
      _levelResultSaved = true;
      unawaited(_handleLevelFinished());
    }

    setState(() {});
  }

  Future<void> _handleLevelFinished() async {
    final levelNumber = _engine.levelIndex + 1;
    final earned = _engine.levelScore;
    if (_engine.status == DxGameStatus.levelCleared) {
      final updated =
          await DxBallScores.recordLevelClear(levelNumber, _engine.earnedStars);
      if (mounted) {
        setState(() => _progress = updated);
      }
      await _scores?.saveCompletedScore(
        earned,
        clearedLevel: levelNumber,
        totalStars: updated.totalStars,
      );
    } else if (_engine.status == DxGameStatus.gameOver && earned > 0) {
      await _scores?.saveCompletedScore(
        earned,
        clearedLevel: _progress.unlockedLevel,
        totalStars: _progress.totalStars,
      );
    }
  }

  void _openLeaderboard() {
    final scores = _scores;
    if (scores == null) return;
    if (_inGame && _engine.status == DxGameStatus.playing) {
      _engine.togglePause();
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DxBallLeaderboardPage(scores: scores),
      ),
    );
  }

  void _handleKeyEvent(KeyEvent event) {
    final key = event.logicalKey;
    final isDown = event is KeyDownEvent || event is KeyRepeatEvent;
    final isUp = event is KeyUpEvent;

    if (key == LogicalKeyboardKey.arrowLeft || key == LogicalKeyboardKey.keyA) {
      if (isDown) _leftKeyHeld = true;
      if (isUp) _leftKeyHeld = false;
    } else if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.keyD) {
      if (isDown) _rightKeyHeld = true;
      if (isUp) _rightKeyHeld = false;
    } else if (event is KeyDownEvent) {
      if (key == LogicalKeyboardKey.space ||
          key == LogicalKeyboardKey.arrowUp) {
        if (_engine.status == DxGameStatus.ready) {
          _engine.launchBall();
          for (final s in _engine.drainSounds()) {
            unawaited(_sfx.play(s));
          }
          setState(() {});
        }
      } else if (key == LogicalKeyboardKey.keyP ||
          key == LogicalKeyboardKey.escape) {
        if (_engine.status == DxGameStatus.playing ||
            _engine.status == DxGameStatus.paused) {
          setState(() => _engine.togglePause());
        }
      }
    }
  }

  String _powerUpName(DxPowerUpType type, DxBallStrings strings) =>
      switch (type) {
        DxPowerUpType.widePaddle => strings.pwWide,
        DxPowerUpType.narrowPaddle => strings.pwNarrow,
        DxPowerUpType.multiBall => strings.pwMulti,
        DxPowerUpType.fireball => strings.pwFire,
        DxPowerUpType.laser => strings.pwLaser,
      };

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final strings = DxBallStrings.fromCode(locale.languageCode);

    final showBanner = !_inGame ||
        _engine.status == DxGameStatus.paused ||
        _engine.status == DxGameStatus.levelCleared ||
        _engine.status == DxGameStatus.gameOver;

    return Scaffold(
      backgroundColor: _bgDark,
      bottomNavigationBar: showBanner
          ? const SafeArea(top: false, child: BottomBannerAdWidget())
          : null,
      appBar: _inGame
          ? null
          : AppBar(
              backgroundColor: const Color(0xFF0B122C),
              foregroundColor: Colors.white,
              elevation: 0,
              title: Text(
                strings.title,
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
              actions: [
                IconButton(
                  tooltip: _soundEnabled ? strings.soundOn : strings.soundOff,
                  onPressed: _toggleSound,
                  icon: Icon(_soundEnabled
                      ? Icons.volume_up_rounded
                      : Icons.volume_off_rounded),
                ),
                IconButton(
                  tooltip: strings.leaderboard,
                  onPressed: _openLeaderboard,
                  icon: const Icon(Icons.emoji_events_rounded, color: _gold),
                ),
              ],
            ),
      body: SafeArea(
        child: _inGame
            ? _buildGameplayView(strings)
            : _buildLevelSelectorView(strings),
      ),
    );
  }

  Widget _buildLevelSelectorView(DxBallStrings strings) {
    final totalPossibleStars = DxBallLevels.all.length * 3;
    final nextLevelIndex =
        (_progress.unlockedLevel - 1).clamp(0, DxBallLevels.all.length - 1);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF172554), Color(0xFF0F172A)],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: _cyan.withValues(alpha: 0.4),
                      width: 1.4,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _cyan.withValues(alpha: 0.14),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [_cyan, _indigo],
                              ),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: const Icon(
                              Icons.view_module_rounded,
                              color: Colors.white,
                              size: 30,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  strings.title,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  strings.subtitle,
                                  style: const TextStyle(
                                    color: Color(0xFFCBD5E1),
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          _StatChip(
                            icon: Icons.star_rounded,
                            iconColor: _gold,
                            label:
                                '${_progress.totalStars} / $totalPossibleStars ${strings.stars}',
                          ),
                          _StatChip(
                            icon: Icons.layers_rounded,
                            iconColor: _cyan,
                            label:
                                '${_progress.unlockedLevel} / ${DxBallLevels.all.length} ${strings.levelSelect}',
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: _cyan,
                                foregroundColor: const Color(0xFF070B1E),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 13),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: () =>
                                  _startLevelAfterAdBreak(nextLevelIndex),
                              icon: const Icon(Icons.play_arrow_rounded,
                                  size: 24),
                              label: Text(
                                '${strings.playContinue} (${strings.levelLabel(nextLevelIndex + 1)})',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 14.5,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _gold,
                              side: BorderSide(
                                  color: _gold.withValues(alpha: 0.6)),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: _openLeaderboard,
                            icon: const Icon(Icons.emoji_events_rounded,
                                size: 20),
                            label: Text(
                              strings.leaderboard,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
                child: Text(
                  strings.levelsTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 104,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.96,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final levelNum = index + 1;
                    final unlocked = levelNum <= _progress.unlockedLevel;
                    final stars = _progress.starsFor(levelNum);
                    final isCurrent = levelNum == _progress.unlockedLevel;

                    return Material(
                      color: unlocked
                          ? (isCurrent
                              ? const Color(0xFF1E3A8A)
                              : _panelDark)
                          : const Color(0xFF0B1124),
                      borderRadius: BorderRadius.circular(15),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(15),
                        onTap: unlocked
                            ? () => _startLevelAfterAdBreak(index)
                            : null,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                              color: isCurrent
                                  ? _cyan
                                  : unlocked
                                      ? _cyan.withValues(alpha: 0.3)
                                      : Colors.white.withValues(alpha: 0.08),
                              width: isCurrent ? 1.8 : 1,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (unlocked)
                                Text(
                                  '$levelNum',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 21,
                                    fontWeight: FontWeight.w900,
                                  ),
                                )
                              else
                                const Icon(
                                  Icons.lock_rounded,
                                  color: Color(0xFF475569),
                                  size: 22,
                                ),
                              const SizedBox(height: 6),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(3, (s) {
                                  final earned = s < stars;
                                  return Icon(
                                    earned
                                        ? Icons.star_rounded
                                        : Icons.star_border_rounded,
                                    size: 15,
                                    color: earned
                                        ? _gold
                                        : (unlocked
                                            ? Colors.white24
                                            : Colors.white10),
                                  );
                                }),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                  childCount: DxBallLevels.all.length,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGameplayView(DxBallStrings strings) {
    final levelNumber = _engine.levelIndex + 1;
    final hasNextLevel = _engine.levelIndex + 1 < DxBallLevels.all.length;

    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Column(
        children: [
          // Top compact arcade HUD
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            color: const Color(0xFF0B122C),
            child: Row(
              children: [
                IconButton(
                  tooltip: strings.levelSelect,
                  onPressed: _exitToLevelSelect,
                  icon: const Icon(Icons.grid_view_rounded,
                      color: Colors.white, size: 22),
                  visualDensity: VisualDensity.compact,
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: _indigo.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _indigo.withValues(alpha: 0.6)),
                  ),
                  child: Text(
                    strings.levelLabel(levelNumber),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Center(
                    child: Text(
                      '${strings.score}: ${_engine.score}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _cyan,
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(DxBallEngine.initialLives, (i) {
                    final active = i < _engine.lives;
                    return Icon(
                      active
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      size: 18,
                      color: active
                          ? const Color(0xFFFF3B6B)
                          : Colors.white24,
                    );
                  }),
                ),
                IconButton(
                  tooltip: _soundEnabled ? strings.soundOn : strings.soundOff,
                  onPressed: _toggleSound,
                  icon: Icon(
                    _soundEnabled
                        ? Icons.volume_up_rounded
                        : Icons.volume_off_rounded,
                    color: Colors.white70,
                    size: 20,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
                IconButton(
                  tooltip: strings.pauseTooltip,
                  onPressed: _engine.status == DxGameStatus.playing ||
                          _engine.status == DxGameStatus.paused
                      ? () => setState(() => _engine.togglePause())
                      : null,
                  icon: Icon(
                    _engine.status == DxGameStatus.paused
                        ? Icons.play_arrow_rounded
                        : Icons.pause_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),

          // Fixed-height active power-up strip (no layout shift during play)
          SizedBox(
            height: 30,
            child: _buildPowerUpStrip(strings),
          ),

          // Main responsive playfield canvas
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Center(
                child: AspectRatio(
                  aspectRatio:
                      DxBallEngine.worldWidth / DxBallEngine.worldHeight,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final boardWidth = constraints.maxWidth;
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTapDown: (_) {
                                if (_engine.status == DxGameStatus.ready) {
                                  _engine.launchBall();
                                  for (final s in _engine.drainSounds()) {
                                    unawaited(_sfx.play(s));
                                  }
                                  setState(() {});
                                }
                              },
                              onHorizontalDragUpdate: (details) {
                                if (boardWidth <= 0) return;
                                _engine.movePaddleBy(
                                    details.delta.dx / boardWidth);
                                setState(() {});
                              },
                              onHorizontalDragEnd: (_) {
                                if (_engine.status == DxGameStatus.ready) {
                                  _engine.launchBall();
                                  for (final s in _engine.drainSounds()) {
                                    unawaited(_sfx.play(s));
                                  }
                                  setState(() {});
                                }
                              },
                              child: CustomPaint(
                                painter: DxBallPainter(
                                  engine: _engine,
                                  elapsedSeconds: _elapsedSeconds,
                                ),
                              ),
                            ),

                            // Ready launch hint (non-blocking)
                            if (_engine.status == DxGameStatus.ready)
                              IgnorePointer(
                                child: Align(
                                  alignment: const Alignment(0, 0.56),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 9),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF0B122C)
                                          .withValues(alpha: 0.85),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                          color: _cyan.withValues(alpha: 0.7)),
                                    ),
                                    child: Text(
                                      strings.tapToLaunch,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                            // Power-up banner toast
                            if (_engine.powerUpBannerTimer > 0 &&
                                _engine.lastPowerUpType != null &&
                                _engine.status == DxGameStatus.playing)
                              IgnorePointer(
                                child: Align(
                                  alignment: const Alignment(0, -0.78),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: _indigo.withValues(alpha: 0.9),
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(color: Colors.white54),
                                    ),
                                    child: Text(
                                      _powerUpName(
                                          _engine.lastPowerUpType!, strings),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                            // Pause overlay
                            if (_engine.status == DxGameStatus.paused)
                              _buildOverlayCard(
                                title: strings.paused,
                                icon: Icons.pause_circle_rounded,
                                iconColor: _cyan,
                                actions: [
                                  FilledButton.icon(
                                    onPressed: () =>
                                        setState(() => _engine.togglePause()),
                                    icon: const Icon(Icons.play_arrow_rounded),
                                    label: Text(strings.resume),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () => _startLevelAfterAdBreak(
                                        _engine.levelIndex),
                                    icon: const Icon(Icons.refresh_rounded),
                                    label: Text(strings.restartLevel),
                                  ),
                                  TextButton(
                                    onPressed: _exitToLevelSelect,
                                    child: Text(strings.levelSelect),
                                  ),
                                ],
                              ),

                            // Level cleared overlay
                            if (_engine.status == DxGameStatus.levelCleared)
                              _buildOverlayCard(
                                title: hasNextLevel
                                    ? strings.levelCleared
                                    : strings.allCleared,
                                icon: Icons.emoji_events_rounded,
                                iconColor: _gold,
                                content: Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: List.generate(3, (i) {
                                        final earned = i < _engine.earnedStars;
                                        return Icon(
                                          earned
                                              ? Icons.star_rounded
                                              : Icons.star_border_rounded,
                                          color: earned
                                              ? _gold
                                              : Colors.white24,
                                          size: 34,
                                        );
                                      }),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      '${strings.score}: ${_engine.levelScore} (${strings.livesBonus}: +${_engine.lives * 150})',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Color(0xFFCBD5E1),
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                actions: [
                                  if (hasNextLevel)
                                    FilledButton.icon(
                                      onPressed: () => _startLevelAfterAdBreak(
                                        _engine.levelIndex + 1,
                                        resetRunScore: false,
                                      ),
                                      icon: const Icon(
                                          Icons.arrow_forward_rounded),
                                      label: Text(strings.nextLevel),
                                    ),
                                  OutlinedButton.icon(
                                    onPressed: () => _startLevelAfterAdBreak(
                                        _engine.levelIndex),
                                    icon: const Icon(Icons.refresh_rounded),
                                    label: Text(strings.restartLevel),
                                  ),
                                  TextButton(
                                    onPressed: _exitToLevelSelect,
                                    child: Text(strings.levelSelect),
                                  ),
                                ],
                              ),

                            // Game Over overlay
                            if (_engine.status == DxGameStatus.gameOver)
                              _buildOverlayCard(
                                title: strings.gameOver,
                                icon: Icons.sentiment_dissatisfied_rounded,
                                iconColor: const Color(0xFFFF3B6B),
                                content: Text(
                                  '${strings.score}: ${_engine.score}',
                                  style: const TextStyle(
                                    color: _cyan,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                actions: [
                                  FilledButton.icon(
                                    onPressed: () => _startLevelAfterAdBreak(
                                        _engine.levelIndex),
                                    icon: const Icon(Icons.refresh_rounded),
                                    label: Text(strings.restartLevel),
                                  ),
                                  TextButton(
                                    onPressed: _exitToLevelSelect,
                                    child: Text(strings.levelSelect),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPowerUpStrip(DxBallStrings strings) {
    final chips = <Widget>[];
    if (_engine.hasFireball) {
      chips.add(_TimerPill(
        color: const Color(0xFFFF5722),
        label: '${strings.pwFire} ${_engine.fireballTimer.ceil()}s',
      ));
    }
    if (_engine.hasLaser) {
      chips.add(_TimerPill(
        color: const Color(0xFFEC4899),
        label: '${strings.pwLaser} ${_engine.laserTimer.ceil()}s',
      ));
    }
    if (_engine.isWide) {
      chips.add(_TimerPill(
        color: const Color(0xFF22E58B),
        label: '${strings.pwWide} ${_engine.wideTimer.ceil()}s',
      ));
    }
    if (_engine.isNarrow) {
      chips.add(_TimerPill(
        color: const Color(0xFFF59E0B),
        label: '${strings.pwNarrow} ${_engine.narrowTimer.ceil()}s',
      ));
    }

    if (chips.isEmpty) {
      return Center(
        child: Text(
          _engine.combo >= 3 ? 'COMBO ×${_engine.combo}!' : '',
          style: const TextStyle(
            color: _gold,
            fontWeight: FontWeight.w900,
            fontSize: 12.5,
            letterSpacing: 0.8,
          ),
        ),
      );
    }

    return Center(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < chips.length; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              chips[i],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildOverlayCard({
    required String title,
    required IconData icon,
    required Color iconColor,
    Widget? content,
    required List<Widget> actions,
  }) {
    return Container(
      color: const Color(0xFF040714).withValues(alpha: 0.78),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(20),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 320),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _panelDark,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _cyan.withValues(alpha: 0.5), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.5),
              blurRadius: 20,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 46, color: iconColor),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
            if (content != null) ...[
              const SizedBox(height: 12),
              content,
            ],
            const SizedBox(height: 16),
            ...actions.map(
              (btn) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SizedBox(width: double.infinity, child: btn),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.icon,
    required this.iconColor,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: iconColor),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _TimerPill extends StatelessWidget {
  const _TimerPill({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color, width: 1.2),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
