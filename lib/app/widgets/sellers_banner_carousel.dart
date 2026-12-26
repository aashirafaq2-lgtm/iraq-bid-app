import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../services/language_service.dart';
import '../services/seller_marketplace_service.dart';

/// Completely independent slideshow carousel exclusively for the Sellers marketplace.
/// Reads from /api/seller-marketplace/banners (separate from Our Products /api/banners).
class SellersBannerCarousel extends StatefulWidget {
  const SellersBannerCarousel({super.key});

  @override
  State<SellersBannerCarousel> createState() => _SellersBannerCarouselState();
}

class _SellersBannerCarouselState extends State<SellersBannerCarousel> {
  final PageController _controller = PageController();
  Timer? _autoTimer;
  List<Map<String, dynamic>> _adminBanners = [];
  int _activeIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadBanners();
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadBanners() async {
    final rows = await sellerMarketplaceService.fetchSellerBanners();
    if (!mounted) return;
    setState(() {
      _adminBanners = rows
          .where((b) => SellerMarketplaceService.resolveImageUrl(b['image_url']).isNotEmpty)
          .toList();
      _activeIndex = 0;
    });
    _startAutoSlide();
  }

  int get _slideCount => _adminBanners.isNotEmpty ? _adminBanners.length : 3;

  void _startAutoSlide() {
    _autoTimer?.cancel();
    if (_slideCount <= 1) return;
    _autoTimer = Timer.periodic(const Duration(milliseconds: 4500), (_) {
      if (!mounted || !_controller.hasClients) return;
      final next = (_activeIndex + 1) % _slideCount;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: LanguageService.languageNotifier,
      builder: (context, _, __) {
        final count = _slideCount;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 162,
              child: PageView.builder(
                controller: _controller,
                itemCount: count,
                onPageChanged: (i) {
                  if (mounted) setState(() => _activeIndex = i);
                },
                itemBuilder: (context, idx) {
                  if (_adminBanners.isNotEmpty) {
                    return _buildAdminBannerSlide(_adminBanners[idx]);
                  }
                  return _buildFallbackSellerSlide(idx);
                },
              ),
            ),
            if (count > 1) ...[
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(count, (i) {
                  final active = i == _activeIndex;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    height: 6,
                    width: active ? 22 : 6,
                    decoration: BoxDecoration(
                      color: active ? const Color(0xFF7C3AED) : const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  );
                }),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildAdminBannerSlide(Map<String, dynamic> b) {
    final imgUrl = SellerMarketplaceService.resolveImageUrl(b['image_url']);
    final title = (b['title'] ?? '').toString().trim();
    final subtitle = (b['subtitle'] ?? '').toString().trim();
    final badge = (b['badge'] ?? '').toString().trim();
    final link = (b['link_url'] ?? '').toString().trim();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: GestureDetector(
        onTap: link.startsWith('/')
            ? () => context.push(link)
            : null,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            fit: StackFit.expand,
            children: [
              CachedNetworkImage(
                imageUrl: imgUrl,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF312E81), Color(0xFF6D28D9)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                ),
                errorWidget: (_, __, ___) => Container(
                  color: const Color(0xFF4338CA),
                  child: const Center(
                    child: Icon(Icons.storefront_rounded, color: Colors.white54, size: 42),
                  ),
                ),
              ),
              if (title.isNotEmpty || subtitle.isNotEmpty || badge.isNotEmpty)
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.black.withValues(alpha: 0.62),
                        Colors.black.withValues(alpha: 0.08),
                      ],
                      begin: Alignment.bottomLeft,
                      end: Alignment.topRight,
                    ),
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (badge.isNotEmpty)
                        Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFF6B00),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            badge,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      if (title.isNotEmpty)
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      if (subtitle.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: Colors.white.withValues(alpha: 0.90),
                            ),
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

  Widget _buildFallbackSellerSlide(int idx) {
    final slides = [
      {
        'badge': LanguageService.tr('SELLERS MARKETPLACE', 'سوق البائعين', 'بازاڕی فرۆشیاران', 'SATICILAR PAZARI'),
        'title': LanguageService.tr('Buy Direct in IQD', 'اشترِ مباشرة بالدینار العراقي', 'کڕینی ڕاستەوخۆ بە دینار', 'IQD ile Doğrudan Al'),
        'subtitle': LanguageService.tr(
          'Verified products listed by trusted IRAQ BID sellers',
          'منتجات موثوقة معروضة من بائعي مزاد العراق',
          'بەرهەمی دڵنیاکراو لە فرۆشیارانی مزادی عێراق',
          'Güvenilir IRAQ BID satıcılarından onaylı ürünler',
        ),
        'icon': Icons.storefront_rounded,
        'colors': const [Color(0xFF312E81), Color(0xFF6D28D9), Color(0xFF8B5CF6)],
      },
      {
        'badge': LanguageService.tr('LIVE IQD AUCTIONS', 'مزادات مباشرة بالدینار', 'مەزادی ڕاستەوخۆ بە دینار', 'CANLI IQD MEZATLARI'),
        'title': LanguageService.tr('Bid Smart with Auto Bid', 'زايد بذكاء عبر المزايدة التلقائية', 'مەزاد بکە بە مەزادی خۆکار', 'Otomatik Teklifle Kazan'),
        'subtitle': LanguageService.tr(
          'Compete in real-time seller auctions across Iraq',
          'نافس في مزادات البائعين الحية في جميع أنحاء العراق',
          'لە مەزادی ڕاستەوخۆی فرۆشیاران لە سەرانسەری عێراق بەشداربە',
          'Irak genelindeki canlı satıcı açık artırmalarına katılın',
        ),
        'icon': Icons.gavel_rounded,
        'colors': const [Color(0xFF9A3412), Color(0xFFEA580C), Color(0xFFF97316)],
      },
      {
        'badge': LanguageService.tr('SAFE DELIVERY', 'توصيل آمن ومضمون', 'گەیاندنی سەلامەت', 'GÜVENLİ TESLİMAT'),
        'title': LanguageService.tr('Company Warehouse Checked', 'مفحوصة في مستودع الشركة', 'پشکنراوە لە کۆگای کۆمپانیا', 'Şirket Deposu Onaylı'),
        'subtitle': LanguageService.tr(
          'Admin-reviewed listings with reliable doorstep delivery',
          'إعلانات مراجعة من الإدارة مع خدمة توصيل موثوقة',
          'کاڵاکان لەلایەن ئەدمینەوە پشکنراون بە گەیاندنی متمانەپێکراو',
          'Yönetici onaylı ilanlar ve güvenilir kapıya teslimat',
        ),
        'icon': Icons.local_shipping_rounded,
        'colors': const [Color(0xFF0F766E), Color(0xFF0D9488), Color(0xFF14B8A6)],
      },
    ];

    final s = slides[idx % slides.length];
    final colors = s['colors'] as List<Color>;
    final icon = s['icon'] as IconData;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: colors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: colors.first.withValues(alpha: 0.28),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              right: -24,
              bottom: -24,
              child: Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
            ),
            Positioned(
              right: 20,
              top: 0,
              bottom: 0,
              child: Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
                  ),
                  child: Icon(icon, size: 38, color: Colors.white),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 108, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      s['badge'] as String,
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    s['title'] as String,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    s['subtitle'] as String,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.88),
                      height: 1.3,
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
