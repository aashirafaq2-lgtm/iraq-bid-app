import 'dart:async';
import 'dart:math';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../services/language_service.dart';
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
  Timer? _countdownTimer;
  Duration _nextSpinIn = Duration.zero;

  bool _loading = true;
  bool _spinning = false;
  bool _showConfetti = false;
  String? _errorMsg;

  int _dailyRemaining = 0;
  int _extraSpins = 0;
  String _spinLink = 'https://link.iraqbid.net';
  int _successfulInvites = 0;
  int _totalExtraEarned = 0;

  List<String> _labels = ['\$0.10', '\$0.50', '\$0.75', '\$1.00', '\$1.25', '\$1.50'];

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 4200));
    _ctrl.addListener(() {
      if (_anim != null) setState(() => _currentAngle = _anim!.value);
    });
    _ledCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 750))..repeat(reverse: true);
    _celebrateCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200));
    _updateNextSpinCountdown();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) _updateNextSpinCountdown();
    });
    _loadStatus();
  }

  void _updateNextSpinCountdown() {
    final now = DateTime.now().toUtc();
    final tomorrow = DateTime.utc(now.year, now.month, now.day + 1);
    setState(() {
      _nextSpinIn = tomorrow.difference(now);
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _ctrl.dispose();
    _ledCtrl.dispose();
    _celebrateCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadStatus() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _errorMsg = null;
      });
    }
    try {
      final token = await StorageService.getToken();
      if (token == null || token.isEmpty) {
        if (mounted) {
          context.go('/auth');
        }
        return;
      }
      final res = await Dio().get(
        'https://api.iraqbid.net/api/spin/status',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      if (res.data?['success'] == true && res.data['data'] != null) {
        final d = res.data['data'];
        final rawPrizes = d['prizes'] as List<dynamic>?;
        if (mounted) {
          setState(() {
            _dailyRemaining = (d['daily_remaining'] ?? 0) as int;
            _extraSpins = (d['extra_spins'] ?? 0) as int;
            _spinLink = (d['spin_link'] ?? 'https://link.iraqbid.net').toString();
            _successfulInvites = (d['successful_invites'] ?? 0) as int;
            _totalExtraEarned = (d['total_extra_earned'] ?? 0) as int;
            if (rawPrizes != null && rawPrizes.isNotEmpty) {
              _labels = rawPrizes.map((p) => (p['label'] ?? '\$0.10').toString()).toList();
            }
            _loading = false;
          });
        }
        return;
      }
      if (mounted) {
        setState(() {
          _loading = false;
          _errorMsg = 'Unable to load spin data.';
        });
      }
    } on DioException catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _errorMsg = e.response?.data?['message']?.toString() ?? 'Network error. Please try again.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _errorMsg = 'Unable to load spin data.';
        });
      }
    }
  }

  Future<void> _spinNow() async {
    if (_spinning || _labels.isEmpty) return;
    if (_dailyRemaining + _extraSpins <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No spins remaining today. Invite friends to earn extra spins!'),
          backgroundColor: Color(0xFFEA580C),
        ),
      );
      return;
    }

    setState(() {
      _spinning = true;
      _showConfetti = false;
    });

    try {
      final token = await StorageService.getToken();
      if (token == null) {
        if (mounted) setState(() => _spinning = false);
        return;
      }
      final res = await Dio().post(
        'https://api.iraqbid.net/api/spin/play',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      if (res.data?['success'] == true && res.data['data'] != null) {
        final d = res.data['data'];
        final idx = ((d['prize_index'] ?? 0) as int).clamp(0, _labels.length - 1);
        final label = (d['prize_label'] ?? _labels[idx]).toString();

        final sliceAngle = (2 * pi) / _labels.length;
        final targetMod = (-(idx * sliceAngle)) % (2 * pi);
        final currentMod = _currentAngle % (2 * pi);
        var delta = targetMod - currentMod;
        if (delta <= 0) delta += 2 * pi;

        if (!mounted) return;
        final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
        if (reduceMotion) {
          setState(() => _currentAngle = _currentAngle + delta);
        } else {
          final endAngle = _currentAngle + (6 * 2 * pi) + delta;
          _anim = Tween<double>(begin: _currentAngle, end: endAngle).animate(
            CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic),
          );
          _ctrl.reset();
          await _ctrl.forward();
        }

        if (mounted) {
          setState(() {
            _dailyRemaining = (d['daily_remaining'] ?? 0) as int;
            _extraSpins = (d['extra_spins'] ?? 0) as int;
            _spinning = false;
            _showConfetti = !reduceMotion;
          });
          if (!reduceMotion) {
            _celebrateCtrl.reset();
            _celebrateCtrl.forward();
          }
          showDialog(
            context: context,
            builder: (_) => AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Text('🎉 Congratulations!', textAlign: TextAlign.center),
              content: Text(
                'You won $label!\nCredits have been added to your wallet.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600),
              ),
              actionsAlignment: MainAxisAlignment.center,
              actions: [
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF97316),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Awesome!', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          );
        }
        return;
      }
    } on DioException catch (e) {
      final msg = e.response?.data?['message']?.toString() ?? 'Could not complete spin. Please try again.';
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: const Color(0xFFDC2626)),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not complete spin. Please try again.')),
        );
      }
    }
    if (mounted) setState(() => _spinning = false);
  }

  @override
  Widget build(BuildContext context) {
    final isAr = LanguageService.isArabic;
    final totalLeft = _dailyRemaining + _extraSpins;
    final wheelSize = (MediaQuery.of(context).size.width * 0.72).clamp(230.0, 290.0);
    final hrs = _nextSpinIn.inHours.toString().padLeft(2, '0');
    final mins = (_nextSpinIn.inMinutes % 60).toString().padLeft(2, '0');
    final secs = (_nextSpinIn.inSeconds % 60).toString().padLeft(2, '0');

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFFFFFFF), Color(0xFFF3E8FF), Color(0xFFFAF5FF)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: Color(0xFF7C3AED)))
              : _errorMsg != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.error_outline_rounded, size: 48, color: Color(0xFF7C3AED)),
                            const SizedBox(height: 12),
                            Text(_errorMsg!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, color: Color(0xFF334155))),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: _loadStatus,
                              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFF97316)),
                              child: const Text('Retry', style: TextStyle(color: Colors.white)),
                            ),
                          ],
                        ),
                      ),
                    )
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
                                        Text('iraQ', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Color(0xFF0F172A), height: 1)),
                                        Text('BID', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFFF59E0B), letterSpacing: 1.5)),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 44),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(isAr ? 'أدر العجلة واربح' : 'Spin the Wheel', style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
                              const SizedBox(height: 4),
                              Text(isAr ? 'أدر العجلة واربح رصيد مجاني!' : 'Spin and win credits!', style: const TextStyle(fontSize: 14, color: Color(0xFF475569))),
                              const SizedBox(height: 16),
                              Stack(
                                alignment: Alignment.center,
                                children: [
                                  AnimatedBuilder(
                                    animation: _ledCtrl,
                                    builder: (_, __) => Container(
                                      width: wheelSize + 20,
                                      height: wheelSize + 20,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(0xFFF59E0B).withValues(alpha: 0.16 + 0.16 * _ledCtrl.value),
                                            blurRadius: 34,
                                            spreadRadius: 6,
                                          ),
                                          BoxShadow(
                                            color: const Color(0xFF9333EA).withValues(alpha: 0.14 + 0.10 * (1 - _ledCtrl.value)),
                                            blurRadius: 42,
                                            spreadRadius: 10,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: 0,
                                    bottom: 12,
                                    child: AnimatedBuilder(
                                      animation: _ledCtrl,
                                      builder: (_, child) => Transform.translate(
                                        offset: Offset(0, -5 * _ledCtrl.value),
                                        child: Transform.rotate(angle: -0.14, child: child),
                                      ),
                                      child: const _GiftBox(color: Color(0xFF9333EA), ribbonColor: Color(0xFFFBBF24)),
                                    ),
                                  ),
                                  Positioned(
                                    right: 0,
                                    bottom: 12,
                                    child: AnimatedBuilder(
                                      animation: _ledCtrl,
                                      builder: (_, child) => Transform.translate(
                                        offset: Offset(0, -5 * (1 - _ledCtrl.value)),
                                        child: Transform.rotate(angle: 0.14, child: child),
                                      ),
                                      child: const _GiftBox(color: Color(0xFFEC4899), ribbonColor: Color(0xFFFBBF24)),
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
                                                  width: wheelSize,
                                                  height: wheelSize,
                                                  child: CustomPaint(painter: _WheelPainter(_labels, _ledCtrl.value)),
                                                ),
                                              ),
                                            ),
                                          ),
                                          const Icon(Icons.arrow_drop_down_rounded, size: 48, color: Color(0xFFF59E0B)),
                                        ],
                                      ),
                                      Container(
                                        width: wheelSize * 0.68,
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
                              const SizedBox(height: 16),
                              if (_dailyRemaining == 0)
                                Container(
                                  margin: const EdgeInsets.only(bottom: 14),
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: const Color(0xFFE2E8F0)),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.access_time_rounded, color: Color(0xFFF97316), size: 18),
                                      const SizedBox(width: 6),
                                      Text(isAr ? 'الدورة القادمة خلال' : 'Next Spin In', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0F172A))),
                                      const SizedBox(width: 10),
                                      _TimeBox(val: hrs, label: isAr ? 'ساعة' : 'Hours'),
                                      const Padding(padding: EdgeInsets.symmetric(horizontal: 4), child: Text(':', style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFFF97316)))),
                                      _TimeBox(val: mins, label: isAr ? 'دقيقة' : 'Minutes'),
                                      const Padding(padding: EdgeInsets.symmetric(horizontal: 4), child: Text(':', style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFFF97316)))),
                                      _TimeBox(val: secs, label: isAr ? 'ثانية' : 'Seconds'),
                                    ],
                                  ),
                                ),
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
                                  label: Text(_spinning ? (isAr ? 'جاري التدوير...' : 'Spinning...') : (isAr ? 'أدر الآن' : 'Spin Now'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white)),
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
                                        onTap: () async {
                                          await Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => SpinInviteScreen(
                                                spinLink: _spinLink,
                                                successfulInvites: _successfulInvites,
                                                extraSpinsEarned: _totalExtraEarned,
                                              ),
                                            ),
                                          );
                                          _loadStatus();
                                        },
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
    ),
    );
  }
}

class _TimeBox extends StatelessWidget {
  final String val;
  final String label;
  const _TimeBox({required this.val, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFF97316),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(val, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900)),
        ),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 9, color: Color(0xFF64748B))),
      ],
    );
  }
}

class _GiftBox extends StatelessWidget {
  final Color color;
  final Color ribbonColor;
  const _GiftBox({required this.color, required this.ribbonColor});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 42,
            height: 36,
            margin: const EdgeInsets.only(top: 10),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(8),
              boxShadow: [BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 8, offset: const Offset(0, 4))],
            ),
          ),
          Container(width: 8, height: 36, margin: const EdgeInsets.only(top: 10), color: ribbonColor),
          Container(width: 42, height: 7, margin: const EdgeInsets.only(top: 10), color: ribbonColor),
          Positioned(
            top: 2,
            child: Icon(Icons.card_giftcard_rounded, size: 22, color: ribbonColor),
          ),
        ],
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
    for (int i = 0; i < 45; i++) {
      final x = rng.nextDouble() * size.width;
      final y = (rng.nextDouble() * size.height * 0.35) + (t * size.height * 0.75);
      final paint = Paint()..color = colors[i % colors.length].withValues(alpha: (1.0 - t).clamp(0.0, 1.0));
      canvas.drawRect(Rect.fromCenter(center: Offset(x, y), width: 8, height: 12), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) => oldDelegate.t != t;
}
