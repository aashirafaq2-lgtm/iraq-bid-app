import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

class SpinInviteScreen extends StatefulWidget {
  final String spinLink;
  final int successfulInvites;
  final int extraSpinsEarned;

  const SpinInviteScreen({
    super.key,
    required this.spinLink,
    required this.successfulInvites,
    required this.extraSpinsEarned,
  });

  @override
  State<SpinInviteScreen> createState() => _SpinInviteScreenState();
}

class _SpinInviteScreenState extends State<SpinInviteScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _animCtrl;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF8FF),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
          child: Column(
            children: [
              // Top Bar: Back button + Iraq Bid logo
              Row(
                children: [
                  Material(
                    color: Colors.white,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Icon(Icons.chevron_left_rounded, color: Color(0xFF0F172A), size: 24),
                      ),
                    ),
                  ),
                  const Expanded(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('ira', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF0F172A), height: 1)),
                              Text('Q', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900, color: Color(0xFFF59E0B), height: 1)),
                            ],
                          ),
                          Text('BID', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFF0F172A), letterSpacing: 1.5, height: 1)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 40),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Invite Friends',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF0F172A),
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Get extra spin attempts by inviting friends',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: Color(0xFF475569), fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 16),

              // Animated Open Gift Box + "+1 Spin" Ticket + Floating Confetti
              AnimatedBuilder(
                animation: _animCtrl,
                builder: (context, _) {
                  final floatY = sin(_animCtrl.value * pi) * -4.0;
                  final glowAlpha = 0.45 + _animCtrl.value * 0.25;
                  return SizedBox(
                    height: 156,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Floating confetti ribbons
                        CustomPaint(
                          size: const Size(300, 156),
                          painter: _InviteConfettiPainter(phase: _animCtrl.value),
                        ),
                        // Pulsing golden glow behind box
                        Container(
                          width: 150,
                          height: 116,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                const Color(0xFFFDE047).withValues(alpha: glowAlpha),
                                const Color(0xFFF97316).withValues(alpha: 0.16),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                        // Purple gift box base
                        Positioned(
                          bottom: 8,
                          child: Container(
                            width: 126,
                            height: 66,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF7E22CE), Color(0xFF581C87)],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: [
                                BoxShadow(color: const Color(0xFF581C87).withValues(alpha: 0.32), blurRadius: 14, offset: const Offset(0, 6)),
                              ],
                            ),
                            child: Center(
                              child: Container(width: 22, height: double.infinity, color: const Color(0xFFFBBF24)),
                            ),
                          ),
                        ),
                        // Tilted open lid on left
                        Positioned(
                          left: 72,
                          top: 26 + floatY * 0.4,
                          child: Transform.rotate(
                            angle: -0.35,
                            child: Container(
                              width: 82,
                              height: 20,
                              decoration: BoxDecoration(
                                color: const Color(0xFF9333EA),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: const Color(0xFFFBBF24), width: 1.5),
                              ),
                            ),
                          ),
                        ),
                        // "+1 Spin" orange badge popping out with gentle float
                        Positioned(
                          top: 18 + floatY,
                          right: 82,
                          child: Transform.rotate(
                            angle: 0.12,
                            child: Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFFFBBF24), Color(0xFFEA580C)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: const Color(0xFFFEF08A), width: 2),
                                boxShadow: [
                                  BoxShadow(color: const Color(0xFFEA580C).withValues(alpha: 0.42), blurRadius: 14, offset: const Offset(0, 5)),
                                ],
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Transform.rotate(
                                    angle: _animCtrl.value * 2 * pi,
                                    child: const Icon(Icons.casino_rounded, color: Colors.white, size: 26),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    '+1 Spin',
                                    style: TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w900),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),

              // How It Works Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 2)),
                  ],
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Column(
                      children: [
                        Icon(Icons.group_add_rounded, color: Color(0xFFF97316), size: 34),
                        SizedBox(height: 4),
                        Text(
                          'How It\nWorks',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF0F172A), height: 1.15),
                        ),
                      ],
                    ),
                    SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _StepRow(num: '1', text: 'Share your invite link with your friends.'),
                          SizedBox(height: 8),
                          _StepRow(num: '2', text: 'Your friend downloads the app and creates an account.'),
                          SizedBox(height: 8),
                          _StepRow(num: '3', text: 'You get +1 spin attempt (after the account is created).'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Your Invite Link',
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.spinLink,
                        style: const TextStyle(fontSize: 13.5, color: Color(0xFF0F172A), fontWeight: FontWeight.w500),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: widget.spinLink));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Invite link copied!')),
                          );
                        },
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(Icons.copy_rounded, color: Color(0xFF0F172A), size: 20),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Big Orange Share Invite Link Button with Live Pulse
              AnimatedBuilder(
                animation: _animCtrl,
                builder: (context, child) {
                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(28),
                      onTap: () => Share.share(
                        'Join IraqBid and get a chance to win credits! Use my invite link: ${widget.spinLink}',
                      ),
                      child: Container(
                        width: double.infinity,
                        height: 52,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFA726), Color(0xFFFF6D00), Color(0xFFEA580C)],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(color: const Color(0xFFFEF08A), width: 1.2),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFEA580C).withValues(alpha: 0.32 + _animCtrl.value * 0.2),
                              blurRadius: 12 + _animCtrl.value * 4,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: child,
                      ),
                    ),
                  );
                },
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.share_rounded, color: Colors.white, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Share Invite Link',
                      style: TextStyle(color: Colors.white, fontSize: 16.5, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Bottom Stats Card
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F3FF),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE9D5FF)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const CircleAvatar(
                            radius: 19,
                            backgroundColor: Color(0xFF7E22CE),
                            child: Icon(Icons.card_giftcard_rounded, color: Colors.white, size: 20),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Your Invite Rewards',
                                style: TextStyle(fontSize: 11.5, color: Color(0xFF475569), fontWeight: FontWeight.w500),
                              ),
                              Text(
                                '+${widget.extraSpinsEarned} Spins',
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF7E22CE)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Container(width: 1, height: 34, color: const Color(0xFFD8B4FE)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Row(
                        children: [
                          const CircleAvatar(
                            radius: 19,
                            backgroundColor: Color(0xFF7E22CE),
                            child: Icon(Icons.groups_rounded, color: Colors.white, size: 20),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Successful Invites',
                                style: TextStyle(fontSize: 11.5, color: Color(0xFF475569), fontWeight: FontWeight.w500),
                              ),
                              Text(
                                '${widget.successfulInvites}',
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF7E22CE)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  final String num;
  final String text;

  const _StepRow({required this.num, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 10,
          backgroundColor: const Color(0xFFF3E8FF),
          child: Text(
            num,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF7E22CE)),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 12.5, color: Color(0xFF334155), fontWeight: FontWeight.w500, height: 1.25),
          ),
        ),
      ],
    );
  }
}

class _InviteConfettiPainter extends CustomPainter {
  final double phase;
  _InviteConfettiPainter({required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    final items = [
      (0.14, 0.22, const Color(0xFFF59E0B), 0.4),
      (0.10, 0.45, const Color(0xFF9333EA), -0.5),
      (0.18, 0.72, const Color(0xFFFBBF24), 0.7),
      (0.84, 0.24, const Color(0xFF9333EA), -0.4),
      (0.88, 0.48, const Color(0xFFF59E0B), 0.6),
      (0.82, 0.74, const Color(0xFFF97316), -0.7),
    ];
    for (final (rx, ry, color, rot) in items) {
      final dy = sin(phase * 2 * pi + rx * 10) * 4;
      canvas.save();
      canvas.translate(size.width * rx, size.height * ry + dy);
      canvas.rotate(rot);
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-5, -2.5, 10, 5), const Radius.circular(1.2)),
        Paint()..color = color.withValues(alpha: 0.85),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _InviteConfettiPainter oldDelegate) => oldDelegate.phase != phase;
}
