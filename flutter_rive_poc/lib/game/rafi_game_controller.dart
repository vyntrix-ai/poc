// State machine inputs are deprecated in favour of data binding, but they are
// what GameSM exposes today. Migrating to a view model is a follow-up.
// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:rive/rive.dart' as rive;

/// Breath stages, mirroring `BreathStage` in the POC game_engine.dart.
/// The numeric value is what the Rive state machine input `breathStage` expects.
enum BreathStage {
  start(0),
  partialInhale(1),
  fullInhale(2),
  continuedInhale(3),
  exhaling(4);

  const BreathStage(this.value);
  final double value;
}

/// Scenes in the Rive file (input `scene`).
enum GameScene {
  forest(1, 'Forest'),
  jungle(2, 'Jungle'),
  night(3, 'Night');

  const GameScene(this.value, this.label);
  final double value;
  final String label;
}

/// Thin wrapper around the `GameSM` state machine in rafi_tone_game.riv.
///
/// Inputs (names must match the .riv exactly):
///   scene (number 1..3), breathStage (number 0..4), breathCount (number 0..5),
///   idle (bool), success (trigger), noise (trigger).
/// Events reported back: onSceneReady, onSuccessDone, onFailureDone.
class RafiGameController extends ChangeNotifier {
  RafiGameController(this._riveController) {
    final sm = _riveController.stateMachine;
    _scene = _require(sm.number('scene'), 'scene');
    _breathStage = _require(sm.number('breathStage'), 'breathStage');
    _breathCount = _require(sm.number('breathCount'), 'breathCount');
    _idle = _require(sm.boolean('idle'), 'idle');
    _success = _require(sm.trigger('success'), 'success');
    _noise = _require(sm.trigger('noise'), 'noise');
    sm.addEventListener(_onRiveEvent);
  }

  final rive.RiveWidgetController _riveController;
  late final rive.NumberInput _scene;
  late final rive.NumberInput _breathStage;
  late final rive.NumberInput _breathCount;
  late final rive.BooleanInput _idle;
  late final rive.TriggerInput _success;
  late final rive.TriggerInput _noise;

  /// Bumped whenever a new action starts, so an older timed sequence stops.
  int _run = 0;
  bool _busy = false;
  String _status = 'Ready';
  GameScene _currentScene = GameScene.forest;

  bool get busy => _busy;
  String get status => _status;
  GameScene get scene => _currentScene;

  static T _require<T>(T? input, String name) {
    if (input == null) {
      throw StateError('Rive input "$name" not found in GameSM. '
          'Check the .riv was exported from the current scene.rml.');
    }
    return input;
  }

  void setScene(GameScene scene) {
    _currentScene = scene;
    _scene.value = scene.value;
    _setStatus('Scene: ${scene.label}');
  }

  /// Button 1: the robot waves hello (state machine `idle` = true).
  Future<void> robotGesture() async {
    final run = _begin('Robot waves hello');
    _breathStage.value = BreathStage.start.value;
    _idle.value = true;
    await _wait(const Duration(milliseconds: 3200), run);
    if (!_isCurrent(run)) return;
    _idle.value = false;
    _end(run, 'Ready');
  }

  /// Button 2: robot lifts the inhaler, puts the mask to its mouth and
  /// whistles, then lowers it - driven through the same breath stages the
  /// whistle detector produces. When the whistle starts (stage 3) the animal
  /// is startled, flinches and gallops away; it walks back in at stage 0.
  Future<void> inhalerAndWhistle() async {
    final run = _begin('Mask up...');
    _idle.value = false;
    const steps = <(BreathStage, int, String)>[
      (BreathStage.partialInhale, 900, 'Mask up...'),
      (BreathStage.fullInhale, 700, 'Breathing in...'),
      (BreathStage.continuedInhale, 2600, 'Whistling! The animal panics and runs'),
      (BreathStage.exhaling, 1300, 'Breathing out'),
    ];
    for (final (stage, ms, label) in steps) {
      if (!_isCurrent(run)) return;
      _breathStage.value = stage.value;
      _setStatus(label);
      await _wait(Duration(milliseconds: ms), run);
    }
    if (!_isCurrent(run)) return;
    _breathStage.value = BreathStage.start.value;
    _breathCount.value = (_breathCount.value + 1).clamp(0, 5);
    _end(run, 'Ready - the animal comes back');
  }

  /// Button 3: a whistle was detected - fire `success`. The robot jumps for
  /// joy and the animal gallops away toward the camera.
  Future<void> whistleDetected() async {
    final run = _begin('Whistle detected!');
    _idle.value = false;
    _breathStage.value = BreathStage.start.value;
    _success.fire();
    // Released by the onSuccessDone event; this is only a safety net.
    await _wait(const Duration(milliseconds: 4500), run);
    if (_isCurrent(run)) _end(run, 'Ready');
  }

  /// Not on a button: noise heard instead of the harmonic whistle.
  void noiseDetected() {
    final run = _begin('Noise - try again');
    _breathStage.value = BreathStage.start.value;
    _noise.fire();
    _wait(const Duration(milliseconds: 4000), run).then((_) {
      if (_isCurrent(run)) _end(run, 'Ready');
    });
  }

  void _onRiveEvent(rive.Event event) {
    switch (event.name) {
      case 'onSuccessDone':
        _end(_run, 'Ready');
      case 'onFailureDone':
        _end(_run, 'Ready');
      case 'onSceneReady':
        break;
    }
  }

  int _begin(String status) {
    _run++;
    _busy = true;
    _setStatus(status);
    return _run;
  }

  void _end(int run, String status) {
    if (!_isCurrent(run)) return;
    _busy = false;
    _setStatus(status);
  }

  bool _isCurrent(int run) => run == _run;

  Future<void> _wait(Duration d, int run) => Future.delayed(d);

  void _setStatus(String s) {
    _status = s;
    notifyListeners();
  }

  @override
  void dispose() {
    _run++; // stop any running sequence
    _riveController.stateMachine.removeEventListener(_onRiveEvent);
    for (final input in <rive.Input>[_scene, _breathStage, _breathCount, _idle, _success, _noise]) {
      input.dispose();
    }
    super.dispose();
  }
}
