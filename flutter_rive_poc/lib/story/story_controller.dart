// State machine inputs are deprecated in favour of data binding, but they are
// what StorySM exposes today. Migrating to a view model is a follow-up.
// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:rive/rive.dart' as rive;

/// The rounds of the story, in the order of the Rafi Tone demo video.
/// `value` is what the `round` input of StorySM expects.
enum StoryRound {
  intro(0, 'Welcome', ''),
  meadow(1, 'Meadow', 'Breathe slowly with Rafi'),
  meadowDeer(2, 'Meadow', 'The deer wants to play - breathe again'),
  ocean(3, 'Ocean', 'The fish are watching - slow breaths'),
  sky(4, 'Sky', 'Up in the clouds - keep breathing'),
  oceanDolphins(5, 'Ocean', 'Dolphins! Breathe with Rafi'),
  reunion(6, 'Meadow', 'All the friends are here - last ring!'),
  finale(7, 'Rainbow', 'You did it!');

  const StoryRound(this.value, this.world, this.prompt);
  final int value;
  final String world;
  final String prompt;

  static const int breathingRounds = 6;
  StoryRound? get next => value < 7 ? StoryRound.values[value + 1] : null;
}

/// What the child can do right now.
enum StoryPhase { watching, breathing, finale }

/// Drives the `Story` artboard / `StorySM` state machine in rafi_tone_game.riv.
///
/// The Rive file plays every cinematic beat by itself (intro, drop-in, wave,
/// spacer up, close-up, burst + bubble, medal, animals, jet-out). Flutter only:
///   * sets `round` (0 intro .. 1-6 breathing rounds .. 7 finale) and fires `go`
///     while the screen is covered by the sky wipe,
///   * counts breaths into `dots` (0..12) and fires `puff` per breath,
///   * fires `complete` when the ring is full.
/// Events back from Rive: onBreatheReady, onRoundDone, onFinale.
class StoryController extends ChangeNotifier {
  StoryController(this._riveController) {
    final sm = _riveController.stateMachine;
    _round = _require(sm.number('round'), 'round');
    _dots = _require(sm.number('dots'), 'dots');
    _go = _require(sm.trigger('go'), 'go');
    _puff = _require(sm.trigger('puff'), 'puff');
    _complete = _require(sm.trigger('complete'), 'complete');
    sm.addEventListener(_onRiveEvent);
    _round.value = 0; // the intro plays on its own from the entry state
  }

  /// Dots in the breathing ring. Each breath (tap, or 0.4 s of holding) fills one.
  static const int dotsPerRing = 12;
  static const Duration holdTick = Duration(milliseconds: 400);

  final rive.RiveWidgetController _riveController;
  late final rive.NumberInput _round;
  late final rive.NumberInput _dots;
  late final rive.TriggerInput _go;
  late final rive.TriggerInput _puff;
  late final rive.TriggerInput _complete;

  StoryRound _current = StoryRound.intro;
  StoryPhase _phase = StoryPhase.watching;
  int _filled = 0;
  int _medals = 0;
  Timer? _holdTimer;
  Timer? _goTimer;
  Timer? _medalTimer;
  bool _disposed = false;

  StoryRound get round => _current;
  StoryPhase get phase => _phase;
  int get filled => _filled;
  int get medals => _medals;
  bool get canBreathe => _phase == StoryPhase.breathing;
  double get progress => _filled / dotsPerRing;

  static T _require<T>(T? input, String name) {
    if (input == null) {
      throw StateError('Rive input "$name" not found in StorySM. '
          'Check the .riv was exported from the current story.rml.');
    }
    return input;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _onRiveEvent(rive.Event event) {
    switch (event.name) {
      case 'onBreatheReady':
        _phase = StoryPhase.breathing;
        _notify();
      case 'onRoundDone':
        _startNext();
      case 'onFinale':
        // Let the dance and the star play for a moment before the buttons appear.
        _goTimer?.cancel();
        _goTimer = Timer(const Duration(milliseconds: 2500), () {
          _phase = StoryPhase.finale;
          _notify();
        });
    }
  }

  /// Called while the sky wipe covers the screen: switch world, then go.
  void _startNext() {
    final next = _current.next;
    if (next == null) return;
    _current = next;
    _filled = 0;
    _dots.value = 0;
    _round.value = next.value.toDouble();
    _phase = StoryPhase.watching;
    _notify();
    _goTimer?.cancel();
    _goTimer = Timer(const Duration(milliseconds: 350), () {
      if (!_disposed) _go.fire();
    });
  }

  /// One breath: fills the next dot and puffs mist from the inhaler.
  void breathe() {
    if (!canBreathe) return;
    _filled++;
    _dots.value = _filled.toDouble();
    _puff.fire();
    if (_filled >= dotsPerRing) {
      stopHold();
      _phase = StoryPhase.watching;
      _complete.fire();
      // The medal reaches the counter about 2.6 s into the reward.
      _medalTimer?.cancel();
      _medalTimer = Timer(const Duration(milliseconds: 4200), () {
        _medals++;
        _notify();
      });
    }
    _notify();
  }

  /// Hold-to-breathe: one dot now and one every [holdTick] while held.
  void startHold() {
    stopHold();
    breathe();
    _holdTimer = Timer.periodic(holdTick, (_) => breathe());
  }

  void stopHold() {
    _holdTimer?.cancel();
    _holdTimer = null;
  }

  @override
  void dispose() {
    _disposed = true;
    stopHold();
    _goTimer?.cancel();
    _medalTimer?.cancel();
    _riveController.stateMachine.removeEventListener(_onRiveEvent);
    _round.dispose();
    _dots.dispose();
    _go.dispose();
    _puff.dispose();
    _complete.dispose();
    super.dispose();
  }
}
