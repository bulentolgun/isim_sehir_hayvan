import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ad_service.dart';
import '../database/database_manifest.dart';
import '../services/play_time_ad_gate.dart';
import 'crystal_flow_art.dart';
import 'crystal_flow_game.dart';
import 'crystal_flow_leaderboard_page.dart';
import 'crystal_flow_music.dart';
import 'crystal_flow_scores.dart';
import 'crystal_flow_strings.dart';

class CrystalFlowPage extends StatefulWidget {
  const CrystalFlowPage({super.key, this.oyuncuAdi = ''});

  final String oyuncuAdi;

  @override
  State<CrystalFlowPage> createState() => _CrystalFlowPageState();
}

class _CrystalFlowPageState extends State<CrystalFlowPage>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  static const _tickInterval = Duration(milliseconds: 40);
  static const _musicKey = 'crystal_flow_music_enabled';
  static final _theme = ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: crystalMint),
    useMaterial3: true,
  );

  late final Future<SharedPreferences> _preferences =
      SharedPreferences.getInstance();
  final _best = <CrystalDifficulty, int>{};
  final _music = CrystalFlowMusic();
  late CrystalFlowScores _scores = CrystalFlowScores(widget.oyuncuAdi);
  DatabaseLanguage? _currentLanguage;
  Future<void> _preferenceWrites = Future.value();
  late final AnimationController _flash;
  CrystalDifficulty _difficulty = CrystalDifficulty.easy;
  CrystalFlowGame? _game;
  Timer? _timer;
  bool _paused = false;
  bool? _musicEnabled;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _flash = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 420), value: 1);
    unawaited(_loadPreferences());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final lang =
        DatabaseLanguage.fromCode(Localizations.localeOf(context).languageCode);
    if (_currentLanguage != lang) {
      _currentLanguage = lang;
      _scores = CrystalFlowScores(widget.oyuncuAdi, language: lang);
    }
  }

  String _recordKey(CrystalDifficulty difficulty) =>
      'crystal_flow_best_${difficulty.name}';

  Future<void> _loadPreferences() async {
    try {
      final preferences = await _preferences;
      if (!mounted) return;
      setState(() {
        _musicEnabled ??= preferences.getBool(_musicKey) ?? true;
        for (final mode in CrystalDifficulty.values) {
          _best[mode] =
              max(_best[mode] ?? 0, preferences.getInt(_recordKey(mode)) ?? 0);
        }
      });
    } catch (error) {
      debugPrint('Kristal Akışı ayarları okunamadı: $error');
      if (!mounted) return;
      setState(() => _musicEnabled ??= true);
    }
    _updateMusic();
  }

  void _saveRecord() {
    final game = _game;
    if (game == null || game.score <= 0) return;
    final key = _recordKey(game.difficulty);
    final score = game.score;
    _preferenceWrites = _preferenceWrites.then((_) async {
      try {
        final preferences = await _preferences;
        if (score > (preferences.getInt(key) ?? 0)) {
          await preferences.setInt(key, score);
        }
      } catch (error) {
        debugPrint('Kristal Akışı rekoru kaydedilemedi: $error');
      }
    });
  }

  void _updateMusic() {
    final game = _game;
    _music.setPlaying(
        _musicEnabled == true && game != null && !_paused && !game.gameOver);
  }

  void _toggleMusic() {
    final enabled = !(_musicEnabled ?? true);
    setState(() => _musicEnabled = enabled);
    _updateMusic();
    _preferenceWrites = _preferenceWrites.then((_) async {
      try {
        final preferences = await _preferences;
        await preferences.setBool(_musicKey, enabled);
      } catch (error) {
        debugPrint('Kristal Akışı müzik ayarı kaydedilemedi: $error');
      }
    });
  }

  Future<void> _start() async {
    if (!await waitForAdBreak(context) || !mounted || _game?.gameOver == false) {
      return;
    }
    _saveRecord();
    _flash.value = 1;
    setState(() {
      _game = CrystalFlowGame(_difficulty);
      _paused = false;
    });
    _startTimer();
    _updateMusic();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(_tickInterval, (_) {
      _apply((game) => game.tick(_tickInterval.inMilliseconds));
    });
  }

  void _openLeaderboard() {
    Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) => CrystalFlowLeaderboardPage(
        scores: _scores,
        initialDifficulty: _difficulty,
        deviceRecords: _best,
      ),
    ));
  }

  Future<void> _saveCompletedScore(CrystalFlowGame game) async {
    try {
      await _scores.saveCompletedScore(game.difficulty, game.score);
    } catch (error) {
      debugPrint('Kristal Akışı sıralama kaydı tamamlanamadı: $error');
    }
  }

  void _apply(bool Function(CrystalFlowGame) action) {
    final game = _game;
    if (game == null || _paused || game.gameOver) return;
    final previousPlacement = game.placements;
    if (!action(game)) return;
    setState(() =>
        _best[game.difficulty] = max(_best[game.difficulty] ?? 0, game.score));
    if (game.placements != previousPlacement && game.clearedRows.isNotEmpty) {
      unawaited(_flash.forward(from: 0));
    }
    if (game.gameOver) {
      _timer?.cancel();
      _saveRecord();
      unawaited(_saveCompletedScore(game));
      _updateMusic();
    }
  }

  void _togglePause() {
    if (_game == null || _game!.gameOver) return;
    setState(() => _paused = !_paused);
    if (_paused) {
      _timer?.cancel();
      _saveRecord();
    } else {
      _startTimer();
    }
    _updateMusic();
  }

  void _changeDifficulty() {
    _timer?.cancel();
    _saveRecord();
    setState(() {
      _game = null;
      _paused = false;
    });
    _updateMusic();
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final game = _game;
    if (game == null || game.gameOver) return KeyEventResult.ignored;

    switch (event.logicalKey) {
      case LogicalKeyboardKey.escape || LogicalKeyboardKey.keyP:
        if (event is KeyDownEvent) _togglePause();
      case LogicalKeyboardKey.arrowLeft:
        _apply((game) => game.move(-1));
      case LogicalKeyboardKey.arrowRight:
        _apply((game) => game.move(1));
      case LogicalKeyboardKey.arrowUp:
        if (event is KeyDownEvent) _apply((game) => game.rotate());
      case LogicalKeyboardKey.arrowDown:
        _apply((game) => game.softDrop());
      case LogicalKeyboardKey.space:
        if (_paused) return KeyEventResult.ignored;
        if (event is KeyDownEvent) _apply((game) => game.hardDrop());
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && !_paused) _togglePause();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _saveRecord();
    _flash.dispose();
    _music.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = CrystalStrings(Localizations.localeOf(context).languageCode);
    final game = _game;
    final musicEnabled = _musicEnabled ?? true;
    return Theme(
      data: _theme,
      child: Scaffold(
        backgroundColor: crystalBackground,
        bottomNavigationBar: game == null || game.gameOver
            ? const SafeArea(top: false, child: BottomBannerAdWidget())
            : null,
        body: Focus(
          autofocus: true,
          onKeyEvent: _handleKey,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const CustomPaint(painter: CrystalBackdrop()),
              SafeArea(
                child: LayoutBuilder(
                  builder: (context, viewport) => SingleChildScrollView(
                    key: ValueKey(game),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 720),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                const BackButton(color: crystalText),
                                if (game == null)
                                  const Spacer()
                                else
                                  Expanded(
                                    child: Text(copy.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            color: crystalText,
                                            fontSize: 20,
                                            fontWeight: FontWeight.w800)),
                                  ),
                                IconButton(
                                  tooltip: musicEnabled
                                      ? copy.muteMusic
                                      : copy.unmuteMusic,
                                  onPressed: _toggleMusic,
                                  icon: Icon(
                                      musicEnabled
                                          ? Icons.volume_up_rounded
                                          : Icons.volume_off_rounded,
                                      color: crystalMint),
                                ),
                                if (game?.gameOver == true)
                                  IconButton(
                                    tooltip: copy.leaderboard,
                                    onPressed: _openLeaderboard,
                                    icon: const Icon(
                                      Icons.emoji_events_outlined,
                                      color: crystalMint,
                                    ),
                                  ),
                                if (game != null && !game.gameOver)
                                  IconButton(
                                    tooltip: _paused ? copy.resume : copy.pause,
                                    onPressed: _togglePause,
                                    icon: Icon(
                                        _paused
                                            ? Icons.play_arrow_rounded
                                            : Icons.pause_rounded,
                                        color: crystalMint),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (game == null)
                              _setup(copy, wide: viewport.maxWidth >= 640)
                            else
                              _playfield(copy, game, viewport),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _setup(CrystalStrings copy, {required bool wide}) {
    final menu = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(copy.title,
            style: const TextStyle(
                color: crystalText,
                fontSize: 38,
                height: 1.05,
                fontWeight: FontWeight.w900,
                letterSpacing: -1.0)),
        const SizedBox(height: 9),
        Text(copy.goal,
            style: const TextStyle(color: crystalMuted, height: 1.4)),
        const SizedBox(height: 18),
        Text(copy.difficulty,
            style: const TextStyle(
                color: crystalText, fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 8),
        for (final mode in CrystalDifficulty.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: _DifficultyOption(
              name: copy.difficultyName(mode),
              detail: copy.difficultyDetail(mode),
              color: [
                crystalMint,
                const Color(0xFFA65216),
                const Color(0xFFA63772),
              ][mode.index],
              icon: [
                Icons.spa_outlined,
                Icons.bolt_rounded,
                Icons.local_fire_department_rounded
              ][mode.index],
              selected: mode == _difficulty,
              onPressed: () => setState(() => _difficulty = mode),
            ),
          ),
        const SizedBox(height: 7),
        _primaryButton(copy.start, Icons.play_arrow_rounded, _start),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _openLeaderboard,
          style: OutlinedButton.styleFrom(
            foregroundColor: crystalMint,
            backgroundColor: crystalPanel,
            side: const BorderSide(color: crystalBorder),
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
            ),
          ),
          icon: const Icon(Icons.emoji_events_outlined),
          label: Text(copy.leaderboard),
        ),
      ],
    );
    final artwork = _CrystalPreview(tall: wide);

    return wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: artwork),
              const SizedBox(width: 26),
              Expanded(flex: 2, child: menu)
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [artwork, const SizedBox(height: 18), menu],
          );
  }

  Widget _playfield(
      CrystalStrings copy, CrystalFlowGame game, BoxConstraints viewport) {
    final wide = viewport.maxWidth >= 640;
    final availableHeight = max(220.0, viewport.maxHeight - (wide ? 96 : 228));
    final board = LayoutBuilder(
      builder: (context, constraints) {
        const frame = _BoardFrame.inset * 2;
        final cellSize = min((constraints.maxWidth - frame) / game.columns,
            (availableHeight - frame) / game.rows);
        return Center(
          child: SizedBox(
            width: cellSize * game.columns + frame,
            height: cellSize * game.rows + frame,
            child: _BoardFrame(
              child: Semantics(
                label: copy.board,
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: CrystalMosaic(
                      columns: game.columns,
                      rows: game.rows,
                      tiles: _boardTiles(game),
                      ghost:
                          game.gameOver ? const [] : game.landingCells.toList(),
                      ghostColor: crystalColors[game.activeShape.index],
                      flashRows: game.clearedRows,
                      flash: _flash,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
    final hud =
        _Hud(copy: copy, game: game, record: _best[game.difficulty] ?? 0);
    final controls = _controls(copy, enabled: !_paused && !game.gameOver);
    final content = wide
        ? Row(
            children: [
              Expanded(child: board),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(copy.difficultyName(game.difficulty),
                        style: const TextStyle(
                            color: crystalMint, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 10),
                    hud,
                    const SizedBox(height: 16),
                    controls,
                    const SizedBox(height: 12),
                    Text(copy.keys,
                        style:
                            const TextStyle(color: crystalMuted, height: 1.45)),
                  ],
                ),
              ),
            ],
          )
        : Column(
            children: [
              hud,
              const SizedBox(height: 12),
              board,
              const SizedBox(height: 12),
              controls
            ],
          );

    return Stack(
      children: [
        content,
        if (_paused || game.gameOver)
          Positioned.fill(
            child: ColoredBox(
              color: crystalBackground.withValues(alpha: .82),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 320),
                  child: _roundSummary(copy, game),
                ),
              ),
            ),
          ),
      ],
    );
  }

  List<CrystalTile> _boardTiles(CrystalFlowGame game) {
    final tiles = <CrystalTile>[];
    for (var y = 0; y < game.rows; y++) {
      for (var x = 0; x < game.columns; x++) {
        if (game.cellAt(x, y) case final CrystalShape shape) {
          tiles.add((x: x, y: y, shape: shape));
        }
      }
    }
    if (!game.gameOver) {
      tiles.addAll(game.activeCells
          .map((cell) => (x: cell.x, y: cell.y, shape: game.activeShape)));
    }
    return tiles;
  }

  Widget _controls(CrystalStrings copy, {required bool enabled}) {
    final buttons = [
      (
        copy.left,
        Icons.arrow_back_rounded,
        () => _apply((game) => game.move(-1))
      ),
      (
        copy.rotate,
        Icons.rotate_right_rounded,
        () => _apply((game) => game.rotate())
      ),
      (
        copy.right,
        Icons.arrow_forward_rounded,
        () => _apply((game) => game.move(1))
      ),
      (
        copy.down,
        Icons.arrow_downward_rounded,
        () => _apply((game) => game.softDrop())
      ),
      (
        copy.drop,
        Icons.vertical_align_bottom_rounded,
        () => _apply((game) => game.hardDrop())
      ),
    ];
    return Row(
      children: [
        for (final (label, icon, action) in buttons)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: IconButton.filled(
                tooltip: label,
                onPressed: enabled ? action : null,
                style: IconButton.styleFrom(
                  backgroundColor: icon == Icons.vertical_align_bottom_rounded
                      ? crystalMint
                      : crystalPanel,
                  foregroundColor: icon == Icons.vertical_align_bottom_rounded
                      ? Colors.white
                      : crystalText,
                  minimumSize: const Size(42, 50),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                      side: const BorderSide(color: crystalBorder)),
                ),
                icon: Icon(icon),
              ),
            ),
          ),
      ],
    );
  }

  Widget _roundSummary(CrystalStrings copy, CrystalFlowGame game) => Container(
        margin: const EdgeInsets.all(8),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
            color: crystalPanel,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: crystalBorder)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(
                game.gameOver
                    ? Icons.diamond_outlined
                    : Icons.pause_circle_outline_rounded,
                color: crystalMint,
                size: 28),
            const SizedBox(height: 8),
            Text(game.gameOver ? copy.finished : copy.paused,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: crystalText,
                    fontSize: 24,
                    fontWeight: FontWeight.w900)),
            if (game.gameOver) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _Metric(copy.score, '${game.score}')),
                  Expanded(child: _Metric(copy.lines, '${game.lines}')),
                ],
              ),
            ],
            const SizedBox(height: 14),
            _primaryButton(
                game.gameOver ? copy.replay : copy.resume,
                game.gameOver ? Icons.replay_rounded : Icons.play_arrow_rounded,
                game.gameOver ? _start : _togglePause),
            TextButton(
                onPressed: _changeDifficulty, child: Text(copy.changeMode)),
          ],
        ),
      );

  Widget _primaryButton(String label, IconData icon, VoidCallback onPressed) =>
      FilledButton.icon(
        style: FilledButton.styleFrom(
          foregroundColor: Colors.white,
          backgroundColor: crystalMint,
          minimumSize: const Size.fromHeight(50),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
        ),
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
      );
}

class _DifficultyOption extends StatelessWidget {
  const _DifficultyOption(
      {required this.name,
      required this.detail,
      required this.color,
      required this.icon,
      required this.selected,
      required this.onPressed});

  final String name;
  final String detail;
  final Color color;
  final IconData icon;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? const Color(0xFFE5F7F2) : crystalPanel,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
              side: BorderSide(color: selected ? color : crystalBorder)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              child: Row(
                children: [
                  Icon(icon, color: color, size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name,
                            style: const TextStyle(
                                color: crystalText,
                                fontWeight: FontWeight.w800)),
                        Text(detail,
                            style: const TextStyle(
                                color: crystalMuted, fontSize: 12)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 20,
                      color: selected ? color : crystalMuted),
                ],
              ),
            ),
          ),
        ),
      );
}

class _Hud extends StatelessWidget {
  const _Hud({required this.copy, required this.game, required this.record});

  final CrystalStrings copy;
  final CrystalFlowGame game;
  final int record;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
            color: crystalPanel,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: crystalBorder)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
          child: Row(
            children: [
              Expanded(child: _Metric(copy.score, '${game.score}')),
              Expanded(child: _Metric(copy.best, '$record')),
              Expanded(
                  child: _Metric(copy.lines, '${game.lines}',
                      detail:
                          game.streak > 1 ? copy.streak(game.streak) : null)),
              Expanded(
                child: Column(
                  children: [
                    _HudLabel(copy.next),
                    SizedBox(
                      width: 34,
                      height: 34,
                      child: CustomPaint(
                        painter: CrystalMosaic(
                          columns: game.nextShape.cells
                                  .map((cell) => cell.x)
                                  .reduce(max) +
                              1,
                          rows: game.nextShape.cells
                                  .map((cell) => cell.y)
                                  .reduce(max) +
                              1,
                          showGrid: false,
                          tiles: [
                            for (final cell in game.nextShape.cells)
                              (x: cell.x, y: cell.y, shape: game.nextShape)
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class _HudLabel extends StatelessWidget {
  const _HudLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(label,
              style: const TextStyle(
                  color: crystalMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700)),
        ),
      );
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value, {this.detail});

  final String label;
  final String value;
  final String? detail;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          _HudLabel(label),
          const SizedBox(height: 1),
          FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value,
                  style: const TextStyle(
                      color: crystalText,
                      fontSize: 22,
                      fontWeight: FontWeight.w900))),
          if (detail case final String text)
            FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(text,
                    style: const TextStyle(
                        color: crystalMint,
                        fontSize: 10,
                        fontWeight: FontWeight.w700))),
        ],
      );
}

class _BoardFrame extends StatelessWidget {
  const _BoardFrame({required this.child});

  static const inset = 5.0;

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xFFDCECF6),
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: crystalBorder, width: 1.5),
          boxShadow: const [
            BoxShadow(
                color: Color(0x224471A0), blurRadius: 18, offset: Offset(0, 5))
          ],
        ),
        child: Padding(padding: const EdgeInsets.all(inset), child: child),
      );
}

class _CrystalPreview extends StatelessWidget {
  const _CrystalPreview({required this.tall});

  final bool tall;

  @override
  Widget build(BuildContext context) {
    final columns = tall ? 8 : 14;
    final rows = tall ? 13 : 5;
    final tiles = <CrystalTile>[
      for (final cell in CrystalShape.peak.cells)
        (x: 1 + cell.x, y: cell.y + (tall ? 2 : 0), shape: CrystalShape.peak),
      for (final cell in CrystalShape.beam.cells)
        (
          x: columns - 4 + cell.x,
          y: rows - 3 + cell.y,
          shape: CrystalShape.beam
        ),
      for (final cell in CrystalShape.bend.cells)
        (
          x: columns ~/ 2 - 1 + cell.x,
          y: rows - 2 + cell.y,
          shape: CrystalShape.bend
        ),
      for (final cell in CrystalShape.hook.cells)
        (x: cell.x, y: rows - 2 + cell.y, shape: CrystalShape.hook),
      for (final cell in CrystalShape.pair.cells)
        (x: columns - 3 + cell.x, y: rows - 1, shape: CrystalShape.pair),
    ];

    return ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: columns / rows,
        child: _BoardFrame(
            child: CustomPaint(
                painter:
                    CrystalMosaic(columns: columns, rows: rows, tiles: tiles))),
      ),
    );
  }
}
