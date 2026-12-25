import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../services/language_service.dart';
import '../services/seller_marketplace_service.dart';
import '../services/storage_service.dart';
import '../widgets/language_dropdown_button.dart';
import '../widgets/sellers_bottom_nav_bar.dart';
import '../widgets/translated_text.dart';

/// Dedicated Sellers Bids screen — shows ONLY bids placed on Sellers listings.
/// Zero emojis used.
class SellerBidsScreen extends StatefulWidget {
  const SellerBidsScreen({super.key});

  @override
  State<SellerBidsScreen> createState() => _SellerBidsScreenState();
}

class _SellerBidsScreenState extends State<SellerBidsScreen> {
  bool _loading = true;
  bool _loggedIn = true;
  List<Map<String, dynamic>> _items = [];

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
        if (mounted) {
          setState(() {
            _loggedIn = false;
            _loading = false;
          });
        }
        return;
      }
      final list = await sellerMarketplaceService.fetchMySellerBids();
      if (mounted) {
        setState(() {
          _loggedIn = true;
          _items = list;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _fmt(dynamic v) {
    final n = double.tryParse('${v ?? 0}') ?? 0;
    return n % 1 == 0 ? '\$${n.toInt()}' : '\$${n.toStringAsFixed(2)}';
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
            bottomNavigationBar: const SellersBottomNavBar(currentRoute: '/seller-bids'),
            body: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                    child: Row(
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
                        LanguageDropdownButton(compact: true, onChanged: () => setState(() {})),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                    child: Align(
                      alignment: isRTL ? Alignment.centerRight : Alignment.centerLeft,
                      child: Text(
                        LanguageService.tr('Seller Bids', 'مزايدات البائعين', 'مەزادی فرۆشیاران', 'Satıcı Teklifleri'),
                        style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
                      ),
                    ),
                  ),
                  Expanded(
                    child: _loading
                        ? const Center(child: CircularProgressIndicator(color: Color(0xFF0284C7)))
                        : (!_loggedIn || _items.isEmpty)
                            ? _buildEmpty()
                            : RefreshIndicator(
                                color: const Color(0xFF0284C7),
                                onRefresh: _load,
                                child: ListView.builder(
                                  physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                                  itemCount: _items.length,
                                  itemBuilder: (_, idx) => _buildCard(_items[idx]),
                                ),
                              ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCard(Map<String, dynamic> item) {
    final imgs = SellerMarketplaceService.parseImages(item['images']);
    final img = imgs.isNotEmpty ? imgs.first : '';
    final status = (item['status'] ?? '').toString();
    final isWinning = item['is_winning'] == true;
    final badgeBg = status != 'live'
        ? (isWinning ? const Color(0xFFDCFCE7) : const Color(0xFFF1F5F9))
        : (isWinning ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2));
    final badgeFg = status != 'live'
        ? (isWinning ? const Color(0xFF15803D) : const Color(0xFF475569))
        : (isWinning ? const Color(0xFF15803D) : const Color(0xFFDC2626));
    final badgeText = status != 'live'
        ? (isWinning
            ? LanguageService.tr('Won', 'فائز', 'براوە', 'Kazanıldı')
            : LanguageService.tr('Ended', 'انتهى', 'تەواوبوو', 'Bitti'))
        : (isWinning
            ? LanguageService.tr('Winning', 'متصدر', 'پێشەنگ', 'Önde')
            : LanguageService.tr('Outbid', 'تم التجاوز', 'پێشێلکرا', 'Geçildi'));

    return GestureDetector(
      onTap: () => context.push('/seller-product/${item['id']}').then((_) => _load()),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 3))],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 78,
                height: 78,
                color: const Color(0xFFF8FAFC),
                child: img.isNotEmpty
                    ? CachedNetworkImage(imageUrl: img, fit: BoxFit.cover)
                    : const Icon(Icons.inventory_2_outlined, color: Color(0xFF94A3B8), size: 30),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TranslatedText(
                          (item['title'] ?? '').toString(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(10)),
                        child: Text(badgeText, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: badgeFg)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Text(
                        '${LanguageService.tr('My Bid:', 'مزايدتي:', 'مەزادم:', 'Teklifim:')} ',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                      ),
                      Text(
                        _fmt(item['my_highest_bid']),
                        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: Color(0xFF0284C7)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Text(
                        '${LanguageService.tr('Current Bid:', 'الحالي:', 'ئێستا:', 'Güncel:')} ',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                      ),
                      Text(
                        _fmt(item['current_bid']),
                        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: Color(0xFFFF6B00)),
                      ),
                      const Spacer(),
                      const Icon(Icons.gavel_rounded, size: 13, color: Color(0xFF64748B)),
                      const SizedBox(width: 3),
                      Text('${item['bids_count'] ?? 0}', style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B), fontWeight: FontWeight.w700)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: const BoxDecoration(color: Color(0xFFE0F2FE), shape: BoxShape.circle),
              child: const Icon(Icons.gavel_rounded, size: 40, color: Color(0xFF0284C7)),
            ),
            const SizedBox(height: 16),
            Text(
              LanguageService.tr('No Seller Bids Yet', 'لا توجد مزايدات على البائعين', 'هێشتا هیچ مەزادێک نییە', 'Henüz Satıcı Teklifi Yok'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
            ),
            const SizedBox(height: 6),
            Text(
              LanguageService.tr(
                'Place bids on live seller auctions to track them here.',
                'شارك في مزادات البائعين لتتبعها هنا.',
                'لە مەزادی فرۆشیاران بەشدار بە بۆ شوێنکەوتن لێرە.',
                'Burada takip etmek için satıcı müzayedelerine teklif verin.',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: () => context.go(_loggedIn ? '/sellers' : '/auth'),
              icon: Icon(_loggedIn ? Icons.explore_rounded : Icons.login_rounded, color: Colors.white, size: 18),
              label: Text(
                _loggedIn
                    ? LanguageService.tr('Explore Sellers', 'تصفح البائعين', 'بینینی فرۆشیاران', 'Satıcıları Keşfet')
                    : LanguageService.tr('Log In', 'تسجيل الدخول', 'چوونەژوورەوە', 'Giriş Yap'),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0284C7),
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
