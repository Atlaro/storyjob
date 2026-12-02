// lib/core/widgets/subtle_confetti_burst.dart
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/theme/storyjob_theme.dart';

class SubtleConfettiController extends ChangeNotifier {
  int _burstCounter = 0;
  int get burstCounter => _burstCounter;

  void celebrate({bool haptic = true}) {
    if (haptic) {
      HapticFeedback.lightImpact();
    }
    _burstCounter++;
    notifyListeners();
  }
}

/// Sanfter, unterbewusst wahrnehmbarer Konfetti- & Lichtfunken-Impuls
/// bei Begegnungen zwischen Talent & Team sowie bei Erledigungen.
class SubtleConfettiOverlay extends StatefulWidget {
  final SubtleConfettiController controller;
  final Widget child;
  final int particleCount;
  final Duration duration;

  const SubtleConfettiOverlay({
    super.key,
    required this.controller,
    required this.child,
    this.particleCount = 26,
    this.duration = const Duration(milliseconds: 1150),
  });

  @override
  State<SubtleConfettiOverlay> createState() => _SubtleConfettiOverlayState();
}

class _SubtleConfettiOverlayState extends State<SubtleConfettiOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late List<_ConfettiParticle> _particles;
  int _lastSeenBurst = 0;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    _particles = _generateParticles(seed: 1);
    widget.controller.addListener(_onControllerTriggered);
  }

  @override
  void didUpdateWidget(covariant SubtleConfettiOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerTriggered);
      widget.controller.addListener(_onControllerTriggered);
    }
  }

  void _onControllerTriggered() {
    if (!mounted) return;
    if (widget.controller.burstCounter != _lastSeenBurst) {
      _lastSeenBurst = widget.controller.burstCounter;
      setState(() {
        _particles = _generateParticles(seed: _lastSeenBurst);
      });
      _animController.forward(from: 0.0);
    }
  }

  List<_ConfettiParticle> _generateParticles({required int seed}) {
    final rng = math.Random(seed * 7919);
    const palette = [
      StoryJobTheme.cyanAccent,
      StoryJobTheme.primaryViolet,
      StoryJobTheme.pinkMagenta,
      Colors.white,
    ];

    return List.generate(widget.particleCount, (index) {
      final angle = -math.pi * (0.12 + rng.nextDouble() * 0.76);
      final speed = 0.22 + rng.nextDouble() * 0.58;
      return _ConfettiParticle(
        originX: 0.25 + rng.nextDouble() * 0.50,
        originY: 0.30 + rng.nextDouble() * 0.25,
        vx: math.cos(angle) * speed,
        vy: math.sin(angle) * speed - 0.14,
        size: 4.5 + rng.nextDouble() * 5.0,
        rotationSpeed: (rng.nextDouble() - 0.5) * 8.0,
        color: palette[index % palette.length].withValues(alpha: 0.78),
        isCircle: index % 3 == 0,
      );
    });
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerTriggered);
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _animController,
              builder: (context, _) {
                if (!_animController.isAnimating &&
                    _animController.value == 0.0) {
                  return const SizedBox.shrink();
                }
                return CustomPaint(
                  painter: _SubtleConfettiPainter(
                    particles: _particles,
                    progress: _animController.value,
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _ConfettiParticle {
  final double originX;
  final double originY;
  final double vx;
  final double vy;
  final double size;
  final double rotationSpeed;
  final Color color;
  final bool isCircle;

  const _ConfettiParticle({
    required this.originX,
    required this.originY,
    required this.vx,
    required this.vy,
    required this.size,
    required this.rotationSpeed,
    required this.color,
    required this.isCircle,
  });
}

class _SubtleConfettiPainter extends CustomPainter {
  final List<_ConfettiParticle> particles;
  final double progress;

  const _SubtleConfettiPainter({
    required this.particles,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final eased = Curves.easeOutCubic.transform(progress);
    final fade = (1.0 - Curves.easeIn.transform(progress)).clamp(0.0, 1.0);

    for (final p in particles) {
      final dx = p.originX * size.width + p.vx * size.width * eased;
      final gravityPull = 0.28 * size.height * (progress * progress);
      final dy =
          p.originY * size.height + p.vy * size.height * eased + gravityPull;

      final paint = Paint()
        ..color = p.color.withValues(alpha: p.color.a * fade)
        ..style = PaintingStyle.fill;

      canvas.save();
      canvas.translate(dx, dy);
      canvas.rotate(p.rotationSpeed * eased);

      if (p.isCircle) {
        canvas.drawCircle(Offset.zero, p.size * 0.55, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: p.size * 1.25,
              height: p.size * 0.65,
            ),
            const Radius.circular(2),
          ),
          paint,
        );
      }

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _SubtleConfettiPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.particles != particles;
  }
}
