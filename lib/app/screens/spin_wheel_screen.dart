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
  late AnimationController _ctrl;
  late AnimationController _ledCtrl;
  late AnimationController _celebrateCtrl;
  Animation<double>? _anim;
  double _currentAngle = 0;

  bool _loading = true;
  bool _spinning = false;
  bool _showConfetti = false;
  int _dailyRemaining = 1;
  int _extraSpins = 0;
  String _spinLink = 'https://link.iraqbid.net';
  int _successfulInvites = 0;
  int _totalExtraEarned = 0;

  final List<String> _labels = ['\$1.50', '\$0.10', '\$0.50', '\$0.75', '\$1.00', '\$1.25'];

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 4));
    _ctrl.addListener(() {
      if (_anim != null) setState(() => _currentAngle = _anim!.value);
    });
    _ledCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))..repeat(reverse: true);
    _celebrateCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 2));
    _loadStatus();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _ledCtrl.dispose();
    _celebrateCtrl.dispose();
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
            _spinLink = (d['spin_link'] ?? 'https://link.iraqbid.net').toString();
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
      _showConfetti = false;
    });
    try {
      final token = await StorageService.getToken();
      final res = await Dio().post(
        'https://api.iraqbid.net/api/spin/play',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      if (res.data?['success'] == true) {
        final d = res.data['data'];
        final idx = (d['prize_index'] ?? 0) as int;
        final label = (d['prize_label'] ?? _labels[idx % _labels.length]).toString();
        final sliceAngle = (2 * pi) / 6;
        final targetSlice = -(idx * sliceAngle);
        final endAngle = _currentAngle + (6 * 2 * pi) + targetSlice - (_currentAngle % (2 * pi));

        _anim = Tween<double>(begin: _currentAngle, end: endAngle).animate(
          CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic),
        );
        _ctrl.reset();
        await _ctrl.forward();

        if (mounted) {
          setState(() {
            _dailyRemaining = (d['daily_remaining'] ?? 0) as int;
            _extraSpins = (d['extra_spins'] ?? 0) as int;
            _spinning = false;
            _showConfetti = true;
          });
          _celebrateCtrl.reset();
          _celebrateCtrl.forward();
          showDialog(
            context: context,
            builder: (_) => AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Text('🎉 Congratulations!', textAlign: TextAlign.center),
              content: Text(
                'You won $label!\nIt has been added to your wallet.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              actionsAlignment: MainAxisAlignment.center,
              actions: [
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFF97316)),
                  child: const Text('Awesome!', style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          );
        }
        return;
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not spin: $e')),
        );
      }
    }
    if (mounted) setState(() => _spinning = false);
  }

  @override
  Widget build(BuildContext context) {
    final totalLeft = _dailyRemaining + _extraSpins;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFFFFFFF), Color(0xFFF5F3FF), Color(0xFFFFFFFF)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : Stack(
                  children: [
                    SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8)],
                                ),
                                child: IconButton(
                                  icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF0F172A), size: 18),
                                  onPressed: () => Navigator.pop(context),
                                ),
                              ),
                              const Expanded(
                                child: Column(
                                  children: [
                                    Text('iraQ', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF0F172A), height: 1)),
                                    Text('BID', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFFF59E0B), letterSpacing: 1.5)),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 44),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Text('Spin the Wheel', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
                          const SizedBox(height: 4),
                          const Text('Spin and win credits!', style: TextStyle(fontSize: 14, color: Color(0xFF475569))),
                          const SizedBox(height: 16),
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              Positioned(
                                left: 0,
                                bottom: 10,
                                child: Transform.rotate(
                                  angle: -0.15,
                                  child: const Icon(Icons.card_giftcard_rounded, size: 46, color: Color(0xFF9333EA)),
                                ),
                              ),
                              Positioned(
                                right: 0,
                                bottom: 10,
                                child: Transform.rotate(
                                  angle: 0.15,
                                  child: const Icon(Icons.card_giftcard_rounded, size: 46, color: Color(0xFFEC4899)),
                                ),
                              ),
                              Column(
                                children: [
                                  Stack(
                                    alignment: Alignment.topCenter,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.only(top: 14),
                                        child: AnimatedBuilder(
                                          animation: _ledCtrl,
                                          builder: (_, __) => Transform.rotate(
                                            angle: _currentAngle,
                                            child: SizedBox(
                                              width: 270,
                                              height: 270,
                                              child: CustomPaint(painter: _WheelPainter(_labels, _ledCtrl.value)),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const Icon(Icons.arrow_drop_down_rounded, size: 48, color: Color(0xFFF59E0B)),
                                    ],
                                  ),
                                  Container(
                                    width: 185,
                                    height: 18,
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(colors: [Color(0xFF6D28D9), Color(0xFFF59E0B), Color(0xFF6D28D9)]),
                                      borderRadius: BorderRadius.circular(20),
                                      boxShadow: [BoxShadow(color: const Color(0xFFF59E0B).withValues(alpha: 0.5), blurRadius: 14, spreadRadius: 1)],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 22),
                          Container(
                            width: double.infinity,
                            height: 54,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [Color(0xFFFB923C), Color(0xFFEA580C)]),
                              borderRadius: BorderRadius.circular(27),
                              boxShadow: [BoxShadow(color: const Color(0xFFEA580C).withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 5))],
                            ),
                            child: ElevatedButton.icon(
                              onPressed: _spinning ? null : _spinNow,
                              icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                              label: Text(_spinning ? 'Spinning...' : 'Spin Now', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(27)),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      const Icon(Icons.confirmation_number_rounded, color: Color(0xFFF97316), size: 24),
                                      const SizedBox(width: 8),
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text("Today's Attempts", style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                                          Text('$totalLeft / ${1 + _extraSpins}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Container(width: 1, height: 32, color: const Color(0xFFE2E8F0)),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: InkWell(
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
                                    child: const Row(
                                      children: [
                                        Icon(Icons.group_add_rounded, color: Color(0xFF7C3AED), size: 24),
                                        SizedBox(width: 8),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text('Extra Attempts', style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                                              Text('Invite Friends', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
                                            ],
                                          ),
                                        ),
                                        Icon(Icons.chevron_right_rounded, color: Color(0xFF64748B)),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.info_rounded, color: Color(0xFF7C3AED), size: 20),
                                    SizedBox(width: 8),
                                    Text('How It Works', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
                                  ],
                                ),
                                SizedBox(height: 10),
                                Row(
                                  children: [
                                    Icon(Icons.calendar_today_rounded, color: Color(0xFF7C3AED), size: 16),
                                    SizedBox(width: 8),
                                    Text('Get 1 free spin every day.', style: TextStyle(fontSize: 13, color: Color(0xFF475569))),
                                  ],
                                ),
                                SizedBox(height: 8),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(Icons.person_add_alt_1_rounded, color: Color(0xFF7C3AED), size: 16),
                                    SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Get additional spins for each friend who downloads the app and creates an account.',
                                        style: TextStyle(fontSize: 13, color: Color(0xFF475569)),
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
                    if (_showConfetti)
                      IgnorePointer(
                        child: AnimatedBuilder(
                          animation: _celebrateCtrl,
                          builder: (_, __) => CustomPaint(
                            size: MediaQuery.of(context).size,
                            painter: _ConfettiPainter(_celebrateCtrl.value),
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

class _WheelPainter extends CustomPainter {
  final List<String> labels;
  final double ledPhase;
  _WheelPainter(this.labels, this.ledPhase);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final sweep = (2 * pi) / labels.length;

    canvas.drawCircle(center, radius, Paint()..color = const Color(0xFFF59E0B));
    canvas.drawCircle(center, radius - 4, Paint()..color = const Color(0xFFD97706));

    for (int b = 0; b < 18; b++) {
      final a = (2 * pi / 18) * b;
      final bx = center.dx + (radius - 6) * cos(a);
      final by = center.dy + (radius - 6) * sin(a);
      final lit = (b.isEven ? ledPhase : 1.0 - ledPhase) > 0.45;
      canvas.drawCircle(Offset(bx, by), 3.3, Paint()..color = lit ? const Color(0xFFFEF08A) : const Color(0xFF92400E));
    }

    final innerR = radius - 14;
    for (int i = 0; i < labels.length; i++) {
      final paint = Paint()..color = i.isEven ? const Color(0xFF6D28D9) : const Color(0xFFF97316);
      final startAngle = -pi / 2 - sweep / 2 + i * sweep;
      canvas.drawArc(Rect.fromCircle(center: center, radius: innerR), startAngle, sweep, true, paint);

      final textAngle = startAngle + sweep / 2;
      final cx = center.dx + (innerR * 0.72) * cos(textAngle);
      final cy = center.dy + (innerR * 0.72) * sin(textAngle);
      canvas.drawCircle(Offset(cx, cy), 9, Paint()..color = const Color(0xFFFACC15));
      canvas.drawCircle(Offset(cx, cy), 9, Paint()..color = const Color(0xFFB45309)..style = PaintingStyle.stroke..strokeWidth = 1.5);

      final tx = center.dx + (innerR * 0.50) * cos(textAngle);
      final ty = center.dy + (innerR * 0.50) * sin(textAngle);
      final tp = TextPainter(
        text: TextSpan(text: labels[i], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(tx - tp.width / 2, ty - tp.height / 2));
    }

    canvas.drawCircle(center, 24, Paint()..color = const Color(0xFFEA580C));
    canvas.drawCircle(center, 24, Paint()..color = const Color(0xFFFDE047)..style = PaintingStyle.stroke..strokeWidth = 3);
  }

  @override
  bool shouldRepaint(covariant _WheelPainter oldDelegate) => oldDelegate.ledPhase != ledPhase;
}

class _ConfettiPainter extends CustomPainter {
  final double t;
  _ConfettiPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    if (t >= 1.0) return;
    final colors = [const Color(0xFFF59E0B), const Color(0xFF9333EA), const Color(0xFFEC4899), const Color(0xFF10B981)];
    final rng = Random(42);
    for (int i = 0; i < 40; i++) {
      final x = rng.nextDouble() * size.width;
      final y = (rng.nextDouble() * size.height * 0.4) + (t * size.height * 0.7);
      final paint = Paint()..color = colors[i % colors.length].withValues(alpha: (1.0 - t).clamp(0.0, 1.0));
      canvas.drawRect(Rect.fromCenter(center: Offset(x, y), width: 8, height: 12), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) => oldDelegate.t != t;
}
