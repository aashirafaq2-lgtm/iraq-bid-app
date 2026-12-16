import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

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
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF0F172A), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Invite Friends',
          style: TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.w800, fontSize: 18),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF6D28D9), Color(0xFF9333EA)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Column(
                children: [
                  Icon(Icons.card_giftcard_rounded, size: 54, color: Color(0xFFFBBF24)),
                  SizedBox(height: 10),
                  Text(
                    '+1 Spin Per Invite!',
                    style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Get extra spin attempts by inviting friends',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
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
                  Text('How It Works', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
                  SizedBox(height: 10),
                  Text('1. Share your invite link with your friends.', style: TextStyle(fontSize: 13, color: Color(0xFF475569))),
                  SizedBox(height: 6),
                  Text('2. Your friend downloads the app and creates an account.', style: TextStyle(fontSize: 13, color: Color(0xFF475569))),
                  SizedBox(height: 6),
                  Text('3. You get +1 spin attempt (after the account is created).', style: TextStyle(fontSize: 13, color: Color(0xFF475569))),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('Your Invite Link', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF0F172A))),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                        const SnackBar(content: Text('Spin invite link copied!')),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () {
                  final box = context.findRenderObject() as RenderBox?;
                  Share.share(
                    'Spin the Wheel & win free credits on Iraq Bid! Download the app using my link: $spinLink',
                    sharePositionOrigin: box != null ? box.localToGlobal(Offset.zero) & box.size : null,
                  );
                },
                icon: const Icon(Icons.share_rounded, color: Colors.white),
                label: const Text('Share Invite Link', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white)),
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
                        const Text('Your Invite Rewards', style: TextStyle(fontSize: 12, color: Color(0xFF6B21A8))),
                        const SizedBox(height: 4),
                        Text('+$extraSpinsEarned Spins', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF581C87))),
                      ],
                    ),
                  ),
                  Container(width: 1, height: 36, color: const Color(0xFFD8B4FE)),
                  Expanded(
                    child: Column(
                      children: [
                        const Text('Successful Invites', style: TextStyle(fontSize: 12, color: Color(0xFF6B21A8))),
                        const SizedBox(height: 4),
                        Text('$successfulInvites', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF581C87))),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
