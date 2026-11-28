import 'package:flutter/material.dart';
import 'package:rive/rive.dart' as rive;

import 'rafi_game_controller.dart';

const _rivAsset = 'assets/rive/rafi_tone_game.riv';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.riveFactory});

  final rive.Factory riveFactory;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  rive.File? _file;
  rive.RiveWidgetController? _riveController;
  RafiGameController? _game;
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
      // Artboard "Game", state machine "GameSM" (the file's defaults).
      final controller = rive.RiveWidgetController(
        file,
        artboardSelector: rive.ArtboardSelector.byName('Game'),
        stateMachineSelector: rive.StateMachineSelector.byName('GameSM'),
      );
      final game = RafiGameController(controller);
      if (!mounted) {
        game.dispose();
        controller.dispose();
        file.dispose();
        return;
      }
      setState(() {
        _file = file;
        _riveController = controller;
        _game = game;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  void dispose() {
    _game?.dispose();
    _riveController?.dispose();
    _file?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _riveController;
    final game = _game;
    return Scaffold(
      backgroundColor: Colors.black,
      body: switch ((controller, game, _error)) {
        (_, _, final Object e) => _ErrorView(error: e),
        (final rive.RiveWidgetController c, final RafiGameController g, _) => Stack(
            fit: StackFit.expand,
            children: [
              // Fill the screen; the scene keeps its centre (characters) in view.
              rive.RiveWidget(controller: c, fit: rive.Fit.cover),
              _ControlPanel(game: g),
            ],
          ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _ControlPanel extends StatelessWidget {
  const _ControlPanel({required this.game});

  final RafiGameController game;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: game,
      builder: (context, _) => SafeArea(
        child: Stack(
          children: [
            // Scene picker (top-left)
            Positioned(
              left: 12,
              top: 8,
              child: SegmentedButton<GameScene>(
                showSelectedIcon: false,
                segments: [
                  for (final s in GameScene.values) ButtonSegment(value: s, label: Text(s.label)),
                ],
                selected: {game.scene},
                onSelectionChanged: game.busy ? null : (s) => game.setScene(s.first),
                style: SegmentedButton.styleFrom(backgroundColor: Colors.white70),
              ),
            ),
            // Status (top-right)
            Positioned(
              right: 12,
              top: 8,
              child: Chip(
                avatar: game.busy
                    ? const SizedBox.square(dimension: 14, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.check_circle, size: 18, color: Colors.green),
                label: Text(game.status),
              ),
            ),
            // The three demo buttons (bottom-centre)
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Wrap(
                  spacing: 12,
                  children: [
                    _ActionButton(
                      icon: Icons.waving_hand,
                      label: '1. Robot gesture',
                      onPressed: game.busy ? null : game.robotGesture,
                    ),
                    _ActionButton(
                      icon: Icons.air,
                      label: '2. Inhaler + whistle',
                      onPressed: game.busy ? null : game.inhalerAndWhistle,
                    ),
                    _ActionButton(
                      icon: Icons.music_note,
                      label: '3. Whistle detected',
                      onPressed: game.busy ? null : game.whistleDetected,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.icon, required this.label, required this.onPressed});

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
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
          'Could not load the Rive game:\n$error\n\n'
          'Run _ref\\export_riv.ps1 in the Rive project to create '
          'assets/rive/rafi_tone_game.riv.',
          style: const TextStyle(color: Colors.white),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
