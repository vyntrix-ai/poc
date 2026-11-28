import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:rive/rive.dart' as rive;

import 'story_controller.dart';

// Same .riv as the animation demo (artboard "Story"); built by game_assets/_ref/export_riv.ps1.
const _rivAsset = 'assets/rive/rafi_tone_game.riv';

/// Story mode, following the Rafi Tone demo video from intro to finale:
/// intro at the Flexicare sign, six breathing rounds (Meadow, Meadow, Ocean,
/// Sky, Ocean, Meadow reunion) and the Rainbow finale.
class StoryScreen extends StatefulWidget {
  const StoryScreen({super.key, required this.riveFactory});

  final rive.Factory riveFactory;

  @override
  State<StoryScreen> createState() => _StoryScreenState();
}

class _StoryScreenState extends State<StoryScreen> {
  rive.File? _file;
  rive.RiveWidgetController? _riveController;
  StoryController? _story;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final file = await rive.File.asset(_rivAsset, riveFactory: widget.riveFactory);
      if (file == null) throw StateError('Could not decode $_rivAsset');
      final controller = rive.RiveWidgetController(
        file,
        artboardSelector: rive.ArtboardSelector.byName('Story'),
        stateMachineSelector: rive.StateMachineSelector.byName('StorySM'),
      );
      final story = StoryController(controller);
      if (!mounted) {
        story.dispose();
        controller.dispose();
        file.dispose();
        return;
      }
      setState(() {
        _file = file;
        _riveController = controller;
        _story = story;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  void dispose() {
    _story?.dispose();
    _riveController?.dispose();
    _file?.dispose();
    super.dispose();
  }

  void _restart() {
    Navigator.of(context).pushReplacement(PageRouteBuilder<void>(
      pageBuilder: (_, __, ___) => StoryScreen(riveFactory: widget.riveFactory),
      transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final controller = _riveController;
    final story = _story;
    return Scaffold(
      backgroundColor: const Color(0xFF3F5FA8),
      body: switch ((controller, story, _error)) {
        (_, _, final Object e) => _ErrorView(error: e),
        (final rive.RiveWidgetController c, final StoryController s, _) => Stack(
            fit: StackFit.expand,
            children: [
              rive.RiveWidget(controller: c, fit: rive.Fit.cover),
              _StoryHud(story: s, onRestart: _restart),
            ],
          ),
        _ => const Center(child: CircularProgressIndicator(color: Colors.white)),
      },
    );
  }
}

class _StoryHud extends StatelessWidget {
  const _StoryHud({required this.story, required this.onRestart});

  final StoryController story;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: story,
      builder: (context, _) {
        final r = story.round;
        final inRounds = r != StoryRound.intro && r != StoryRound.finale;
        return SafeArea(
          minimum: const EdgeInsets.all(12),
          child: Stack(
            children: [
              // Back + round chip (top-left)
              Positioned(
                left: 0,
                top: 0,
                child: Row(
                  children: [
                    _Glass(
                      padding: EdgeInsets.zero,
                      child: IconButton(
                        icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    AnimatedOpacity(
                      duration: const Duration(milliseconds: 300),
                      opacity: inRounds ? 1 : 0,
                      child: _Glass(
                        child: Text(
                          'Round ${r.value.clamp(1, StoryRound.breathingRounds)} of ${StoryRound.breathingRounds}  ·  ${r.world}',
                          style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Medal tray (top-right). The medal in the animation flies here.
              Positioned(
                right: 0,
                top: 0,
                child: _Glass(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < StoryRound.breathingRounds; i++)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: _MedalDot(earned: i < story.medals),
                        ),
                    ],
                  ),
                ),
              ),
              // Prompt (bottom-centre) while breathing
              Align(
                alignment: Alignment.bottomCenter,
                child: AnimatedSlide(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                  offset: story.canBreathe ? Offset.zero : const Offset(0, 1.6),
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 250),
                    opacity: story.canBreathe ? 1 : 0,
                    child: _Glass(
                      child: Text(r.prompt,
                          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ),
              ),
              // Breathe button (bottom-right, thumb reach in landscape)
              Positioned(
                right: 8,
                bottom: 4,
                child: AnimatedScale(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutBack,
                  scale: story.canBreathe ? 1 : 0,
                  child: _BreatheButton(story: story),
                ),
              ),
              // Finale actions
              if (story.phase == StoryPhase.finale)
                Align(
                  alignment: Alignment.bottomCenter,
                  child: _FadeIn(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FilledButton.icon(
                          onPressed: onRestart,
                          icon: const Icon(Icons.replay_rounded),
                          label: const Text('Play again'),
                          style: _bigButton(const Color(0xFFE53935)),
                        ),
                        const SizedBox(width: 16),
                        FilledButton.tonalIcon(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.home_rounded),
                          label: const Text('Home'),
                          style: _bigButton(Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  static ButtonStyle _bigButton(Color bg) => FilledButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: bg == Colors.white ? const Color(0xFFE53935) : Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
        textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        shape: const StadiumBorder(),
        elevation: 6,
      );
}

/// Tap for one breath, or hold to keep breathing (one dot every 0.4 s).
/// The ring around the button mirrors the 12 dots around the spacer.
class _BreatheButton extends StatefulWidget {
  const _BreatheButton({required this.story});

  final StoryController story;

  @override
  State<_BreatheButton> createState() => _BreatheButtonState();
}

class _BreatheButtonState extends State<_BreatheButton> {
  bool _down = false;

  void _set(bool v) => setState(() => _down = v);

  @override
  Widget build(BuildContext context) {
    final s = widget.story;
    return GestureDetector(
      onTapDown: (_) {
        _set(true);
        s.startHold();
      },
      onTapUp: (_) {
        _set(false);
        s.stopHold();
      },
      onTapCancel: () {
        _set(false);
        s.stopHold();
      },
      child: AnimatedScale(
        duration: const Duration(milliseconds: 120),
        scale: _down ? 0.92 : 1,
        child: SizedBox.square(
          dimension: 150,
          child: CustomPaint(
            painter: _DotRingPainter(filled: s.filled, total: StoryController.dotsPerRing),
            child: Center(
              child: Container(
                width: 112,
                height: 112,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF4FC3F7), Color(0xFF0288D1)],
                  ),
                  boxShadow: [BoxShadow(blurRadius: 16, color: Color(0x66000000), offset: Offset(0, 6))],
                ),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.air_rounded, color: Colors.white, size: 38),
                    Text('Breathe',
                        style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DotRingPainter extends CustomPainter {
  _DotRingPainter({required this.filled, required this.total});

  final int filled;
  final int total;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 9;
    for (var i = 0; i < total; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / total;
      final p = c + Offset(math.cos(a), math.sin(a)) * r;
      final on = i < filled;
      if (on) canvas.drawCircle(p, 10, Paint()..color = const Color(0x66FFD600));
      canvas.drawCircle(p, on ? 7 : 5, Paint()..color = on ? const Color(0xFFFFD600) : const Color(0xCCFFFFFF));
    }
  }

  @override
  bool shouldRepaint(_DotRingPainter old) => old.filled != filled;
}

class _MedalDot extends StatelessWidget {
  const _MedalDot({required this.earned});

  final bool earned;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutBack,
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: earned ? const Color(0xFFFFC107) : Colors.white24,
        border: Border.all(color: earned ? const Color(0xFFFF8F00) : Colors.white38, width: 2.5),
      ),
      child: Icon(Icons.star_rounded, size: 20, color: earned ? Colors.white : Colors.white38),
    );
  }
}

class _Glass extends StatelessWidget {
  const _Glass({required this.child, this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 10)});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: const Color(0x55102040),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white24),
      ),
      child: child,
    );
  }
}

class _FadeIn extends StatelessWidget {
  const _FadeIn({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOut,
      builder: (_, v, c) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 30 * (1 - v)), child: c)),
      child: Padding(padding: const EdgeInsets.only(bottom: 12), child: child),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'Could not load the story:\n$error\n\n'
          'Run _ref\\export_riv.ps1 in game_assets to rebuild '
          'assets/rive/rafi_tone_game.riv.',
          style: const TextStyle(color: Colors.white),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
