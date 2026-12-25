import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/language_service.dart';
import '../services/seller_marketplace_service.dart';
import '../services/storage_service.dart';
import '../widgets/language_dropdown_button.dart';
import '../widgets/sellers_bottom_nav_bar.dart';

/// Dedicated Sellers Profile screen matching Screenshot 7 pixel-for-pixel.
/// All stats (My Bids, Items Won, Wishlist) are fetched EXCLUSIVELY from
/// Sellers tables via /api/seller-marketplace/my/profile.
/// Zero emojis used.
class SellerProfileScreen extends StatefulWidget {
  const SellerProfileScreen({super.key});

  @override
  State<SellerProfileScreen> createState() => _SellerProfileScreenState();
}

class _SellerProfileScreenState extends State<SellerProfileScreen> {
  bool _loading = true;
  int _userId = 0;
  String _name = '';
  String _phone = '';
  String _city = '';
  int _bidsCount = 0;
  int _wonsCount = 0;
  int _wishlistCount = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final ok = await StorageService.isLoggedIn();
      if (!ok) {
        if (mounted) setState(() => _loading = false);
        return;
      }
      final data = await sellerMarketplaceService.fetchMyProfile();
      _userId = int.tryParse('${data['id'] ?? 0}') ?? 0;
      _name = (data['store_name'] ?? data['name'] ?? '').toString();
      _phone = (data['phone'] ?? '').toString();
      _city = (data['city'] ?? 'Iraq').toString();
      _bidsCount = (data['my_bids_count'] is num) ? (data['my_bids_count'] as num).toInt() : 0;
      _wonsCount = (data['items_won_count'] is num) ? (data['items_won_count'] as num).toInt() : 0;
      _wishlistCount = (data['wishlist_count'] is num) ? (data['wishlist_count'] as num).toInt() : 0;
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openSupport() async {
    final uri = Uri.parse('https://wa.me/9647708152898');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _handleLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          LanguageService.tr('Log Out', 'تسجيل الخروج', 'چوونەدەرەوە', 'Çıkış Yap'),
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        content: Text(
          LanguageService.tr(
            'Are you sure you want to log out?',
            'هل أنت متأكد من تسجيل الخروج؟',
            'دڵنیایت دەتەوێت بچیتە دەرەوە؟',
            'Çıkış yapmak istediğinize emin misiniz?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(LanguageService.tr('Cancel', 'إلغاء', 'پاشگەزبوونەوە', 'İptal')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDC2626), elevation: 0),
            child: Text(
              LanguageService.tr('Log Out', 'خروج', 'چوونەدەرەوە', 'Çıkış'),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await StorageService.clearAll();
      if (mounted) context.go('/auth');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: LanguageService.languageNotifier,
      builder: (context, _, __) {
        final isRTL = LanguageService.isRTL;
        return Directionality(
          textDirection: isRTL ? TextDirection.rtl : TextDirection.ltr,
          child: Scaffold(
            backgroundColor: const Color(0xFFFFFFFF),
            bottomNavigationBar: const SellersBottomNavBar(currentRoute: '/seller-profile'),
            body: SafeArea(
              child: RefreshIndicator(
                color: const Color(0xFF0284C7),
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                  children: [
                    // Top Bar matching Screenshot 7: Back arrow + BIG logo + Language dropdown
                    Row(
                      children: [
                        IconButton(
                          icon: Icon(
                            isRTL ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded,
                            color: const Color(0xFF0F172A),
                            size: 24,
                          ),
                          onPressed: () => context.go('/sellers'),
                        ),
                        Expanded(
                          child: Center(
                            child: Image.asset(
                              'assets/images/iraq_bid_header_logo.png',
                              height: 46,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                        LanguageDropdownButton(compact: true, onChanged: () => setState(() {})),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Bold heading "My Profile"
                    Text(
                      LanguageService.tr('My Profile', 'حسابي', 'پڕۆفایلەکەم', 'Profilim'),
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF0F172A),
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 14),

                    if (_loading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 64),
                        child: Center(child: CircularProgressIndicator(color: Color(0xFF0284C7))),
                      )
                    else ...[
                      // Identity Card (Screenshot 7)
                      GestureDetector(
                        onTap: () {
                          if (_userId > 0) context.push('/seller-store/$_userId');
                        },
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.03),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Container(
                                    width: 72,
                                    height: 72,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFE0F2FE),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.person_rounded, size: 42, color: Color(0xFF0284C7)),
                                  ),
                                  Positioned(
                                    bottom: 0,
                                    right: isRTL ? null : 0,
                                    left: isRTL ? 0 : null,
                                    child: Container(
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF0284C7),
                                        shape: BoxShape.circle,
                                        border: Border.all(color: Colors.white, width: 2),
                                      ),
                                      child: const Icon(Icons.edit_rounded, size: 12, color: Colors.white),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _name.isNotEmpty
                                          ? _name
                                          : LanguageService.tr('IRAQ BID Seller', 'بائع مزاد العراق', 'فرۆشیاری مزاد العراق', 'IRAQ BID Satıcısı'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
                                    ),
                                    if (_phone.isNotEmpty) ...[
                                      const SizedBox(height: 3),
                                      Row(
                                        children: [
                                          const Icon(Icons.phone_outlined, size: 14, color: Color(0xFF475569)),
                                          const SizedBox(width: 6),
                                          Text(_phone, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Color(0xFF1E293B))),
                                        ],
                                      ),
                                    ],
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        const Icon(Icons.location_on_outlined, size: 14, color: Color(0xFF475569)),
                                        const SizedBox(width: 6),
                                        Text(
                                          _city.isNotEmpty ? _city : 'Iraq',
                                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                isRTL ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                                color: const Color(0xFF64748B),
                                size: 22,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // 3 Stat Cards matching Screenshot 7 (STRICTLY Sellers data!)
                      Row(
                        children: [
                          _statCard(
                            icon: Icons.gavel_rounded,
                            iconColor: const Color(0xFF2563EB),
                            value: '$_bidsCount',
                            label: LanguageService.tr('My Bids', 'مزايداتي', 'مەزادەکانم', 'Tekliflerim'),
                            onTap: () => context.go('/seller-bids'),
                          ),
                          const SizedBox(width: 10),
                          _statCard(
                            icon: Icons.emoji_events_rounded,
                            iconColor: const Color(0xFFF59E0B),
                            value: '$_wonsCount',
                            label: LanguageService.tr('Items Won', 'العناصر الرابحة', 'براوەکان', 'Kazanılanlar'),
                            onTap: () => context.go('/seller-wons'),
                          ),
                          const SizedBox(width: 10),
                          _statCard(
                            icon: Icons.favorite_border_rounded,
                            iconColor: const Color(0xFF9333EA),
                            value: '$_wishlistCount',
                            label: LanguageService.tr('Wishlist', 'المفضلة', 'دڵخوازەکان', 'Favoriler'),
                            onTap: () => context.go('/seller-wishlist'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Menu Card matching Screenshot 7 exactly:
                      // Sales Management | Support | About IRAQ BID | Log Out
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.03),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            _menuTile(
                              icon: Icons.trending_up_rounded,
                              iconColor: const Color(0xFF0284C7),
                              title: LanguageService.tr('Sales Management', 'إدارة المبيعات', 'بەڕێوەبردنی فرۆشتن', 'Satış Yönetimi'),
                              onTap: () => context.push('/sales-management'),
                              isRTL: isRTL,
                            ),
                            const Divider(height: 1, indent: 56, color: Color(0xFFF1F5F9)),
                            _menuTile(
                              icon: Icons.headset_mic_outlined,
                              iconColor: const Color(0xFF0F172A),
                              title: LanguageService.tr('Support', 'الدعم الفني', 'پشتگیری', 'Destek'),
                              onTap: _openSupport,
                              isRTL: isRTL,
                            ),
                            const Divider(height: 1, indent: 56, color: Color(0xFFF1F5F9)),
                            _menuTile(
                              icon: Icons.info_outline_rounded,
                              iconColor: const Color(0xFF0F172A),
                              title: LanguageService.tr('About IRAQ BID', 'عن مزاد العراق', 'دەربارەی مزاد العراق', 'IRAQ BID Hakkında'),
                              onTap: () => context.push('/terms-and-conditions'),
                              isRTL: isRTL,
                            ),
                            const Divider(height: 1, indent: 56, color: Color(0xFFF1F5F9)),
                            _menuTile(
                              icon: Icons.logout_rounded,
                              iconColor: const Color(0xFFEF4444),
                              title: LanguageService.tr('Log Out', 'تسجيل الخروج', 'چوونەدەرەوە', 'Çıkış Yap'),
                              textColor: const Color(0xFFEF4444),
                              showChevron: false,
                              onTap: _handleLogout,
                              isRTL: isRTL,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _statCard({
    required IconData icon,
    required Color iconColor,
    required String value,
    required String label,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Icon(icon, color: iconColor, size: 28),
              const SizedBox(height: 8),
              Text(
                value,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _menuTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required VoidCallback onTap,
    required bool isRTL,
    Color textColor = const Color(0xFF0F172A),
    bool showChevron = true,
  }) {
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        child: Row(
          children: [
            Icon(icon, color: iconColor, size: 24),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: textColor),
              ),
            ),
            if (showChevron)
              Icon(
                isRTL ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                color: const Color(0xFF475569),
                size: 22,
              ),
          ],
        ),
      ),
    );
  }
}
