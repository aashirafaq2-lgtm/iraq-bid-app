import 'dart:math';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../services/storage_service.dart';
import 'spin_invite_screen.dart';

class SpinWheelScreen extends StatefulWidget {
  const SpinWheelScreen({super.key});

  @override
  State<SpinWheelScreen> createState() => _SpinWheelScreenState();
}

class _SpinWheelScreenState extends State<SpinWheelScreen> with TickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final AnimationController _ledCtrl;
  late final AnimationController _celebrateCtrl;
  late final AnimationController _floatCtrl;
  Animation<double>? _anim;
  double _currentAngle = -2 * pi / 3;

  bool _loading = true;
  bool _spinning = false;
  bool _showCelebration = false;
  String _wonPrize = '\$1.50';

  int _dailyRemaining = 1;
  int _extraSpins = 0;
  String _spinLink = 'https://iraqbid.app/invite?ref=AHM123';
  int _successfulInvites = 0;
  int _totalExtraEarned = 0;

  final List<String> _labels = ['\$1.50', '\$0.10', '\$0.50', '\$0.75', '\$1.00', '\$1.25'];

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 4400));
    _ctrl.addListener(() {
      if (_anim != null) setState(() => _currentAngle = _anim!.value);
    });
    _ledCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))
      ..repeat(reverse: true);
    _celebrateCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));
    _floatCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 3))
      ..repeat(reverse: true);
    _loadStatus();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _ledCtrl.dispose();
    _celebrateCtrl.dispose();
    _floatCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadStatus() async {
    try {
      final token = await StorageService.getToken();
      if (token == null) {
        if (mounted) setState(() => _loading = false);
        return;
      }
      final res = await Dio().get(
        'https://api.iraqbid.net/api/spin/status',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      if (res.data?['success'] == true && res.data['data'] != null) {
        final d = res.data['data'];
        if (mounted) {
          setState(() {
            _dailyRemaining = (d['daily_remaining'] ?? 0) as int;
            _extraSpins = (d['extra_spins'] ?? 0) as int;
            _spinLink = (d['spin_link'] ?? 'https://iraqbid.app/invite?ref=AHM123').toString();
            _successfulInvites = (d['successful_invites'] ?? 0) as int;
            _totalExtraEarned = (d['total_extra_earned'] ?? 0) as int;
          });
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _spinNow() async {
    if (_spinning) return;
    if (_dailyRemaining + _extraSpins <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No spins left today! Invite friends for extra spins.')),
      );
      return;
    }

    setState(() {
      _spinning = true;
      _showCelebration = false;
    });

    try {
      final token = await StorageService.getToken();
      final res = await Dio().post(
        'https://api.iraqbid.net/api/spin/play',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      if (res.data?['success'] == true) {
        final d = res.data['data'];
        final idx = ((d['prize_index'] ?? 0) as int).clamp(0, _labels.length - 1);
        final prize = (d['prize_label'] ?? _labels[idx]).toString();

        // Pointer is at top (-pi/2). Segment i center is at i*sweep + sweep/2.
        const sweep = 2 * pi / 6;
        final targetMod = (-pi / 2) - (idx * sweep + sweep / 2);
        final currentMod = _currentAngle % (2 * pi);
        double delta = targetMod - currentMod;
        if (delta < 0) delta += 2 * pi;
        final targetAngle = _currentAngle + (6 * 2 * pi) + delta;

        _anim = Tween<double>(begin: _currentAngle, end: targetAngle).animate(
          CurvedAnimation(parent: _ctrl, curve: Curves.easeOutQuart),
        );
        await _ctrl.forward(from: 0);

        if (mounted) {
          setState(() {
            _spinning = false;
            _showCelebration = true;
            _wonPrize = prize;
            _dailyRemaining = (d['daily_remaining'] ?? _dailyRemaining) as int;
            _extraSpins = (d['extra_spins'] ?? _extraSpins) as int;
          });
          _celebrateCtrl.repeat();
        }
        return;
      }
    } catch (_) {}

    if (mounted) {
      setState(() => _spinning = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not complete spin. Please try again.')),
      );
    }
  }

  void _closeCelebration() {
    _celebrateCtrl.stop();
    setState(() => _showCelebration = false);
  }

  @override
  Widget build(BuildContext context) {
    final totalSpins = _dailyRemaining + _extraSpins;

    return Scaffold(
      backgroundColor: const Color(0xFFFAF8FF),
      body: Stack(
        children: [
          // Soft ambient lavender-white radial background
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.25),
                  radius: 1.0,
                  colors: [
                    const Color(0xFFF3E8FF).withOpacity(0.85),
                    const Color(0xFFFAF8FF),
                    Colors.white,
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF7E22CE)))
                : SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
                    child: Column(
                      children: [
                        // Top Bar: Back button + Iraq Bid logo
                        Row(
                          children: [
                            GestureDetector(
                              onTap: () => Navigator.pop(context),
                              child: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: const Color(0xFFE2E8F0)),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.05),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: const Icon(Icons.chevron_left_rounded, color: Color(0xFF0F172A), size: 24),
                              ),
                            ),
                            const Expanded(child: Center(child: _IraqBidLogo())),
                            const SizedBox(width: 40),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Spin the Wheel',
                          style: TextStyle(
                            fontSize: 27,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF0F172A),
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Spin and win credits!',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF475569),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Wheel Stage with Pedestal, Flanking Gifts & Confetti
                        SizedBox(
                          height: 315,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              // Floating confetti
                              AnimatedBuilder(
                                animation: _floatCtrl,
                                builder: (_, __) => CustomPaint(
                                  size: const Size(340, 315),
                                  painter: _StageConfettiPainter(phase: _floatCtrl.value),
                                ),
                              ),
                              // Glowing Pedestal Base with LED dots
                              Positioned(
                                bottom: 6,
                                child: AnimatedBuilder(
                                  animation: _ledCtrl,
                                  builder: (_, __) => Container(
                                    width: 214,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(100),
                                      gradient: const LinearGradient(
                                        colors: [
                                          Color(0xFF7E22CE),
                                          Color(0xFFF59E0B),
                                          Color(0xFFFDE047),
                                          Color(0xFFF59E0B),
                                          Color(0xFF7E22CE),
                                        ],
                                      ),
                                      border: Border.all(color: const Color(0xFFFEF08A), width: 2),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFF7E22CE).withValues(alpha: 0.35 + _ledCtrl.value * 0.15),
                                          blurRadius: 20,
                                          offset: const Offset(0, 8),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                      children: List.generate(9, (i) {
                                        final lit = (i % 2 == 0) ? _ledCtrl.value : (1 - _ledCtrl.value);
                                        return Container(
                                          width: 5.5,
                                          height: 5.5,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: Color.lerp(const Color(0xFFFEF08A), Colors.white, lit),
                                          ),
                                        );
                                      }),
                                    ),
                                  ),
                                ),
                              ),
                              // Left 3D Gift Box
                              Positioned(
                                left: 4,
                                bottom: 18,
                                child: Transform.rotate(
                                  angle: -0.12,
                                  child: const _GiftBox3D(
                                    boxColor: Color(0xFF9333EA),
                                    lidColor: Color(0xFFA855F7),
                                    ribbonColor: Color(0xFFFBBF24),
                                    size: 56,
                                  ),
                                ),
                              ),
                              // Right 3D Gift Box
                              Positioned(
                                right: 4,
                                bottom: 14,
                                child: Transform.rotate(
                                  angle: 0.14,
                                  child: const _GiftBox3D(
                                    boxColor: Color(0xFFDB2777),
                                    lidColor: Color(0xFFEC4899),
                                    ribbonColor: Color(0xFFFDE047),
                                    size: 58,
                                  ),
                                ),
                              ),
                              // Pulsing golden halo behind wheel
                              Positioned(
                                top: 6,
                                child: AnimatedBuilder(
                                  animation: _ledCtrl,
                                  builder: (_, __) => Container(
                                    width: 276,
                                    height: 276,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFFFDE047).withValues(alpha: 0.22 + _ledCtrl.value * 0.22),
                                          blurRadius: 28 + _ledCtrl.value * 10,
                                          spreadRadius: 4,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              // Main Animated Wheel
                              Positioned(
                                top: 10,
                                child: AnimatedBuilder(
                                  animation: _ledCtrl,
                                  builder: (context, _) {
                                    return CustomPaint(
                                      size: const Size(268, 268),
                                      painter: _PrizeWheelPainter(
                                        angle: _currentAngle,
                                        labels: _labels,
                                        ledPhase: _ledCtrl.value,
                                      ),
                                    );
                                  },
                                ),
                              ),
                              // Center Hub with Gift Icon
                              Positioned(
                                top: 112,
                                child: Container(
                                  width: 64,
                                  height: 64,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: const LinearGradient(
                                      colors: [Color(0xFFFF6D00), Color(0xFFDC2626)],
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                    ),
                                    border: Border.all(color: const Color(0xFFFDE047), width: 4),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.28),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(Icons.card_giftcard_rounded, color: Colors.white, size: 30),
                                ),
                              ),
                              // Top Golden Pointer
                              const Positioned(
                                top: -2,
                                child: Icon(
                                  Icons.arrow_drop_down_rounded,
                                  color: Color(0xFFF59E0B),
                                  size: 44,
                                  shadows: [Shadow(color: Colors.black38, blurRadius: 6, offset: Offset(0, 2))],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Big Orange Gradient Spin Now Button with Live Pulse
                        AnimatedBuilder(
                          animation: _ledCtrl,
                          builder: (context, child) {
                            return Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(30),
                                onTap: _spinning ? null : _spinNow,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  width: double.infinity,
                                  height: 54,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: _spinning
                                          ? [const Color(0xFF94A3B8), const Color(0xFF64748B)]
                                          : [const Color(0xFFFFA726), const Color(0xFFFF6D00), const Color(0xFFEA580C)],
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                    ),
                                    borderRadius: BorderRadius.circular(30),
                                    border: Border.all(
                                      color: _spinning ? Colors.white24 : const Color(0xFFFEF08A),
                                      width: 1.4,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: (_spinning ? Colors.grey : const Color(0xFFFF6D00))
                                            .withValues(alpha: 0.32 + (_spinning ? 0 : _ledCtrl.value * 0.25)),
                                        blurRadius: 14 + (_spinning ? 0 : _ledCtrl.value * 6),
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: child,
                                ),
                              ),
                            );
                          },
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.sync_rounded, color: Colors.white, size: 22),
                              const SizedBox(width: 8),
                              Text(
                                _spinning ? 'Spinning...' : 'Spin Now',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Attempts & Extra Attempts Card
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.03),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFF7ED),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Icon(Icons.confirmation_number_rounded, color: Color(0xFFF97316), size: 22),
                                    ),
                                    const SizedBox(width: 10),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          "Today's Attempts",
                                          style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                                        ),
                                        Text(
                                          '$totalSpins / 1',
                                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              Container(width: 1, height: 32, color: const Color(0xFFE2E8F0)),
                              const SizedBox(width: 12),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => SpinInviteScreen(
                                        spinLink: _spinLink,
                                        successfulInvites: _successfulInvites,
                                        extraSpinsEarned: _totalExtraEarned,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF3E8FF),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: const Icon(Icons.group_add_rounded, color: Color(0xFF7E22CE), size: 21),
                                      ),
                                      const SizedBox(width: 8),
                                      const Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Extra Attempts',
                                              style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                                            ),
                                            Text(
                                              'Invite Friends',
                                              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Icon(Icons.chevron_right_rounded, color: Color(0xFF64748B), size: 20),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // How It Works Card
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8F7FC),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFE9E5F5)),
                          ),
                          child: const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 11,
                                    backgroundColor: Color(0xFF7E22CE),
                                    child: Text('i', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'How It Works',
                                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                                  ),
                                ],
                              ),
                              SizedBox(height: 10),
                              Row(
                                children: [
                                  Icon(Icons.calendar_today_rounded, size: 17, color: Color(0xFF7E22CE)),
                                  SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Get 1 free spin every day.',
                                      style: TextStyle(fontSize: 12.5, color: Color(0xFF334155), fontWeight: FontWeight.w500),
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 8),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(Icons.group_add_rounded, size: 18, color: Color(0xFF7E22CE)),
                                  SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Get additional spins for each friend who downloads the app and creates an account.',
                                      style: TextStyle(fontSize: 12.5, color: Color(0xFF334155), fontWeight: FontWeight.w500),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
          ),

          // Win Celebration Overlay
          if (_showCelebration)
            Positioned.fill(
              child: GestureDetector(
                onTap: _closeCelebration,
                child: Container(
                  color: Colors.black.withOpacity(0.55),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      AnimatedBuilder(
                        animation: _celebrateCtrl,
                        builder: (_, __) => CustomPaint(
                          size: MediaQuery.of(context).size,
                          painter: _WinCelebrationPainter(progress: _celebrateCtrl.value),
                        ),
                      ),
                      GestureDetector(
                        onTap: () {},
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 28),
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF4C1D95), Color(0xFF7E22CE)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: const Color(0xFFFDE047), width: 2.5),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFFBBF24).withOpacity(0.45),
                                blurRadius: 28,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.emoji_events_rounded, color: Color(0xFFFDE047), size: 60),
                              const SizedBox(height: 10),
                              const Text(
                                'CONGRATULATIONS!',
                                style: TextStyle(
                                  color: Color(0xFFFDE047),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.5,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'You Won $_wonPrize!',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 30,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Credits have been added to your wallet.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Color(0xFFE9D5FF), fontSize: 13.5),
                              ),
                              const SizedBox(height: 20),
                              GestureDetector(
                                onTap: _closeCelebration,
                                child: Container(
                                  width: double.infinity,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [Color(0xFFFF8A00), Color(0xFFEA580C)],
                                    ),
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                  alignment: Alignment.center,
                                  child: const Text(
                                    'Awesome!',
                                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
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
            ),
        ],
      ),
    );
  }
}

class _IraqBidLogo extends StatelessWidget {
  const _IraqBidLogo();

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              'ira',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF0F172A), height: 1),
            ),
            Text(
              'Q',
              style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900, color: Color(0xFFF59E0B), height: 1),
            ),
          ],
        ),
        Text(
          'BID',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFF0F172A), letterSpacing: 1.5, height: 1),
        ),
      ],
    );
  }
}

class _GiftBox3D extends StatelessWidget {
  final Color boxColor;
  final Color lidColor;
  final Color ribbonColor;
  final double size;

  const _GiftBox3D({
    required this.boxColor,
    required this.lidColor,
    required this.ribbonColor,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Container(
            width: size * 0.86,
            height: size * 0.72,
            decoration: BoxDecoration(
              color: boxColor,
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.22), blurRadius: 8, offset: const Offset(0, 4)),
              ],
            ),
            child: Center(child: Container(width: size * 0.18, height: double.infinity, color: ribbonColor)),
          ),
          Positioned(
            top: size * 0.14,
            child: Container(
              width: size * 0.96,
              height: size * 0.22,
              decoration: BoxDecoration(
                color: lidColor,
                borderRadius: BorderRadius.circular(5),
              ),
              child: Center(child: Container(width: size * 0.18, height: double.infinity, color: ribbonColor)),
            ),
          ),
          Positioned(
            top: 0,
            child: Icon(Icons.redeem_rounded, color: ribbonColor, size: size * 0.34),
          ),
        ],
      ),
    );
  }
}

class _PrizeWheelPainter extends CustomPainter {
  final double angle;
  final List<String> labels;
  final double ledPhase;

  _PrizeWheelPainter({required this.angle, required this.labels, required this.ledPhase});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Outer golden rim
    final rimPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFDE047), Color(0xFFD97706), Color(0xFFFBBF24)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, rimPaint);

    // Inner dark gold border
    final innerR = radius * 0.87;
    canvas.drawCircle(center, innerR + 2, Paint()..color = const Color(0xFF92400E));

    final sweep = 2 * pi / labels.length;
    for (int i = 0; i < labels.length; i++) {
      final start = angle + i * sweep;
      final segPaint = Paint()
        ..color = i.isEven ? const Color(0xFF6B21A8) : const Color(0xFFFF6D00);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: innerR),
        start,
        sweep,
        true,
        segPaint,
      );

      // Segment divider
      final divEnd = Offset(center.dx + innerR * cos(start), center.dy + innerR * sin(start));
      canvas.drawLine(center, divEnd, Paint()..color = const Color(0xFFFDE047).withOpacity(0.55)..strokeWidth = 1.5);

      // Draw coin icon + price label
      final mid = start + sweep / 2;
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(mid + pi / 2);

      // Stacked 3D Gold Coins icon
      final coinBase = Offset(-3, -innerR * 0.72 + 2);
      final coinTop = Offset(3, -innerR * 0.72 - 2);
      canvas.drawCircle(coinBase, 8.5, Paint()..color = const Color(0xFFD97706));
      canvas.drawCircle(coinBase, 6.5, Paint()..color = const Color(0xFFFBBF24));
      canvas.drawCircle(coinTop, 8.5, Paint()..color = const Color(0xFFFDE047));
      canvas.drawCircle(coinTop, 6.2, Paint()..color = const Color(0xFFF59E0B));

      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w900,
            shadows: [Shadow(color: Colors.black38, blurRadius: 3)],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(-tp.width / 2, -innerR * 0.56));
      canvas.restore();
    }

    // 24 Animated Marquee LEDs
    const ledCount = 24;
    for (int i = 0; i < ledCount; i++) {
      final a = (i / ledCount) * 2 * pi;
      final pos = Offset(
        center.dx + (radius * 0.935) * cos(a),
        center.dy + (radius * 0.935) * sin(a),
      );
      final lit = (i % 2 == 0) ? ledPhase : (1 - ledPhase);
      canvas.drawCircle(
        pos,
        4.2,
        Paint()..color = Color.lerp(const Color(0xFFFDE047), Colors.white, lit)!,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PrizeWheelPainter oldDelegate) =>
      oldDelegate.angle != angle || oldDelegate.ledPhase != ledPhase;
}

class _StageConfettiPainter extends CustomPainter {
  final double phase;
  _StageConfettiPainter({required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    final items = [
      (0.10, 0.10, const Color(0xFFF59E0B), 0.4),
      (0.06, 0.28, const Color(0xFF9333EA), -0.5),
      (0.14, 0.42, const Color(0xFFFBBF24), 0.8),
      (0.88, 0.12, const Color(0xFFF59E0B), -0.4),
      (0.92, 0.30, const Color(0xFF7E22CE), 0.6),
      (0.86, 0.45, const Color(0xFFF97316), -0.7),
    ];
    for (final (rx, ry, color, rot) in items) {
      final dy = sin(phase * 2 * pi + rx * 10) * 5;
      canvas.save();
      canvas.translate(size.width * rx, size.height * ry + dy);
      canvas.rotate(rot);
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-6, -3, 12, 6), const Radius.circular(1.5)),
        Paint()..color = color.withOpacity(0.85),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _StageConfettiPainter oldDelegate) => oldDelegate.phase != phase;
}

class _WinCelebrationPainter extends CustomPainter {
  final double progress;
  _WinCelebrationPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final colors = [
      const Color(0xFFFDE047),
      const Color(0xFFFF6D00),
      const Color(0xFFEC4899),
      const Color(0xFF38BDF8),
      const Color(0xFFA855F7),
      const Color(0xFF22C55E),
    ];
    final rnd = Random(42);
    for (int i = 0; i < 65; i++) {
      final x = rnd.nextDouble() * size.width;
      final startY = -40.0 - rnd.nextDouble() * 180;
      final speed = 0.6 + rnd.nextDouble() * 0.8;
      final y = (startY + progress * (size.height + 240) * speed) % (size.height + 40);
      final w = 7.0 + rnd.nextDouble() * 6;
      final h = 4.0 + rnd.nextDouble() * 4;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(progress * 6 * pi + i);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(-w / 2, -h / 2, w, h), const Radius.circular(1.5)),
        Paint()..color = colors[i % colors.length],
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _WinCelebrationPainter oldDelegate) => oldDelegate.progress != progress;
}
