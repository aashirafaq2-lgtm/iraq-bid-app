import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';
import '../services/language_service.dart';
import '../services/seller_marketplace_service.dart';
import '../services/storage_service.dart';
import '../widgets/language_dropdown_button.dart';
import '../widgets/sellers_bottom_nav_bar.dart';

/// Dedicated independent Profile screen EXCLUSIVELY for the Sellers section.
/// Completely separated from "Our Products" — shows only Sellers stats
/// (Live Products, Items Sold, Warehouse) and Sellers management actions.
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
  int _liveCount = 0;
  int _soldCount = 0;
  int _warehouseCount = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final loggedIn = await StorageService.isLoggedIn();
      if (!loggedIn) {
        if (mounted) {
          setState(() => _loading = false);
        }
        return;
      }

      try {
        final profile = await apiService.getProfile();
        final data = profile['data'] is Map ? profile['data'] : profile;
        if (data is Map) {
          _userId = int.tryParse('${data['id'] ?? 0}') ?? 0;
          _name = (data['name'] ?? data['full_name'] ?? '').toString();
          _phone = (data['phone'] ?? '').toString();
          _city = (data['city'] ?? 'Iraq').toString();
        }
      } catch (_) {}

      try {
        final overview = await sellerMarketplaceService.fetchMyOverview();
        final counts = overview['counts'] is Map
            ? Map<String, dynamic>.from(overview['counts'])
            : <String, dynamic>{};
        _liveCount = (counts['live'] is num) ? (counts['live'] as num).toInt() : 0;
        _soldCount = (counts['sold'] is num) ? (counts['sold'] as num).toInt() : 0;
        final cw = (counts['company_warehouse'] is num)
            ? (counts['company_warehouse'] as num).toInt()
            : 0;
        final mw = (counts['my_warehouse'] is num)
            ? (counts['my_warehouse'] as num).toInt()
            : 0;
        _warehouseCount = cw + mw;
      } catch (_) {}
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
            'Are you sure you want to log out of your account?',
            'هل أنت متأكد من تسجيل الخروج؟',
            'دڵنیایت دەتەوێت لە هەژمارەکەت بچیتە دەرەوە؟',
            'Hesabınızdan çıkış yapmak istediğinize emin misiniz?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(LanguageService.tr('Cancel', 'إلغاء', 'پاشگەزبوونەوە', 'İptal')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              elevation: 0,
            ),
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
            backgroundColor: const Color(0xFFF8FAFC),
            bottomNavigationBar: const SellersBottomNavBar(currentRoute: '/seller-profile'),
            body: SafeArea(
              child: RefreshIndicator(
                color: const Color(0xFF7C3AED),
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                  children: [
                    // Header with BIG original logo + Language Dropdown
                    Row(
                      children: [
                        Material(
                          color: Colors.white,
                          shape: const CircleBorder(side: BorderSide(color: Color(0xFFE2E8F0))),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => context.go('/sellers'),
                            child: SizedBox(
                              width: 40,
                              height: 40,
                              child: Icon(
                                isRTL ? Icons.chevron_right_rounded : Icons.chevron_left_rounded,
                                size: 22,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                          ),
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
                        LanguageDropdownButton(
                          compact: true,
                          onChanged: () => setState(() {}),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Title
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3E8FF),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.storefront_rounded, color: Color(0xFF7C3AED), size: 22),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          LanguageService.tr(
                            'Seller Profile',
                            'حساب البائع',
                            'پڕۆفایلی فرۆشیار',
                            'Satıcı Profili',
                          ),
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    if (_loading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 64),
                        child: Center(child: CircularProgressIndicator(color: Color(0xFF7C3AED))),
                      )
                    else ...[
                      // User Identity Card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.03),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFFEDE9FE), Color(0xFFDDD6FE)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                shape: BoxShape.circle,
                                border: Border.all(color: const Color(0xFFC4B5FD), width: 2),
                              ),
                              child: const Icon(Icons.person_rounded, size: 36, color: Color(0xFF6D28D9)),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          _name.isNotEmpty
                                              ? _name
                                              : LanguageService.tr(
                                                  'IRAQ BID Seller',
                                                  'بائع مزاد العراق',
                                                  'فرۆشیاری مزاد العراق',
                                                  'IRAQ BID Satıcısı',
                                                ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w900,
                                            color: Color(0xFF0F172A),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 5),
                                      const Icon(Icons.verified_rounded, color: Color(0xFFFF6B00), size: 18),
                                    ],
                                  ),
                                  if (_phone.isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Row(
                                      children: [
                                        const Icon(Icons.phone_outlined, size: 14, color: Color(0xFF64748B)),
                                        const SizedBox(width: 5),
                                        Text(
                                          _phone,
                                          style: const TextStyle(fontSize: 13, color: Color(0xFF475569), fontWeight: FontWeight.w600),
                                        ),
                                      ],
                                    ),
                                  ],
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      const Icon(Icons.location_on_outlined, size: 14, color: Color(0xFF64748B)),
                                      const SizedBox(width: 5),
                                      Text(
                                        _city.isNotEmpty ? _city : 'Iraq',
                                        style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Sellers-Only Stats Row (NO Bids, NO Won Auctions, NO Wishlist)
                      Row(
                        children: [
                          _statCard(
                            icon: Icons.sensors_rounded,
                            color: const Color(0xFF16A34A),
                            bg: const Color(0xFFDCFCE7),
                            value: '$_liveCount',
                            label: LanguageService.tr('Live Products', 'منتجات نشطة', 'کاڵای چالاک', 'Aktif Ürün'),
                            onTap: () => context.push('/sales-management'),
                          ),
                          const SizedBox(width: 10),
                          _statCard(
                            icon: Icons.check_circle_outline_rounded,
                            color: const Color(0xFF2563EB),
                            bg: const Color(0xFFDBEAFE),
                            value: '$_soldCount',
                            label: LanguageService.tr('Items Sold', 'المباعة', 'فرۆشراوەکان', 'Satılanlar'),
                            onTap: () => context.push('/sales-management'),
                          ),
                          const SizedBox(width: 10),
                          _statCard(
                            icon: Icons.warehouse_outlined,
                            color: const Color(0xFFFF6B00),
                            bg: const Color(0xFFFFF1E6),
                            value: '$_warehouseCount',
                            label: LanguageService.tr('Warehouse', 'المخزن', 'کۆگا', 'Depo'),
                            onTap: () => context.push('/sales-management'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Sellers Menu Card
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.025),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            _menuTile(
                              icon: Icons.trending_up_rounded,
                              iconColor: const Color(0xFF0284C7),
                              bgColor: const Color(0xFFE0F2FE),
                              title: LanguageService.tr('Sales Management', 'إدارة المبيعات', 'بەڕێوەبردنی فرۆشتن', 'Satış Yönetimi'),
                              onTap: () => context.push('/sales-management'),
                              isRTL: isRTL,
                            ),
                            const Divider(height: 1, indent: 60, color: Color(0xFFF1F5F9)),
                            if (_userId > 0) ...[
                              _menuTile(
                                icon: Icons.store_mall_directory_outlined,
                                iconColor: const Color(0xFF7C3AED),
                                bgColor: const Color(0xFFF3E8FF),
                                title: LanguageService.tr('My Store', 'متجري', 'دوکانەکەم', 'Mağazam'),
                                onTap: () => context.push('/seller-store/$_userId'),
                                isRTL: isRTL,
                              ),
                              const Divider(height: 1, indent: 60, color: Color(0xFFF1F5F9)),
                            ],
                            _menuTile(
                              icon: Icons.headset_mic_outlined,
                              iconColor: const Color(0xFF0F172A),
                              bgColor: const Color(0xFFF1F5F9),
                              title: LanguageService.tr('Support', 'الدعم الفني', 'پشتگیری', 'Destek'),
                              onTap: _openSupport,
                              isRTL: isRTL,
                            ),
                            const Divider(height: 1, indent: 60, color: Color(0xFFF1F5F9)),
                            _menuTile(
                              icon: Icons.description_outlined,
                              iconColor: const Color(0xFF0F172A),
                              bgColor: const Color(0xFFF8FAFC),
                              title: LanguageService.tr('Terms & Conditions', 'الشروط والأحكام', 'مەرجەکان', 'Şartlar ve Koşullar'),
                              onTap: () => context.push('/terms-and-conditions'),
                              isRTL: isRTL,
                            ),
                            const Divider(height: 1, indent: 60, color: Color(0xFFF1F5F9)),
                            _menuTile(
                              icon: Icons.privacy_tip_outlined,
                              iconColor: const Color(0xFF0F172A),
                              bgColor: const Color(0xFFF8FAFC),
                              title: LanguageService.tr('Privacy Policy', 'سياسة الخصوصية', 'سیاسەتی نهێنی', 'Gizlilik Politikası'),
                              onTap: () => context.push('/privacy-policy'),
                              isRTL: isRTL,
                            ),
                            const Divider(height: 1, indent: 60, color: Color(0xFFF1F5F9)),
                            _menuTile(
                              icon: Icons.logout_rounded,
                              iconColor: const Color(0xFFDC2626),
                              bgColor: const Color(0xFFFEE2E2),
                              title: LanguageService.tr('Log Out', 'تسجيل الخروج', 'چوونەدەرەوە', 'Çıkış Yap'),
                              textColor: const Color(0xFFDC2626),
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
    required Color color,
    required Color bg,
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
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.025),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
                child: Icon(icon, color: color, size: 19),
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF64748B)),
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
    required Color bgColor,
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: iconColor, size: 19),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: textColor),
              ),
            ),
            if (showChevron)
              Icon(
                isRTL ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                color: const Color(0xFF94A3B8),
                size: 21,
              ),
          ],
        ),
      ),
    );
  }
}
