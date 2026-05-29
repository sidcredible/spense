import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Animated button wrapper with press-scale (Squash & Stretch principle).
/// 100ms ease-out for snappy feel; scaleY 0.96 on press.
class PressableScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double pressScale;
  final bool haptic;

  const PressableScale({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.pressScale = 0.96,
    this.haptic = true,
  });

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      reverseDuration: const Duration(milliseconds: 200),
    );
    _scale = Tween(begin: 1.0, end: widget.pressScale).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOut, reverseCurve: Curves.elasticOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _onTapDown(_) => _ctrl.forward();

  void _onTapUp(_) {
    _ctrl.reverse();
    if (widget.haptic) HapticFeedback.lightImpact();
    widget.onTap?.call();
  }

  void _onTapCancel() => _ctrl.reverse();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      onLongPress: widget.onLongPress,
      child: ScaleTransition(scale: _scale, child: widget.child),
    );
  }
}

/// Staggered slide-fade animation for list items (Follow Through principle).
class StaggeredSlideIn extends StatelessWidget {
  final int index;
  final Widget child;
  final Duration delay;
  final Duration duration;
  final Offset beginOffset;

  const StaggeredSlideIn({
    super.key,
    required this.index,
    required this.child,
    this.delay = const Duration(milliseconds: 50),
    this.duration = const Duration(milliseconds: 350),
    this.beginOffset = const Offset(0, 0.15),
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: duration + delay * index,
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        final clamped = ((value - (delay.inMilliseconds * index / (duration.inMilliseconds + delay.inMilliseconds * index))))
            .clamp(0.0, 1.0);
        return Opacity(
          opacity: clamped,
          child: Transform.translate(
            offset: Offset(
              beginOffset.dx * (1 - clamped) * 30,
              beginOffset.dy * (1 - clamped) * 30,
            ),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// Animated counter that smoothly transitions between values (Slow In/Out).
class AnimatedCount extends StatelessWidget {
  final double value;
  final TextStyle? style;
  final String Function(double) formatter;

  const AnimatedCount({
    super.key,
    required this.value,
    this.style,
    required this.formatter,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: value),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (context, val, _) => Text(formatter(val), style: style),
    );
  }
}

/// Spring-style scale animation for elements that appear (Anticipation + Follow Through).
class SpringIn extends StatelessWidget {
  final Widget child;
  final Duration duration;
  final Duration delay;

  const SpringIn({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 500),
    this.delay = Duration.zero,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: duration + delay,
      curve: Curves.elasticOut,
      builder: (context, value, child) {
        final clamped = delay == Duration.zero
            ? value
            : ((value - delay.inMilliseconds / (duration.inMilliseconds + delay.inMilliseconds)))
                .clamp(0.0, 1.0);
        return Transform.scale(
          scale: clamped,
          child: Opacity(opacity: clamped.clamp(0.0, 1.0), child: child),
        );
      },
      child: child,
    );
  }
}

/// Smooth page route with slide + fade (Staging principle).
class SpensePageRoute<T> extends PageRouteBuilder<T> {
  final Widget page;

  SpensePageRoute({required this.page})
      : super(
          pageBuilder: (_, __, ___) => page,
          transitionDuration: const Duration(milliseconds: 300),
          reverseTransitionDuration: const Duration(milliseconds: 250),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final slide = Tween(
              begin: const Offset(0.05, 0),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));

            final fade = CurvedAnimation(parent: animation, curve: Curves.easeOut);

            return SlideTransition(
              position: slide,
              child: FadeTransition(opacity: fade, child: child),
            );
          },
        );
}
