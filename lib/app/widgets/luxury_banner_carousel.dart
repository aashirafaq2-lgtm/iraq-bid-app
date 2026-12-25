import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../services/api_service.dart';
import '../services/language_service.dart';

class LuxuryBannerCarousel extends StatefulWidget {
  const LuxuryBannerCarousel({super.key});

  @override
  State<LuxuryBannerCarousel> createState() => _LuxuryBannerCarouselState();
}

class _LuxuryBannerCarouselState extends State<LuxuryBannerCarousel>
    with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController(viewportFraction: 1.0);
  late final AnimationController _floatCtrl;
  int _currentPage = 0;
  Timer? _autoScrollTimer;
  List<Map<String, dynamic>> _displayBanners = [];

  static const List<Map<String, dynamic>> _luxuryBanners = [
    {
      'badge_en': 'LIVE AUCTIONS',
      'badge_ar': 'مزادات مباشرة',
      'badge_ku': 'مەزادە ڕاستەوخۆکان',
      'badge_tr': 'CANLI MÜZAYEDE',
      'title_en': 'Win Flagship Deals',
      'title_ar': 'اربح أقوى العروض',
      'title_ku': 'باشترین ئۆفەرەکان ببەرەوە',
      'title_tr': 'En İyi Fırsatları Kazan',
      'sub_en': 'Start bidding from \$1 on verified tech',
      'sub_ar': 'ابدأ المزايدة من \$1 على أحدث الأجهزة',
      'sub_ku': 'لە \$1ەوە مەزاد بکە لەسەر ئامێری نوێ',
      'sub_tr': 'Onaylı ürünlerde \$1 ile teklif ver',
      'cta_en': 'Bid Now',
      'cta_ar': 'زايد الآن',
      'cta_ku': 'ئێستا مەزاد بکە',
      'cta_tr': 'Teklif Ver',
      'gradient': [Color(0xFF0F172A), Color(0xFF1E3A8A), Color(0xFFEA580C)],
      'accent': Color(0xFFF97316),
      'image_url': 'https://images.unsplash.com/photo-1592899677977-9c10ca588bbd?w=800&q=80',
      'route': '/bids',
    },
    {
      'badge_en': 'LUXURY TIMEPIECES',
      'badge_ar': 'ساعات فاخرة',
      'badge_ku': 'کاتژمێری لوکس',
      'badge_tr': 'LÜKS SAATLER',
      'title_en': 'Swiss & Gold Icons',
      'title_ar': 'أرقى الساعات العالمية',
      'title_ku': 'بەرزترین کاتژمێرە جیهانییەکان',
      'title_tr': 'İsviçre Saat Koleksiyonu',
      'sub_en': 'Certified authentic watches & jewelry',
      'sub_ar': 'ساعات ومجوهرات أصلية مضمونة 100%',
      'sub_ku': 'کاتژمێر و زێڕی ڕەسەن و گرەنتیکراو',
      'sub_tr': 'Orijinal sertifikalı saat ve takılar',
      'cta_en': 'Explore',
      'cta_ar': 'اكتشف الآن',
      'cta_ku': 'بگەڕێ',
      'cta_tr': 'Keşfet',
      'gradient': [Color(0xFF3B0764), Color(0xFF6D28D9), Color(0xFFA855F7)],
      'accent': Color(0xFFFBBF24),
      'image_url': 'https://images.unsplash.com/photo-1523275335684-37898b6baf30?w=800&q=80',
      'route': '/home',
    },
    {
      'badge_en': 'GAMING ARENA',
      'badge_ar': 'عالم الألعاب',
      'badge_ku': 'جیهانی یارییەکان',
      'badge_tr': 'OYUN DÜNYASI',
      'title_en': 'Next-Gen Consoles',
      'title_ar': 'أقوى أجهزة الألعاب',
      'title_ku': 'بەهێزترین ئامێرەکانی یاری',
      'title_tr': 'Yeni Nesil Konsollar',
      'sub_en': 'PS5, laptops & pro wireless headsets',
      'sub_ar': 'بلايستيشن 5 ولابتوبات وسماعات احترافية',
      'sub_ku': 'پلەیستەیشن ٥ و لاپتۆپ و هێدفۆنی پڕۆ',
      'sub_tr': 'PS5, laptoplar ve kablosuz kulaklıklar',
      'cta_en': 'View Deals',
      'cta_ar': 'شاهد العروض',
      'cta_ku': 'ئۆفەرەکان ببینە',
      'cta_tr': 'Fırsatları Gör',
      'gradient': [Color(0xFF0C4A6E), Color(0xFF0284C7), Color(0xFFFB923C)],
      'accent': Color(0xFFF97316),
      'image_url': 'https://images.unsplash.com/photo-1606813907291-d86efa9b94db?w=800&q=80',
      'route': '/home',
    },
    {
      'badge_en': 'SELLERS MARKET',
      'badge_ar': 'سوق البائعين',
      'badge_ku': 'بازاڕی فرۆشیاران',
      'badge_tr': 'SATICILAR PAZARI',
      'title_en': 'Buy & Resell Easily',
      'title_ar': 'اشترِ وبِع بكل سهولة',
      'title_ku': 'بە ئاسانی بکڕە و بفرۆشە',
      'title_tr': 'Kolayca Al ve Sat',
      'sub_en': 'Company warehouse & customer stores',
      'sub_ar': 'مخزن الشركة ومتاجر العملاء الموثوقة',
      'sub_ku': 'کۆگای کۆمپانیا و فرۆشگای کڕیاران',
      'sub_tr': 'Şirket deposu ve doğrulanmış mağazalar',
      'cta_en': 'Open Sellers',
      'cta_ar': 'افتح البائعين',
      'cta_ku': 'فرۆشیاران بکەوە',
      'cta_tr': 'Satıcıları Aç',
      'gradient': [Color(0xFF4C1D95), Color(0xFF7C3AED), Color(0xFFEA580C)],
      'accent': Color(0xFFFFFFFF),
      'image_url': 'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=800&q=80',
      'route': '/sellers',
    },
    {
      'badge_en': 'SMART HOME',
      'badge_ar': 'المنزل الذكي',
      'badge_ku': 'ماڵی زیرەک',
      'badge_tr': 'AKILLI EV',
      'title_en': 'Express Iraq Delivery',
      'title_ar': 'توصيل سريع لكل العراق',
      'title_ku': 'گەیاندنی خێرا بۆ هەموو عێراق',
      'title_tr': 'Irak Geneli Hızlı Teslimat',
      'sub_en': 'Verified quality & safe doorstep shipping',
      'sub_ar': 'جودة مضمونة وشحن آمن لباب بيتك',
      'sub_ku': 'کوالێتی گرەنتیکراو و گەیاندنی سەلامەت',
      'sub_tr': 'Güvenilir kalite ve kapıya teslimat',
      'cta_en': 'Shop Now',
      'cta_ar': 'تسوق الآن',
      'cta_ku': 'ئێستا بکڕە',
      'cta_tr': 'Alışverişe Başla',
      'gradient': [Color(0xFF064E3B), Color(0xFF059669), Color(0xFFD97706)],
      'accent': Color(0xFFFDE68A),
      'image_url': 'https://images.unsplash.com/photo-1583394838336-acd977736f90?w=800&q=80',
      'route': '/sellers',
    },
  ];

  @override
  void initState() {
    super.initState();
    _displayBanners = List<Map<String, dynamic>>.from(_luxuryBanners);
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat(reverse: true);
    _startTimer();
    _loadBannersFromApi();
  }

  void _startTimer() {
    _autoScrollTimer?.cancel();
    if (_displayBanners.length <= 1) return;
    _autoScrollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !_pageController.hasClients || _displayBanners.isEmpty) return;
      final next = (_currentPage + 1) % _displayBanners.length;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 580),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  Future<void> _loadBannersFromApi() async {
    try {
      final banners = await ApiService().getBanners();
      if (!mounted || banners.isEmpty) return;
      final List<Map<String, dynamic>> apiItems = [];
      for (final b in banners) {
        final img = b['imageUrl']?.toString() ?? b['image_url']?.toString() ?? '';
        if (img.isNotEmpty) {
          apiItems.add({
            'is_api_banner': true,
            'image_url': img,
            'title': b['title']?.toString() ?? '',
            'link': b['link']?.toString() ?? '',
          });
        }
      }
      if (apiItems.isNotEmpty && mounted) {
        setState(() {
          // Always keep admin-uploaded banners FIRST (e.g. 15% off wallet banner) + 5 luxury promo banners
          _displayBanners = [...apiItems, ..._luxuryBanners];
        });
        _startTimer();
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _floatCtrl.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: LanguageService.languageNotifier,
      builder: (context, _, __) {
        final isRTL = LanguageService.isRTL;
        return Directionality(
          textDirection: isRTL ? TextDirection.rtl : TextDirection.ltr,
          child: Column(
            children: [
              SizedBox(
                height: 174,
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: (idx) => setState(() => _currentPage = idx),
                  itemCount: _displayBanners.length,
                  itemBuilder: (context, index) {
                    final b = _displayBanners[index];
                    if (b['is_api_banner'] == true) {
                      return _buildApiBanner(b);
                    }
                    return _buildLuxuryBanner(b, isRTL);
                  },
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_displayBanners.length, (i) {
                  final active = i == _currentPage;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: active ? 22 : 7,
                    height: 6,
                    decoration: BoxDecoration(
                      color: active ? const Color(0xFF0284C7) : const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  );
                }),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildApiBanner(Map<String, dynamic> b) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: CachedNetworkImage(
          imageUrl: b['image_url'],
          fit: BoxFit.cover,
          width: double.infinity,
          placeholder: (_, __) => Container(
            color: const Color(0xFF0F172A),
            child: const Center(
              child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFF97316)),
            ),
          ),
          errorWidget: (_, __, ___) => Container(
            color: const Color(0xFF1E293B),
            child: const Icon(Icons.image_not_supported_rounded, color: Colors.white54, size: 36),
          ),
        ),
      ),
    );
  }

  Widget _buildLuxuryBanner(Map<String, dynamic> b, bool isRTL) {
    final gradient = (b['gradient'] as List<Color>);
    final accent = b['accent'] as Color;
    final badge = LanguageService.tr(b['badge_en'], b['badge_ar'], b['badge_ku'], b['badge_tr']);
    final title = LanguageService.tr(b['title_en'], b['title_ar'], b['title_ku'], b['title_tr']);
    final sub = LanguageService.tr(b['sub_en'], b['sub_ar'], b['sub_ku'], b['sub_tr']);
    final cta = LanguageService.tr(b['cta_en'], b['cta_ar'], b['cta_ku'], b['cta_tr']);
    final route = b['route']?.toString() ?? '/home';

    return GestureDetector(
      onTap: () {
        if (route == '/sellers') {
          context.push('/sellers');
        } else if (route == '/bids') {
          context.go('/bids');
        }
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            begin: isRTL ? Alignment.topRight : Alignment.topLeft,
            end: isRTL ? Alignment.bottomLeft : Alignment.bottomRight,
            colors: gradient,
          ),
          boxShadow: [
            BoxShadow(
              color: gradient.first.withValues(alpha: 0.28),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            children: [
              // Ambient glow circles
              Positioned(
                top: -30,
                right: isRTL ? null : -24,
                left: isRTL ? -24 : null,
                child: Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.09),
                  ),
                ),
              ),
              Positioned(
                bottom: -40,
                left: isRTL ? null : 70,
                right: isRTL ? 70 : null,
                child: Container(
                  width: 110,
                  height: 110,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent.withValues(alpha: 0.14),
                  ),
                ),
              ),
              // Subtle shimmer band
              AnimatedBuilder(
                animation: _floatCtrl,
                builder: (_, __) => Positioned(
                  top: 0,
                  bottom: 0,
                  left: -120 + (_floatCtrl.value * 440),
                  child: Transform.rotate(
                    angle: 0.22,
                    child: Container(
                      width: 60,
                      color: Colors.white.withValues(alpha: 0.06),
                    ),
                  ),
                ),
              ),
              // Foreground content
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                child: Row(
                  children: [
                    Expanded(
                      flex: 6,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
                            ),
                            child: Text(
                              badge,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            sub,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.88),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 11),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
                            decoration: BoxDecoration(
                              color: accent == Colors.white ? Colors.white : const Color(0xFFF97316),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.18),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  cta,
                                  style: TextStyle(
                                    color: accent == Colors.white ? const Color(0xFF4C1D95) : Colors.white,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  isRTL ? Icons.arrow_back_rounded : Icons.arrow_forward_rounded,
                                  size: 13,
                                  color: accent == Colors.white ? const Color(0xFF4C1D95) : Colors.white,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 4,
                      child: AnimatedBuilder(
                        animation: _floatCtrl,
                        builder: (_, child) => Transform.translate(
                          offset: Offset(0, (_floatCtrl.value - 0.5) * 9),
                          child: child,
                        ),
                        child: Container(
                          height: 124,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 1.5),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.28),
                                blurRadius: 14,
                                offset: const Offset(0, 7),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: CachedNetworkImage(
                              imageUrl: b['image_url'],
                              fit: BoxFit.cover,
                              placeholder: (_, __) => Container(
                                color: Colors.white.withValues(alpha: 0.12),
                              ),
                              errorWidget: (_, __, ___) => Container(
                                color: Colors.white.withValues(alpha: 0.15),
                                child: const Icon(Icons.local_offer_rounded, color: Colors.white, size: 38),
                              ),
                            ),
                          ),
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
}
