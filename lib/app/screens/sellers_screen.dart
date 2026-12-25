import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../services/language_service.dart';
import '../services/seller_marketplace_service.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/language_dropdown_button.dart';
import '../widgets/luxury_banner_carousel.dart';
import '../widgets/translated_text.dart';

class SellersScreen extends StatefulWidget {
  const SellersScreen({super.key});

  @override
  State<SellersScreen> createState() => _SellersScreenState();
}

class _SellersScreenState extends State<SellersScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _ticker;
  Timer? _debounce;

  String _method = 'auction'; // 'auction' | 'direct_buy'
  String _category = 'All';
  int _gridColumns = 2; // 1 = 1x1, 2 = 2x2, 3 = 3x3
  bool _loading = true;
  List<Map<String, dynamic>> _items = [];
  late final AnimationController _bannerAnim;

  static const List<Map<String, dynamic>> _categories = [
    {'id': 'All', 'icon': Icons.grid_view_rounded, 'en': 'All', 'ar': 'الكل', 'ku': 'هەموو', 'tr': 'Tümü'},
    {'id': 'Luxury', 'icon': Icons.workspace_premium_outlined, 'en': 'Luxury', 'ar': 'فاخرة', 'ku': 'لوکس', 'tr': 'Lüks'},
    {'id': 'Shoes', 'icon': Icons.directions_run_rounded, 'en': 'Shoes', 'ar': 'أحذية', 'ku': 'پێڵاو', 'tr': 'Ayakkabı'},
    {'id': 'Electronics', 'icon': Icons.devices_other_rounded, 'en': 'Electronics', 'ar': 'إلكترونيات', 'ku': 'ئەلیکترۆنیات', 'tr': 'Elektronik'},
    {'id': 'Watches', 'icon': Icons.watch_outlined, 'en': 'Watches', 'ar': 'ساعات', 'ku': 'کاتژمێر', 'tr': 'Saatler'},
    {'id': 'Gaming', 'icon': Icons.sports_esports_outlined, 'en': 'Gaming', 'ar': 'ألعاب', 'ku': 'یاری', 'tr': 'Oyun'},
    {'id': 'Home', 'icon': Icons.home_outlined, 'en': 'Home', 'ar': 'المنزل', 'ku': 'ماڵ', 'tr': 'Ev'},
    {'id': 'Fashion', 'icon': Icons.checkroom_outlined, 'en': 'Fashion', 'ar': 'أزياء', 'ku': 'فاشن', 'tr': 'Moda'},
  ];

  @override
  void initState() {
    super.initState();
    _bannerAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _load();
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _bannerAnim.dispose();
    _ticker?.cancel();
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final list = await sellerMarketplaceService.fetchListings(
        method: _method,
        category: _category,
        search: _searchCtrl.text,
      );
      if (mounted) {
        setState(() {
          _items = list;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _timeLeft(dynamic endRaw) {
    if (endRaw == null) return '--';
    final end = DateTime.tryParse(endRaw.toString());
    if (end == null) return '--';
    final diff = end.difference(DateTime.now());
    if (diff.isNegative) {
      return LanguageService.tr('Ended', 'انتهى', 'تەواو بوو', 'Bitti');
    }
    if (diff.inDays > 0) return '${diff.inDays}d ${diff.inHours % 24}h';
    final h = diff.inHours;
    final m = diff.inMinutes % 60;
    return '${h}h ${m}m';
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
            bottomNavigationBar: const BottomNavBar(currentRoute: '/home'),
            body: SafeArea(
              child: RefreshIndicator(
                color: const Color(0xFFFF6B00),
                onRefresh: _load,
                child: CustomScrollView(
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  slivers: [
                    // Top Bar with original logo
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                        child: Row(
                          children: [
                            _circleBtn(
                              icon: isRTL
                                  ? Icons.chevron_right_rounded
                                  : Icons.chevron_left_rounded,
                              onTap: () =>
                                  context.canPop() ? context.pop() : context.go('/home'),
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
                      ),
                    ),

                    // 5 Animated Luxury Promo Banners Carousel
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(12, 2, 12, 12),
                        child: RepaintBoundary(child: LuxuryBannerCarousel()),
                      ),
                    ),

                    // Purple Gradient Sellers Hero Banner (matches mockup 1)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                        child: _buildHeroBanner(),
                      ),
                    ),

                    // Segmented Toggle: Bids | Direct Buy
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: _buildMethodToggle(),
                      ),
                    ),

                    // Search Bar + Filter
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Container(
                                height: 46,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(color: const Color(0xFFE2E8F0)),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.03),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: TextField(
                                  controller: _searchCtrl,
                                  onChanged: (_) {
                                    _debounce?.cancel();
                                    _debounce = Timer(const Duration(milliseconds: 350), _load);
                                  },
                                  decoration: InputDecoration(
                                    hintText: LanguageService.tr(
                                      'Search for products...',
                                      'ابحث عن المنتجات...',
                                      'بەدوای کاڵاکان بگەڕێ...',
                                      'Ürün ara...',
                                    ),
                                    hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13.5),
                                    prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF64748B), size: 20),
                                    suffixIcon: _searchCtrl.text.isNotEmpty
                                        ? IconButton(
                                            icon: const Icon(Icons.close_rounded, size: 18, color: Color(0xFF94A3B8)),
                                            onPressed: () {
                                              _searchCtrl.clear();
                                              _load();
                                            },
                                          )
                                        : null,
                                    border: InputBorder.none,
                                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: IconButton(
                                icon: const Icon(Icons.tune_rounded, color: Color(0xFF334155), size: 20),
                                onPressed: _showFilterSheet,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Category Chips
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: 42,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: _categories.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (_, idx) {
                            final c = _categories[idx];
                            final id = c['id'] as String;
                            final active = _category == id;
                            return GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _category = id);
                                _load();
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOutCubic,
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                  color: active ? const Color(0xFF0284C7) : Colors.white,
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(
                                    color: active ? const Color(0xFF0284C7) : const Color(0xFFE2E8F0),
                                  ),
                                  boxShadow: active
                                      ? [
                                          BoxShadow(
                                            color: const Color(0xFF0284C7).withValues(alpha: 0.25),
                                            blurRadius: 10,
                                            offset: const Offset(0, 3),
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      c['icon'] as IconData,
                                      size: 16,
                                      color: active ? Colors.white : const Color(0xFF334155),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      LanguageService.tr(
                                        c['en'] as String,
                                        c['ar'] as String,
                                        c['ku'] as String,
                                        c['tr'] as String,
                                      ),
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: active ? Colors.white : const Color(0xFF0F172A),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),

                    const SliverToBoxAdapter(child: SizedBox(height: 12)),

                    // Header Row: Section Title + 1x1 / 2x2 / 3x3 Grid Switcher
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _method == 'auction'
                                    ? LanguageService.tr('Live Auctions', 'المزادات المباشرة', 'مەزادە ڕاستەوخۆکان', 'Canlı Müzayedeler')
                                    : LanguageService.tr('Direct Buy Products', 'منتجات الشراء المباشر', 'کاڵای کڕینی ڕاستەوخۆ', 'Doğrudan Alım Ürünleri'),
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _gridSwitchBtn(1, Icons.view_agenda_outlined, '1x1'),
                                  _gridSwitchBtn(2, Icons.grid_view_rounded, '2x2'),
                                  _gridSwitchBtn(3, Icons.apps_rounded, '3x3'),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Content Grid
                    if (_loading)
                      const SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: CircularProgressIndicator(color: Color(0xFFFF6B00), strokeWidth: 2.6),
                        ),
                      )
                    else if (_items.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _buildEmptyState(),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(14, 0, 14, 28),
                        sliver: SliverGrid(
                          key: ValueKey('sellers_grid_$_gridColumns'),
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: _gridColumns,
                            mainAxisSpacing: _gridColumns == 3 ? 8 : 12,
                            crossAxisSpacing: _gridColumns == 1 ? 0 : (_gridColumns == 3 ? 8 : 12),
                            childAspectRatio: _gridColumns == 1 ? 2.3 : (_gridColumns == 2 ? 0.72 : 0.56),
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) => _buildProductCard(_items[index], index),
                            childCount: _items.length,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _gridSwitchBtn(int cols, IconData icon, String tip) {
    final active = _gridColumns == cols;
    return Tooltip(
      message: tip,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _gridColumns = cols);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: active ? const Color(0xFF0284C7) : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: active ? Colors.white : const Color(0xFF64748B),
              ),
              const SizedBox(width: 3),
              Text(
                tip,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: active ? Colors.white : const Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _circleBtn({required IconData icon, required VoidCallback onTap, Color color = const Color(0xFF0F172A)}) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(side: BorderSide(color: Color(0xFFE2E8F0))),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, size: 22, color: color),
        ),
      ),
    );
  }

  Widget _buildHeroBanner() {
    return Container(
      height: 132,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [Color(0xFFEDE9FE), Color(0xFFDDD6FE), Color(0xFFC4B5FD)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7C3AED).withValues(alpha: 0.16),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -18,
            top: -18,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.25),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF5B21B6), Color(0xFF7C3AED)],
                              ),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 21),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            LanguageService.tr('Sellers', 'البائعين', 'فرۆشیاران', 'Satıcılar'),
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF3B0764),
                              letterSpacing: -0.4,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        LanguageService.tr(
                          'Explore products from all sellers in one place',
                          'استكشف منتجات جميع البائعين في مكان واحد',
                          'کاڵاکانی هەموو فرۆشیاران لە یەک شوێندا ببینە',
                          'Tüm satıcıların ürünlerini tek yerde keşfedin',
                        ),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF4C1D95),
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                AnimatedBuilder(
                  animation: _bannerAnim,
                  builder: (_, child) {
                    final dy = -4.5 * _bannerAnim.value;
                    return Transform.translate(offset: Offset(0, dy), child: child);
                  },
                  child: SizedBox(
                    width: 112,
                    height: 98,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.bottomCenter,
                      children: [
                        // Soft ground shadow
                        Positioned(
                          bottom: 4,
                          child: Container(
                            width: 96,
                            height: 12,
                            decoration: BoxDecoration(
                              color: const Color(0xFF4C1D95).withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                        ),
                        // Store kiosk body
                        Positioned(
                          bottom: 10,
                          child: Container(
                            width: 78,
                            height: 60,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF4C1D95).withValues(alpha: 0.15),
                                  blurRadius: 12,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Container(
                                width: 58,
                                height: 34,
                                margin: const EdgeInsets.only(top: 10),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [Color(0xFFBAE6FD), Color(0xFFE0F2FE)],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.circular(7),
                                  border: Border.all(color: const Color(0xFF7DD3FC), width: 1.4),
                                ),
                              ),
                            ),
                          ),
                        ),
                        // Striped orange-and-white awning
                        Positioned(
                          top: 10,
                          child: Container(
                            width: 92,
                            height: 22,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFEA580C).withValues(alpha: 0.25),
                                  blurRadius: 6,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Row(
                                children: List.generate(
                                  7,
                                  (i) => Expanded(
                                    child: Container(
                                      color: i.isEven ? const Color(0xFFFF6B00) : Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        // Orange shopping bag on left
                        Positioned(
                          left: 2,
                          bottom: 8,
                          child: Container(
                            width: 28,
                            height: 30,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFFB923C), Color(0xFFEA580C)],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                              borderRadius: BorderRadius.circular(6),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFEA580C).withValues(alpha: 0.35),
                                  blurRadius: 6,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: const Center(
                              child: Icon(Icons.shopping_bag_rounded, size: 15, color: Colors.white),
                            ),
                          ),
                        ),
                        // Stacked cardboard boxes on right
                        Positioned(
                          right: 0,
                          bottom: 8,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 19,
                                height: 14,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFBBF24),
                                  borderRadius: BorderRadius.circular(3),
                                  border: Border.all(color: const Color(0xFFD97706), width: 0.8),
                                ),
                              ),
                              const SizedBox(height: 1),
                              Container(
                                width: 25,
                                height: 16,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF59E0B),
                                  borderRadius: BorderRadius.circular(3),
                                  border: Border.all(color: const Color(0xFFB45309), width: 0.8),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMethodToggle() {
    final isBids = _method == 'auction';
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () {
                if (_method == 'auction') return;
                HapticFeedback.selectionClick();
                setState(() => _method = 'auction');
                _load();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  gradient: isBids
                      ? const LinearGradient(colors: [Color(0xFFFF6B00), Color(0xFFEA580C)])
                      : null,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.gavel_rounded, size: 18, color: isBids ? Colors.white : const Color(0xFF1E293B)),
                    const SizedBox(width: 8),
                    Text(
                      LanguageService.tr('Bids', 'المزادات', 'مەزادەکان', 'Teklifler'),
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: isBids ? Colors.white : const Color(0xFF1E293B),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () {
                if (_method == 'direct_buy') return;
                HapticFeedback.selectionClick();
                setState(() => _method = 'direct_buy');
                _load();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  gradient: !isBids
                      ? const LinearGradient(colors: [Color(0xFF7C3AED), Color(0xFF5B21B6)])
                      : null,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.shopping_cart_outlined, size: 18, color: !isBids ? Colors.white : const Color(0xFF1E293B)),
                    const SizedBox(width: 8),
                    Text(
                      LanguageService.tr('Direct Buy', 'شراء مباشر', 'کڕینی ڕاستەوخۆ', 'Doğrudan Al'),
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: !isBids ? Colors.white : const Color(0xFF1E293B),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductCard(Map<String, dynamic> item, int index) {
    final id = (item['id'] as num).toInt();
    final imgs = SellerMarketplaceService.parseImages(item['images']);
    final img = imgs.isNotEmpty ? imgs.first : '';
    final isAuction = item['selling_method'] == 'auction';
    final curBid = double.tryParse('${item['current_bid'] ?? 0}') ?? 0;
    final startBid = double.tryParse('${item['starting_bid'] ?? 1}') ?? 1;
    final price = isAuction ? (curBid > 0 ? curBid : startBid) : (double.tryParse('${item['selling_price'] ?? 0}') ?? 0);
    final bidsCount = (item['bids_count'] is num) ? (item['bids_count'] as num).toInt() : 0;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 280 + (index.clamp(0, 8) * 55)),
      curve: Curves.easeOutCubic,
      builder: (_, val, child) => Opacity(
        opacity: val,
        child: Transform.translate(offset: Offset(0, (1 - val) * 18), child: child),
      ),
      child: GestureDetector(
        onTap: () => context.push('/seller-product/$id').then((_) => _load()),
        child: _gridColumns == 1
            ? _buildWideProductCard(item, img, isAuction, curBid, price, bidsCount)
            : _buildGridProductCard(item, img, isAuction, curBid, price, bidsCount, compact: _gridColumns == 3),
      ),
    );
  }

  Widget _buildWideProductCard(
    Map<String, dynamic> item,
    String img,
    bool isAuction,
    double curBid,
    double price,
    int bidsCount,
  ) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: 126,
              height: double.infinity,
              color: const Color(0xFFF8FAFC),
              child: img.isNotEmpty
                  ? CachedNetworkImage(imageUrl: img, fit: BoxFit.cover)
                  : const Center(child: Icon(Icons.inventory_2_outlined, color: Color(0xFF94A3B8), size: 32)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TranslatedText(
                  (item['title'] ?? '').toString(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isAuction ? const Color(0xFFFFF1E6) : const Color(0xFFF3E8FF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isAuction ? Icons.gavel_rounded : Icons.shopping_cart_outlined,
                        size: 12,
                        color: isAuction ? const Color(0xFFEA580C) : const Color(0xFF7C3AED),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isAuction
                            ? LanguageService.tr('Auction', 'مزاد', 'مەزاد', 'Açık Artırma')
                            : LanguageService.tr('Direct Buy', 'شراء مباشر', 'کڕینی ڕاستەوخۆ', 'Doğrudan Al'),
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: isAuction ? const Color(0xFFEA580C) : const Color(0xFF7C3AED),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      isAuction
                          ? (curBid > 0
                              ? LanguageService.tr('Current Bid:', 'المزايدة الحالية:', 'نرخی ئێستا:', 'Güncel:')
                              : LanguageService.tr('Starting Bid:', 'بداية المزاد:', 'نرخی دەستپێک:', 'Başlangıç:'))
                          : LanguageService.tr('Price:', 'السعر:', 'نرخ:', 'Fiyat:'),
                      style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '\$${price % 1 == 0 ? price.toInt() : price.toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFFFF6B00)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                if (isAuction)
                  Row(
                    children: [
                      const Icon(Icons.gavel_rounded, size: 13, color: Color(0xFF475569)),
                      const SizedBox(width: 4),
                      Text(
                        '$bidsCount ${LanguageService.tr('Bids', 'مزايدة', 'مەزاد', 'Teklif')}',
                        style: const TextStyle(fontSize: 11, color: Color(0xFF475569), fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(width: 14),
                      const Icon(Icons.schedule_rounded, size: 13, color: Color(0xFF475569)),
                      const SizedBox(width: 4),
                      Text(
                        _timeLeft(item['auction_end_time']),
                        style: const TextStyle(fontSize: 11, color: Color(0xFF475569), fontWeight: FontWeight.w600),
                      ),
                    ],
                  )
                else
                  Row(
                    children: [
                      const Icon(Icons.storefront_outlined, size: 13, color: Color(0xFF475569)),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          (item['seller_store_name'] ?? '').toString(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11, color: Color(0xFF475569), fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGridProductCard(
    Map<String, dynamic> item,
    String img,
    bool isAuction,
    double curBid,
    double price,
    int bidsCount, {
    bool compact = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(compact ? 14 : 18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: compact ? 6 : 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.vertical(top: Radius.circular(compact ? 13 : 17)),
              child: Container(
                width: double.infinity,
                height: double.infinity,
                color: const Color(0xFFF8FAFC),
                child: img.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: img,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => const Center(
                          child: Icon(Icons.image_outlined, color: Color(0xFFCBD5E1), size: 26),
                        ),
                        errorWidget: (_, __, ___) => const Center(
                          child: Icon(Icons.inventory_2_outlined, color: Color(0xFF94A3B8), size: 26),
                        ),
                      )
                    : const Center(
                        child: Icon(Icons.inventory_2_outlined, color: Color(0xFF94A3B8), size: 30),
                      ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(compact ? 6 : 10, compact ? 6 : 9, compact ? 6 : 10, compact ? 6 : 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TranslatedText(
                  (item['title'] ?? '').toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: compact ? 10.5 : 13.5, fontWeight: FontWeight.w800, color: const Color(0xFF0F172A)),
                ),
                SizedBox(height: compact ? 3 : 5),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: compact ? 5 : 8, vertical: compact ? 2 : 3),
                  decoration: BoxDecoration(
                    color: isAuction ? const Color(0xFFFFF1E6) : const Color(0xFFF3E8FF),
                    borderRadius: BorderRadius.circular(compact ? 6 : 8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isAuction ? Icons.gavel_rounded : Icons.shopping_cart_outlined,
                        size: compact ? 9.5 : 12,
                        color: isAuction ? const Color(0xFFEA580C) : const Color(0xFF7C3AED),
                      ),
                      const SizedBox(width: 3),
                      Flexible(
                        child: Text(
                          isAuction
                              ? LanguageService.tr('Auction', 'مزاد', 'مەزاد', 'Açık Artırma')
                              : LanguageService.tr('Direct Buy', 'شراء مباشر', 'کڕینی ڕاستەوخۆ', 'Doğrudan Al'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: compact ? 8.5 : 10.5,
                            fontWeight: FontWeight.w800,
                            color: isAuction ? const Color(0xFFEA580C) : const Color(0xFF7C3AED),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: compact ? 3 : 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    if (!compact) ...[
                      Flexible(
                        child: Text(
                          isAuction
                              ? (curBid > 0
                                  ? LanguageService.tr('Current Bid:', 'المزايدة الحالية:', 'نرخی ئێستا:', 'Güncel Teklif:')
                                  : LanguageService.tr('Starting Bid:', 'بداية المزاد:', 'نرخی دەستپێک:', 'Başlangıç:'))
                              : LanguageService.tr('Price:', 'السعر:', 'نرخ:', 'Fiyat:'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 10.5, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      '\$${price % 1 == 0 ? price.toInt() : price.toStringAsFixed(2)}',
                      style: TextStyle(fontSize: compact ? 12.5 : 15, fontWeight: FontWeight.w900, color: const Color(0xFFFF6B00)),
                    ),
                  ],
                ),
                if (!compact) ...[
                  const SizedBox(height: 6),
                  if (isAuction)
                    Row(
                      children: [
                        const Icon(Icons.gavel_rounded, size: 12, color: Color(0xFF475569)),
                        const SizedBox(width: 3),
                        Text(
                          '$bidsCount ${LanguageService.tr('Bids', 'مزايدة', 'مەزاد', 'Teklif')}',
                          style: const TextStyle(fontSize: 10.5, color: Color(0xFF475569), fontWeight: FontWeight.w600),
                        ),
                        const Spacer(),
                        const Icon(Icons.schedule_rounded, size: 12, color: Color(0xFF475569)),
                        const SizedBox(width: 3),
                        Text(
                          _timeLeft(item['auction_end_time']),
                          style: const TextStyle(fontSize: 10.5, color: Color(0xFF475569), fontWeight: FontWeight.w600),
                        ),
                      ],
                    )
                  else
                    Row(
                      children: [
                        const Icon(Icons.storefront_outlined, size: 12, color: Color(0xFF475569)),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            (item['seller_store_name'] ?? '').toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 10.5, color: Color(0xFF475569), fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                ] else ...[
                  const SizedBox(height: 3),
                  Text(
                    isAuction ? _timeLeft(item['auction_end_time']) : (item['seller_store_name'] ?? '').toString(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 8.5, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: const Color(0xFFF3E8FF),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Icon(Icons.storefront_outlined, size: 42, color: Color(0xFF7C3AED)),
          ),
          const SizedBox(height: 16),
          Text(
            LanguageService.tr(
              'No Seller Products Yet',
              'لا توجد منتجات للبائعين بعد',
              'هێشتا هیچ کاڵایەکی فرۆشیار نییە',
              'Henüz satıcı ürünü yok',
            ),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
          ),
          const SizedBox(height: 6),
          Text(
            LanguageService.tr(
              'List your products from Sales Management and reach all IRAQ BID buyers.',
              'أضف منتجاتك من إدارة المبيعات وتواصل مع جميع مشتري مزاد العراق.',
              'کاڵاکانت لە بەڕێوەبردنی فرۆشتن زیاد بکە و بە هەموو کڕیاران بگەیەنە.',
              'Ürünlerinizi Satış Yönetimi bölümünden ekleyin ve tüm alıcılara ulaşın.',
            ),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.4),
          ),
        ],
      ),
    );
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              LanguageService.tr('Filter by Category', 'تصفية حسب الفئة', 'فلتەر بەپێی پۆل', 'Kategoriye Göre Filtrele'),
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _categories.map((c) {
                final id = c['id'] as String;
                final active = _category == id;
                return ChoiceChip(
                  selected: active,
                  selectedColor: const Color(0xFF0284C7),
                  label: Text(
                    LanguageService.tr(c['en'] as String, c['ar'] as String, c['ku'] as String, c['tr'] as String),
                    style: TextStyle(color: active ? Colors.white : const Color(0xFF0F172A), fontWeight: FontWeight.w700),
                  ),
                  onSelected: (_) {
                    Navigator.pop(ctx);
                    setState(() => _category = id);
                    _load();
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
