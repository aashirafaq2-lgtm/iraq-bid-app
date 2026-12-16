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
  Animation<double>? _anim;
  double _currentAngle = 0;

  bool _loading = true;
  bool _spinning = false;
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
    _ledCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);
    _loadStatus();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _ledCtrl.dispose();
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

    setState(() => _spinning = true);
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
          });
          showDialog(
            context: context,
            builder: (_) => AlertDialog(
              title: const Text('Congratulations!'),
              content: Text('You won $label! It has been added to your wallet.'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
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
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF0F172A), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Spin the Wheel', style: TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.w800)),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Text('Spin and win credits!', style: TextStyle(fontSize: 14, color: Color(0xFF475569))),
                  const SizedBox(height: 18),
                  Stack(
                    alignment: Alignment.topCenter,
                    children: [
                      Column(
                        children: [
                          const SizedBox(height: 14),
                          AnimatedBuilder(
                            animation: _ledCtrl,
                            builder: (_, __) => Transform.rotate(
                              angle: _currentAngle,
                              child: SizedBox(
                                width: 280,
                                height: 280,
                                child: CustomPaint(painter: _WheelPainter(_labels, _ledCtrl.value)),
                              ),
                            ),
                          ),
                          Container(
                            width: 170,
                            height: 16,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [Color(0xFF9333EA), Color(0xFFF59E0B), Color(0xFF9333EA)]),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [BoxShadow(color: const Color(0xFFF59E0B).withValues(alpha: 0.45), blurRadius: 12)],
                            ),
                          ),
                        ],
                      ),
                      const Icon(Icons.arrow_drop_down_rounded, size: 46, color: Color(0xFFF59E0B)),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _spinning ? null : _spinNow,
                      icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                      label: Text(_spinning ? 'Spinning...' : 'Spin Now', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Colors.white)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFF97316),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              const Text("Today's Attempts", style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                              const SizedBox(height: 4),
                              Text('$totalLeft / ${1 + _extraSpins}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
                            ],
                          ),
                        ),
                        Container(width: 1, height: 34, color: const Color(0xFFE2E8F0)),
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
                            child: const Column(
                              children: [
                                Text('Extra Attempts', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                                SizedBox(height: 4),
                                Text('Invite Friends >', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF7C3AED))),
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
                      color: const Color(0xFFF3E8FF),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('How It Works', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF581C87))),
                        SizedBox(height: 8),
                        Text('• Get 1 free spin every day.', style: TextStyle(fontSize: 13, color: Color(0xFF475569))),
                        SizedBox(height: 4),
                        Text('• Get additional spins for each friend who downloads the app and creates an account.', style: TextStyle(fontSize: 13, color: Color(0xFF475569))),
                      ],
                    ),
                  ),
                ],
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

    // Animated golden LED bulbs around the rim
    for (int b = 0; b < 18; b++) {
      final a = (2 * pi / 18) * b;
      final bx = center.dx + (radius - 6) * cos(a);
      final by = center.dy + (radius - 6) * sin(a);
      final lit = (b.isEven ? ledPhase : 1.0 - ledPhase) > 0.45;
      canvas.drawCircle(Offset(bx, by), 3.2, Paint()..color = lit ? const Color(0xFFFEF08A) : const Color(0xFF92400E));
    }

    final innerR = radius - 14;
    for (int i = 0; i < labels.length; i++) {
      final paint = Paint()
        ..color = i.isEven ? const Color(0xFF6D28D9) : const Color(0xFFF97316);
      final startAngle = -pi / 2 - sweep / 2 + i * sweep;
      canvas.drawArc(Rect.fromCircle(center: center, radius: innerR), startAngle, sweep, true, paint);

      final textAngle = startAngle + sweep / 2;
      final tx = center.dx + (innerR * 0.62) * cos(textAngle);
      final ty = center.dy + (innerR * 0.62) * sin(textAngle);
      final tp = TextPainter(
        text: TextSpan(text: labels[i], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(tx - tp.width / 2, ty - tp.height / 2));
    }

    canvas.drawCircle(center, 22, Paint()..color = const Color(0xFFF97316));
    canvas.drawCircle(center, 22, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 3);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
