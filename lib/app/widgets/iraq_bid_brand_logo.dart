import 'package:flutter/material.dart';

/// Crisp vector IRAQ BID header logo — renders razor-sharp on every DPI/foldable screen
/// without blurry/stretched raster scaling.
class IraqBidBrandLogo extends StatelessWidget {
  final double height;
  const IraqBidBrandLogo({super.key, this.height = 34});

  @override
  Widget build(BuildContext context) {
    final badgeSize = height * 0.94;
    final iconSize = badgeSize * 0.56;
    final fontSize = height * 0.60;

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: badgeSize,
          height: badgeSize,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFF8A1D), Color(0xFFFF5A00)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(badgeSize * 0.30),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFF6B00).withValues(alpha: 0.28),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Center(
            child: Icon(
              Icons.gavel_rounded,
              color: Colors.white,
              size: iconSize,
            ),
          ),
        ),
        SizedBox(width: height * 0.22),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  'IRAQ',
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF0F172A),
                    letterSpacing: -0.6,
                    height: 1.0,
                  ),
                ),
                SizedBox(width: height * 0.08),
                Text(
                  'BID',
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFFFF6B00),
                    letterSpacing: -0.6,
                    height: 1.0,
                  ),
                ),
              ],
            ),
            Container(
              margin: EdgeInsets.only(top: height * 0.07),
              height: 2.2,
              width: fontSize * 2.55,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                gradient: const LinearGradient(
                  colors: [Color(0xFFFF6B00), Color(0xFFFBBF24)],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
