import 'dart:math';
import 'package:flutter/material.dart';
import '../services/language_service.dart';

class SpinWheelBanner extends StatefulWidget {
  final VoidCallback onTap;

  const SpinWheelBanner({super.key, required this.onTap});

  @override
  State<SpinWheelBanner> createState() => _SpinWheelBannerState();
}

class _SpinWheelBannerState extends State<SpinWheelBanner> with TickerProviderStateMixin {
  late final AnimationController _spinCtrl;
  late final AnimationController _ledCtrl;
  late final AnimationController _sparkleCtrl;
  late final AnimationController _shimmerCtrl;

  @override
  void initState() {
    super.initState();
    _spinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
    _ledCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..repeat(reverse: true);
    _sparkleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _shimmerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _spinCtrl.dispose();
    _ledCtrl.dispose();
    _sparkleCtrl.dispose();
    _shimmerCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: Padding(
        padding: const EdgeInsets.only(top: 16),
        child: SizedBox(
          height: 122,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Rich multi-stop royal purple -> magenta -> warm amber banner
              Positioned.fill(
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF4C1D95),
                        Color(0xFF6D28D9),
                        Color(0xFF7E22CE),
                        Color(0xFF581C87),
                      ],
                      stops: [0.0, 0.35, 0.7, 1.0],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    border: Border.all(
                      color: const Color(0xFFC084FC).withValues(alpha: 0.55),
                      width: 1.3,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF581C87).withValues(alpha: 0.42),
                        blurRadius: 18,
                        offset: const Offset(0, 7),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      // Glossy top sheen
                      Positioned(
                        top: -30,
                        left: 20,
                        right: 20,
                        child: Container(
                          height: 55,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(40),
                            gradient: LinearGradient(
                              colors: [
                                Colors.white.withValues(alpha: 0.16),
                                Colors.white.withValues(alpha: 0.0),
                              ],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                        ),
                      ),
                      // Warm sunset orange/gold glow along the bottom
                      Positioned(
                        left: 12,
                        bottom: -42,
                        child: Container(
                          width: 195,
                          height: 78,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFFF97316).withValues(alpha: 0.52),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 8,
                        bottom: -36,
                        child: Container(
                          width: 195,
                          height: 82,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFFF59E0B).withValues(alpha: 0.45),
                          ),
                        ),
                      ),
                      // Animated diagonal light-sweep shimmer
                      AnimatedBuilder(
                        animation: _shimmerCtrl,
                        builder: (context, _) {
                          final x = -1.2 + _shimmerCtrl.value * 2.4;
                          return Positioned.fill(
                            child: FractionallySizedBox(
                              widthFactor: 0.45,
                              alignment: Alignment(x, 0),
                              child: Transform.rotate(
                                angle: 0.35,
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.white.withValues(alpha: 0.0),
                                        Colors.white.withValues(alpha: 0.14),
                                        Colors.white.withValues(alpha: 0.0),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      // Animated twinkling stars & confetti
                      Positioned.fill(
                        child: AnimatedBuilder(
                          animation: _sparkleCtrl,
                          builder: (_, __) => CustomPaint(
                            painter: _BannerConfettiPainter(phase: _sparkleCtrl.value),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Left content: Floating Gift Icon + Title + Centered Subtitle & Glowing Spin Now >
              Positioned(
                left: 14,
                top: 10,
                bottom: 10,
                right: 152,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedBuilder(
                          animation: _sparkleCtrl,
                          builder: (context, child) {
                            return Transform.translate(
                              offset: Offset(0, sin(_sparkleCtrl.value * pi) * -2.5),
                              child: child,
                            );
                          },
                          child: Transform.rotate(
                            angle: -0.15,
                            child: const Icon(
                              Icons.card_giftcard_rounded,
                              size: 28,
                              color: Color(0xFFFDE047),
                              shadows: [
                                Shadow(color: Color(0xFFF59E0B), blurRadius: 10),
                                Shadow(color: Colors.black38, blurRadius: 4, offset: Offset(0, 2)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            LanguageService.tr('Spin the Wheel', 'أدر العجلة', 'خولانەوەی چەرخ', 'Çarkı Çevir'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.3,
                              shadows: [Shadow(color: Colors.black38, blurRadius: 5, offset: Offset(0, 2))],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      LanguageService.tr(
                        'Try your luck and win\ncredits & rewards!',
                        'جرب حظك واربح\nرصيداً ومكافآت!',
                        'بەختی خۆت تاقی بکەرەوە و\nخەڵات ببەرەوە!',
                        'Şansını dene ve\nödüller kazan!',
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: const TextStyle(
                        color: Color(0xFFF3E8FF),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        height: 1.22,
                      ),
                    ),
                    const SizedBox(height: 8),
                    AnimatedBuilder(
                      animation: _ledCtrl,
                      builder: (context, child) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6.5),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFFB300), Color(0xFFFF6D00), Color(0xFFEA580C)],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: const Color(0xFFFEF08A), width: 1.4),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFFF8A00).withValues(alpha: 0.4 + _ledCtrl.value * 0.3),
                                blurRadius: 12 + _ledCtrl.value * 5,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: child,
                        );
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            LanguageService.tr('Spin Now', 'أدر الآن', 'ئێستا بیخولێنە', 'Şimdi Çevir'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 3),
                          const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 16),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Right Wheel (pops out above the top edge!) + Golden Aura + Floating Gift Boxes
              Positioned(
                right: 6,
                top: -18,
                bottom: 0,
                child: SizedBox(
                  width: 148,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      // Pulsing golden aura behind the wheel
                      Positioned(
                        top: 4,
                        child: AnimatedBuilder(
                          animation: _ledCtrl,
                          builder: (_, __) => Container(
                            width: 128,
                            height: 128,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFFDE047).withValues(alpha: 0.28 + _ledCtrl.value * 0.22),
                                  blurRadius: 24 + _ledCtrl.value * 6,
                                  spreadRadius: 3,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      // Rotating golden wheel
                      Positioned(
                        top: 0,
                        child: AnimatedBuilder(
                          animation: Listenable.merge([_spinCtrl, _ledCtrl]),
                          builder: (context, _) {
                            return CustomPaint(
                              size: const Size(134, 134),
                              painter: _MiniWheelPainter(
                                angle: _spinCtrl.value * 2 * pi,
                                ledPhase: _ledCtrl.value,
                              ),
                            );
                          },
                        ),
                      ),
                      // Center red hub with white gift icon
                      Positioned(
                        top: 50,
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              colors: [Color(0xFFEF4444), Color(0xFFB91C1C)],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                            border: Border.all(color: const Color(0xFFFDE047), width: 2.2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.35),
                                blurRadius: 6,
                              ),
                            ],
                          ),
                          child: const Icon(Icons.card_giftcard_rounded, color: Colors.white, size: 17),
                        ),
                      ),
                      // Top golden pointer
                      const Positioned(
                        top: -5,
                        child: Icon(
                          Icons.arrow_drop_down_rounded,
                          color: Color(0xFFFDE047),
                          size: 33,
                          shadows: [Shadow(color: Colors.black45, blurRadius: 5, offset: Offset(0, 2))],
                        ),
                      ),
                      // Left 3D gift box with gentle float
                      Positioned(
                        left: -4,
                        bottom: 2,
                        child: AnimatedBuilder(
                          animation: _sparkleCtrl,
                          builder: (_, child) => Transform.translate(
                            offset: Offset(0, sin(_sparkleCtrl.value * pi) * -2),
                            child: child,
                          ),
                          child: Transform.rotate(
                            angle: -0.1,
                            child: const _MiniGiftBox(
                              boxColor: Color(0xFFDC2626),
                              ribbonColor: Color(0xFFFBBF24),
                              size: 29,
                            ),
                          ),
                        ),
                      ),
                      // Right 3D gift box with gentle float
                      Positioned(
                        right: -2,
                        bottom: 2,
                        child: AnimatedBuilder(
                          animation: _sparkleCtrl,
                          builder: (_, child) => Transform.translate(
                            offset: Offset(0, cos(_sparkleCtrl.value * pi) * -2),
                            child: child,
                          ),
                          child: Transform.rotate(
                            angle: 0.1,
                            child: const _MiniGiftBox(
                              boxColor: Color(0xFFDB2777),
                              ribbonColor: Color(0xFFFDE047),
                              size: 31,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniGiftBox extends StatelessWidget {
  final Color boxColor;
  final Color ribbonColor;
  final double size;

  const _MiniGiftBox({
    required this.boxColor,
    required this.ribbonColor,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 1.15,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Container(
            width: size,
            height: size * 0.88,
            decoration: BoxDecoration(
              color: boxColor,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: Colors.white24, width: 0.8),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.32),
                  blurRadius: 5,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(width: size * 0.22, height: size, color: ribbonColor),
                Container(width: size, height: size * 0.22, color: ribbonColor),
              ],
            ),
          ),
          Positioned(
            top: 0,
            child: Icon(Icons.redeem_rounded, color: ribbonColor, size: size * 0.44),
          ),
        ],
      ),
    );
  }
}

class _MiniWheelPainter extends CustomPainter {
  final double angle;
  final double ledPhase;

  _MiniWheelPainter({required this.angle, required this.ledPhase});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Outer golden rim
    final rimPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFEF08A), Color(0xFFD97706), Color(0xFFFBBF24)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, rimPaint);

    // Segments (6 slices like the reference design)
    const count = 6;
    const sweep = 2 * pi / count;
    final innerR = radius * 0.83;
    // Dark inner ring for depth behind the slices
    canvas.drawCircle(center, innerR + 2, Paint()..color = const Color(0xFF92400E));
    for (int i = 0; i < count; i++) {
      final start = angle + i * sweep;
      final rect = Rect.fromCircle(center: center, radius: innerR);
      final segPaint = Paint()
        ..shader = RadialGradient(
          colors: i.isEven
              ? const [Color(0xFFFDE047), Color(0xFFF59E0B)]
              : const [Color(0xFF9333EA), Color(0xFF5B21B6)],
          stops: const [0.25, 1.0],
        ).createShader(rect);
      canvas.drawArc(rect, start, sweep, true, segPaint);
      // thin light divider between slices
      canvas.drawLine(
        center,
        Offset(center.dx + innerR * cos(start), center.dy + innerR * sin(start)),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.55)
          ..strokeWidth = 1.1,
      );
    }
    // Glossy highlight over the wheel face
    canvas.drawCircle(
      center,
      innerR,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.45, -0.55),
          colors: [Colors.white.withValues(alpha: 0.22), Colors.white.withValues(alpha: 0.0)],
        ).createShader(Rect.fromCircle(center: center, radius: innerR)),
    );

    // Marquee LEDs on rim
    const ledCount = 16;
    for (int i = 0; i < ledCount; i++) {
      final a = (i / ledCount) * 2 * pi;
      final pos = Offset(
        center.dx + (radius * 0.915) * cos(a),
        center.dy + (radius * 0.915) * sin(a),
      );
      final lit = (i % 2 == 0) ? ledPhase : (1 - ledPhase);
      final ledColor = Color.lerp(const Color(0xFFFEF08A), Colors.white, lit)!;
      // soft glow halo + bright bulb
      canvas.drawCircle(
        pos,
        4.2,
        Paint()
          ..color = ledColor.withValues(alpha: 0.35 + 0.35 * lit)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
      );
      canvas.drawCircle(pos, 2.5, Paint()..color = ledColor);
    }
  }

  @override
  bool shouldRepaint(covariant _MiniWheelPainter oldDelegate) =>
      oldDelegate.angle != angle || oldDelegate.ledPhase != ledPhase;
}

class _BannerConfettiPainter extends CustomPainter {
  final double phase;
  _BannerConfettiPainter({required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    final spots = [
      (Offset(size.width * 0.08, 74.0), const Color(0xFFF472B6), 0.4),
      (Offset(size.width * 0.52, 22.0), const Color(0xFFFBBF24), -0.5),
      (Offset(size.width * 0.48, 80.0), const Color(0xFFEC4899), 0.7),
      (Offset(size.width * 0.94, 24.0), const Color(0xFFFDE047), -0.3),
    ];
    for (final (offset, color, rot) in spots) {
      canvas.save();
      canvas.translate(offset.dx, offset.dy + sin(phase * 2 * pi + offset.dx) * 2);
      canvas.rotate(rot);
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-4.5, -2, 9, 4), const Radius.circular(1)),
        Paint()..color = color.withValues(alpha: 0.85),
      );
      canvas.restore();
    }

    // Twinkling golden star sparkles
    final stars = [
      Offset(size.width * 0.06, 20.0),
      Offset(size.width * 0.46, 48.0),
      Offset(size.width * 0.92, 68.0),
    ];
    for (int i = 0; i < stars.length; i++) {
      final s = 3.0 + sin(phase * 2 * pi + i * 2) * 1.5;
      final c = stars[i];
      final p = Paint()
        ..color = const Color(0xFFFEF08A).withValues(alpha: 0.75)
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(c.dx - s, c.dy), Offset(c.dx + s, c.dy), p);
      canvas.drawLine(Offset(c.dx, c.dy - s), Offset(c.dx, c.dy + s), p);
    }
  }

  @override
  bool shouldRepaint(covariant _BannerConfettiPainter oldDelegate) => oldDelegate.phase != phase;
}
