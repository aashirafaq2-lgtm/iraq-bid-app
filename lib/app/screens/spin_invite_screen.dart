import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../services/language_service.dart';

class SpinInviteScreen extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final isAr = LanguageService.isArabic;
    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xFFFAF8FF),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
            child: Column(
              children: [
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
                          ),
                          child: const Icon(Icons.chevron_left_rounded, color: Color(0xFF0F172A), size: 24),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: Image.asset('assets/images/app_logo.png', height: 34, fit: BoxFit.contain),
                      ),
                    ),
                    const SizedBox(width: 40),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  isAr ? 'ادعُ أصدقاءك' : 'Invite Friends',
                  style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
                ),
                const SizedBox(height: 4),
                Text(
                  isAr ? 'احصل على محاولات إضافية بدعوة أصدقائك' : 'Get extra spin attempts by inviting friends',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13.5, color: Color(0xFF475569)),
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6D28D9), Color(0xFF9333EA)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.card_giftcard_rounded, size: 54, color: Color(0xFFFBBF24)),
                      const SizedBox(height: 8),
                      Text(
                        isAr ? '+1 دورة لكل دعوة!' : '+1 Spin Per Invite!',
                        style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900),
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
                  child: Row(
                    children: [
                      Column(
                        children: [
                          const Icon(Icons.groups_rounded, color: Color(0xFFF97316), size: 32),
                          const SizedBox(height: 4),
                          Text(
                            isAr ? 'كيف\nيعمل' : 'How It\nWorks',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Color(0xFF0F172A), height: 1.15),
                          ),
                        ],
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          children: [
                            _StepRow(num: '1', text: isAr ? 'شارك رابط الدعوة مع أصدقائك.' : 'Share your invite link with your friends.'),
                            const SizedBox(height: 8),
                            _StepRow(num: '2', text: isAr ? 'يحمل صديقك التطبيق وينشئ حساباً.' : 'Your friend downloads the app and creates an account.'),
                            const SizedBox(height: 8),
                            _StepRow(num: '3', text: isAr ? 'تحصل على +1 محاولة تدوير (بعد إنشاء الحساب).' : 'You get +1 spin attempt (after the account is created).'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Align(
                  alignment: isAr ? Alignment.centerRight : Alignment.centerLeft,
                  child: Text(
                    isAr ? 'رابط الدعوة الخاص بك' : 'Your Invite Link',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          spinLink,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF0F172A)),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.copy_rounded, color: Color(0xFF7C3AED), size: 20),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: spinLink));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(isAr ? 'تم نسخ رابط الدعوة!' : 'Spin invite link copied!')),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      final box = context.findRenderObject() as RenderBox?;
                      Share.share(
                        isAr
                            ? 'أدر العجلة واربح رصيد مجاني على عراق بيد! حمل التطبيق من رابطي: $spinLink'
                            : 'Spin the Wheel & win free credits on Iraq Bid! Download the app using my link: $spinLink',
                        sharePositionOrigin: box != null ? box.localToGlobal(Offset.zero) & box.size : null,
                      );
                    },
                    icon: const Icon(Icons.share_rounded, color: Colors.white),
                    label: Text(
                      isAr ? 'مشاركة رابط الدعوة' : 'Share Invite Link',
                      style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900, color: Colors.white),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF97316),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3E8FF),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              isAr ? 'مكافآت الدعوة' : 'Your Invite Rewards',
                              style: const TextStyle(fontSize: 12, color: Color(0xFF6B21A8)),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isAr ? '+$extraSpinsEarned دورات' : '+$extraSpinsEarned Spins',
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF581C87)),
                            ),
                          ],
                        ),
                      ),
                      Container(width: 1, height: 36, color: const Color(0xFFD8B4FE)),
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              isAr ? 'الدعوات الناجحة' : 'Successful Invites',
                              style: const TextStyle(fontSize: 12, color: Color(0xFF6B21A8)),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$successfulInvites',
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF581C87)),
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
          child: Text(num, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF7E22CE))),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: const TextStyle(fontSize: 12.5, color: Color(0xFF334155), fontWeight: FontWeight.w500)),
        ),
      ],
    );
  }
}
