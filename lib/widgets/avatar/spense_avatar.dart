import 'package:flutter/material.dart';
import '../../utils/theme.dart';

enum AvatarMood { thriving, steady, cautious, stressed }

extension AvatarMoodData on AvatarMood {
  Color get color {
    switch (this) {
      case AvatarMood.thriving: return SpenseColors.moodThriving;
      case AvatarMood.steady: return SpenseColors.moodSteady;
      case AvatarMood.cautious: return SpenseColors.moodCautious;
      case AvatarMood.stressed: return SpenseColors.moodStressed;
    }
  }

  double get moodValue {
    switch (this) {
      case AvatarMood.thriving: return 1.0;
      case AvatarMood.steady: return 0.66;
      case AvatarMood.cautious: return 0.33;
      case AvatarMood.stressed: return 0.0;
    }
  }

  String greeting(String name) {
    switch (this) {
      case AvatarMood.thriving: return "You're crushing it, $name!";
      case AvatarMood.steady: return "Looking good, $name";
      case AvatarMood.cautious: return "Spending's picking up, $name";
      case AvatarMood.stressed: return "Heavy week, $name";
    }
  }
}

class SpenseAvatar extends StatefulWidget {
  final AvatarMood mood;
  final double size;

  const SpenseAvatar({
    super.key,
    this.mood = AvatarMood.steady,
    this.size = 80,
  });

  @override
  State<SpenseAvatar> createState() => _SpenseAvatarState();
}

class _SpenseAvatarState extends State<SpenseAvatar>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _moodAnimation;
  late Animation<Color?> _colorAnimation;

  AvatarMood _previousMood = AvatarMood.steady;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _previousMood = widget.mood;
    _moodAnimation = AlwaysStoppedAnimation(widget.mood.moodValue);
    _colorAnimation = AlwaysStoppedAnimation(widget.mood.color);
  }

  @override
  void didUpdateWidget(SpenseAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mood != widget.mood) {
      _previousMood = oldWidget.mood;
      _moodAnimation = Tween<double>(
        begin: _previousMood.moodValue,
        end: widget.mood.moodValue,
      ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));
      _colorAnimation = ColorTween(
        begin: _previousMood.color,
        end: widget.mood.color,
      ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(
          size: Size(widget.size, widget.size),
          painter: _SpenseAvatarPainter(
            moodValue: _moodAnimation.value,
            moodColor: _colorAnimation.value ?? widget.mood.color,
          ),
        );
      },
    );
  }
}

class _SpenseAvatarPainter extends CustomPainter {
  final double moodValue;
  final Color moodColor;

  _SpenseAvatarPainter({
    required this.moodValue,
    required this.moodColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;

    _drawGlow(canvas, center, r);
    _drawHead(canvas, center, r);
    _drawEyes(canvas, center, r);
    _drawEyebrows(canvas, center, r);
    _drawMouth(canvas, center, r);
    if (moodValue > 0.7) _drawBlush(canvas, center, r);
  }

  void _drawGlow(Canvas canvas, Offset center, double r) {
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          moodColor.withOpacity(0.25),
          moodColor.withOpacity(0.08),
          moodColor.withOpacity(0.0),
        ],
        stops: const [0.0, 0.6, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: r));
    canvas.drawCircle(center, r, paint);
  }

  void _drawHead(Canvas canvas, Offset center, double r) {
    final headR = r * 0.78;
    final paint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.3, -0.4),
        radius: 0.9,
        colors: [
          Color.lerp(SpenseColors.avatarSkin, moodColor.withOpacity(0.15), 0.2)!,
          Color.lerp(SpenseColors.avatarSkinShadow, moodColor.withOpacity(0.2), 0.2)!,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: headR));
    canvas.drawCircle(center, headR, paint);

    final outline = Paint()
      ..color = moodColor.withOpacity(0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.025;
    canvas.drawCircle(center, headR, outline);
  }

  void _drawEyes(Canvas canvas, Offset center, double r) {
    final eyeR = r * 0.12;
    final eyeY = center.dy - r * 0.08;
    final gap = r * 0.22;
    final leftEye = Offset(center.dx - gap, eyeY);
    final rightEye = Offset(center.dx + gap, eyeY);

    final whitePaint = Paint()..color = Colors.white;
    final pupilPaint = Paint()..color = SpenseColors.avatarFeature;
    final highlightPaint = Paint()..color = Colors.white;

    for (final eyeCenter in [leftEye, rightEye]) {
      final squint = moodValue < 0.3 ? 0.75 : 1.0;
      canvas.drawOval(
        Rect.fromCenter(
          center: eyeCenter,
          width: eyeR * 2,
          height: eyeR * 2.2 * squint,
        ),
        whitePaint,
      );

      final pupilR = eyeR * 0.55;
      canvas.drawCircle(eyeCenter, pupilR, pupilPaint);

      final hlR = pupilR * 0.4;
      canvas.drawCircle(
        Offset(eyeCenter.dx - pupilR * 0.3, eyeCenter.dy - pupilR * 0.3),
        hlR,
        highlightPaint,
      );
    }
  }

  void _drawEyebrows(Canvas canvas, Offset center, double r) {
    final paint = Paint()
      ..color = SpenseColors.avatarFeature
      ..strokeWidth = r * 0.035
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final eyeY = center.dy - r * 0.08;
    final browY = eyeY - r * 0.2;
    final browLen = r * 0.14;
    final gap = r * 0.22;

    // Inner end rises when worried (low moodValue)
    final lift = (1 - moodValue) * r * 0.06;

    // Left eyebrow
    canvas.drawLine(
      Offset(center.dx - gap - browLen, browY),
      Offset(center.dx - gap + browLen, browY - lift),
      paint,
    );
    // Right eyebrow
    canvas.drawLine(
      Offset(center.dx + gap - browLen, browY - lift),
      Offset(center.dx + gap + browLen, browY),
      paint,
    );
  }

  void _drawMouth(Canvas canvas, Offset center, double r) {
    final paint = Paint()
      ..color = SpenseColors.avatarFeature
      ..strokeWidth = r * 0.035
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final mouthY = center.dy + r * 0.25;
    final mouthW = r * 0.3;
    final curve = (moodValue - 0.3) * r * 0.2;

    final path = Path()
      ..moveTo(center.dx - mouthW, mouthY)
      ..quadraticBezierTo(center.dx, mouthY + curve, center.dx + mouthW, mouthY);
    canvas.drawPath(path, paint);
  }

  void _drawBlush(Canvas canvas, Offset center, double r) {
    final opacity = ((moodValue - 0.7) / 0.3) * 0.3;
    final blushPaint = Paint()..color = const Color(0xFFFF9999).withOpacity(opacity);
    final eyeY = center.dy - r * 0.08;
    final gap = r * 0.22;
    final blushY = eyeY + r * 0.18;

    for (final dx in [center.dx - gap - r * 0.06, center.dx + gap + r * 0.06]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(dx, blushY),
          width: r * 0.14,
          height: r * 0.07,
        ),
        blushPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_SpenseAvatarPainter old) =>
      old.moodValue != moodValue || old.moodColor != moodColor;
}
