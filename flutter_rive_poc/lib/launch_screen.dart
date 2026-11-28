import 'package:flutter/material.dart';
import 'package:rive/rive.dart' as rive;

import 'game/game_screen.dart';
import 'story/story_screen.dart';

/// First screen: choose the animation demo (3 buttons) or the story mode.
class LaunchScreen extends StatelessWidget {
  const LaunchScreen({super.key, required this.riveFactory});

  final rive.Factory riveFactory;

  void _open(BuildContext context, Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF4FC3F7), Color(0xFFB3E5FC), Color(0xFF9CCC65)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Rafi Tone',
                    style: TextStyle(fontSize: 48, fontWeight: FontWeight.w900, color: Colors.white, shadows: [
                      Shadow(blurRadius: 8, color: Colors.black26, offset: Offset(0, 3)),
                    ])),
                const Text('Breathe with Rafi the robot',
                    style: TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.w600)),
                const SizedBox(height: 32),
                Wrap(
                  spacing: 24,
                  runSpacing: 16,
                  alignment: WrapAlignment.center,
                  children: [
                    _ModeCard(
                      icon: Icons.smart_toy,
                      title: 'Animation demo',
                      subtitle: 'Robot gesture, inhaler + whistle,\nanimal reactions',
                      color: const Color(0xFFE53935),
                      onTap: () => _open(context, GameScreen(riveFactory: riveFactory)),
                    ),
                    _ModeCard(
                      icon: Icons.auto_stories,
                      title: 'Story',
                      subtitle: 'Meadow, Ocean, Sky and\nthe Rainbow finale',
                      color: const Color(0xFF7E57C2),
                      onTap: () => _open(context, StoryScreen(riveFactory: riveFactory)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 6,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: onTap,
        child: SizedBox(
          width: 280,
          height: 200,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(radius: 34, backgroundColor: color, child: Icon(icon, size: 36, color: Colors.white)),
              const SizedBox(height: 12),
              Text(title, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: color)),
              const SizedBox(height: 4),
              Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: Colors.black54)),
            ],
          ),
        ),
      ),
    );
  }
}
