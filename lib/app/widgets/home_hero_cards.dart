import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/language_service.dart';

/// Ultra-luxury animated dual hero action cards matching the client mockup:
/// Left:  Our Products (white card, orange border, orange wave, 3D shopping bag + gavel, orange circle >)
/// Right: Sellers      (soft lavender card, purple border, purple wave, 3D storefront kiosk, purple circle >)
/// Zero emojis used. Full 4-language + RTL support.
class HomeHeroCards extends StatefulWidget {
  final VoidCallback onOurProductsTap;
  final VoidCallback onSellersTap;

  const HomeHeroCards({
    super.key,
    required this.onOurProductsTap,
    required this.onSellersTap,
  });

  @override
  State<HomeHeroCards> createState() => _HomeHeroCardsState();
}

class _HomeHeroCardsState extends State<HomeHeroCards>
    with TickerProviderStateMixin {
  late final AnimationController _floatCtrl;
  late final AnimationController _shimmerCtrl;

  @override
  void initState() {
    super.initState();
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
    _shimmerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    )..repeat();
  }

  @override
  void dispose() {
    _floatCtrl.dispose();
    _shimmerCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: LanguageService.languageNotifier,
      builder: (context, _, __) {
        final isRTL = LanguageService.isRTL;
        return Directionality(
          textDirection: isRTL ? TextDirection.rtl : TextDirection.ltr,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                // 1. Our Products Card
                Expanded(
                  child: _PressableHeroCard(
                    onTap: widget.onOurProductsTap,
                    borderColor: const Color(0xFFFB923C),
                    shadowColor: const Color(0xFFF97316).withValues(alpha: 0.18),
                    bgColors: const [Color(0xFFFFFFFF), Color(0xFFFFFBF7)],
                    waveColors: const [Color(0xFFFDBA74), Color(0xFFEA580C)],
                    shimmerCtrl: _shimmerCtrl,
                    isRTL: isRTL,
                    iconWidget: AnimatedBuilder(
                      animation: _floatCtrl,
                      builder: (_, child) => Transform.translate(
                        offset: Offset(0, -3.5 * _floatCtrl.value),
                        child: child,
                      ),
                      child: const _ShoppingBag3D(),
                    ),
                    label: LanguageService.tr(
                      'Our\nProducts',
                      'منتجاتنا',
                      'کاڵاکانمان',
                      'Ürünlerimiz',
                    ),
                    labelColor: const Color(0xFF0F172A),
                    arrowBg: const Color(0xFFEA580C),
                  ),
                ),
                const SizedBox(width: 12),
                // 2. Sellers Card
                Expanded(
                  child: _PressableHeroCard(
                    onTap: widget.onSellersTap,
                    borderColor: const Color(0xFFC084FC),
                    shadowColor: const Color(0xFF7C3AED).withValues(alpha: 0.18),
                    bgColors: const [Color(0xFFFAF5FF), Color(0xFFF3E8FF)],
                    waveColors: const [Color(0xFFD8B4FE), Color(0xFF7C3AED)],
                    shimmerCtrl: _shimmerCtrl,
                    isRTL: isRTL,
                    iconWidget: AnimatedBuilder(
                      animation: _floatCtrl,
                      builder: (_, child) => Transform.translate(
                        offset: Offset(0, -3.5 * (1 - _floatCtrl.value)),
                        child: child,
                      ),
                      child: const _StoreKiosk3D(),
                    ),
                    label: LanguageService.tr(
                      'Sellers',
                      'البائعين',
                      'فرۆشیاران',
                      'Satıcılar',
                    ),
                    labelColor: const Color(0xFF4C1D95),
                    arrowBg: const Color(0xFF7C3AED),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PressableHeroCard extends StatefulWidget {
  final VoidCallback onTap;
  final Color borderColor;
  final Color shadowColor;
  final List<Color> bgColors;
  final List<Color> waveColors;
  final AnimationController shimmerCtrl;
  final bool isRTL;
  final Widget iconWidget;
  final String label;
  final Color labelColor;
  final Color arrowBg;

  const _PressableHeroCard({
    required this.onTap,
    required this.borderColor,
    required this.shadowColor,
    required this.bgColors,
    required this.waveColors,
    required this.shimmerCtrl,
    required this.isRTL,
    required this.iconWidget,
    required this.label,
    required this.labelColor,
    required this.arrowBg,
  });

  @override
  State<_PressableHeroCard> createState() => _PressableHeroCardState();
}

class _PressableHeroCardState extends State<_PressableHeroCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) {
        setState(() => _pressed = false);
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.955 : 1.0,
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOutCubic,
        child: Container(
          height: 76,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              colors: widget.bgColors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(color: widget.borderColor, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: widget.shadowColor,
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.9),
                blurRadius: 2,
                offset: const Offset(0, -1),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16.5),
            child: Stack(
              children: [
                // Curved bottom wave accent
                Positioned.fill(
                  child: CustomPaint(
                    painter: _BottomWavePainter(
                      colors: widget.waveColors,
                      isRTL: widget.isRTL,
                    ),
                  ),
                ),
                // Soft diagonal light shimmer sweep
                AnimatedBuilder(
                  animation: widget.shimmerCtrl,
                  builder: (_, __) {
                    final x = -1.6 + widget.shimmerCtrl.value * 3.2;
                    return Positioned.fill(
                      child: FractionallySizedBox(
                        widthFactor: 0.42,
                        alignment: Alignment(x, 0),
                        child: Transform.rotate(
                          angle: 0.35,
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.white.withValues(alpha: 0.0),
                                  Colors.white.withValues(alpha: 0.38),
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
                // Foreground content
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Row(
                    children: [
                      SizedBox(width: 44, height: 48, child: Center(child: widget.iconWidget)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          widget.label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w900,
                            color: widget.labelColor,
                            height: 1.12,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: widget.arrowBg,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: widget.arrowBg.withValues(alpha: 0.35),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Icon(
                          widget.isRTL ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomWavePainter extends CustomPainter {
  final List<Color> colors;
  final bool isRTL;

  _BottomWavePainter({required this.colors, required this.isRTL});

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    if (!isRTL) {
      path.moveTo(0, size.height * 0.72);
      path.quadraticBezierTo(
        size.width * 0.35,
        size.height * 0.96,
        size.width * 0.68,
        size.height * 0.64,
      );
      path.quadraticBezierTo(
        size.width * 0.88,
        size.height * 0.48,
        size.width,
        size.height * 0.56,
      );
      path.lineTo(size.width, size.height);
      path.lineTo(0, size.height);
    } else {
      path.moveTo(size.width, size.height * 0.72);
      path.quadraticBezierTo(
        size.width * 0.65,
        size.height * 0.96,
        size.width * 0.32,
        size.height * 0.64,
      );
      path.quadraticBezierTo(
        size.width * 0.12,
        size.height * 0.48,
        0,
        size.height * 0.56,
      );
      path.lineTo(0, size.height);
      path.lineTo(size.width, size.height);
    }
    path.close();

    final paint = Paint()
      ..shader = LinearGradient(
        colors: [colors.first.withValues(alpha: 0.32), colors.last.withValues(alpha: 0.24)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, size.height * 0.45, size.width, size.height * 0.55));
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _BottomWavePainter oldDelegate) =>
      oldDelegate.colors != colors || oldDelegate.isRTL != isRTL;
}

class _ShoppingBag3D extends StatelessWidget {
  const _ShoppingBag3D();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 40,
      height: 44,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          // Handle
          Positioned(
            top: 2,
            child: Container(
              width: 18,
              height: 14,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
                border: Border.all(color: const Color(0xFFEA580C), width: 3),
              ),
            ),
          ),
          // Bag body
          Container(
            width: 36,
            height: 33,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFB020), Color(0xFFFF6B00), Color(0xFFEA580C)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFEA580C).withValues(alpha: 0.35),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Center(
              child: Icon(Icons.gavel_rounded, color: Colors.white, size: 19),
            ),
          ),
        ],
      ),
    );
  }
}

class _StoreKiosk3D extends StatelessWidget {
  const _StoreKiosk3D();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 42,
      height: 42,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          // Building body
          Positioned(
            bottom: 3,
            child: Container(
              width: 34,
              height: 26,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: const Color(0xFFD8B4FE), width: 1),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF7C3AED).withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Align(
                alignment: const Alignment(0, 0.35),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 11,
                      height: 11,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFF93C5FD), Color(0xFFBFDBFE)]),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 3),
                    Container(
                      width: 11,
                      height: 11,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFF93C5FD), Color(0xFFBFDBFE)]),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Purple base lip
          Positioned(
            bottom: 0,
            child: Container(
              width: 38,
              height: 4.5,
              decoration: BoxDecoration(
                color: const Color(0xFF7C3AED),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          // Red & white striped awning
          Positioned(
            top: 4,
            child: Container(
              width: 40,
              height: 12,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(5),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFDC2626).withValues(alpha: 0.28),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: Row(
                  children: List.generate(
                    6,
                    (i) => Expanded(
                      child: Container(
                        color: i.isEven ? const Color(0xFFEF4444) : Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
