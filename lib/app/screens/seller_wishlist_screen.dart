import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../services/language_service.dart';
import '../services/seller_marketplace_service.dart';
import '../services/storage_service.dart';
import '../widgets/language_dropdown_button.dart';
import '../widgets/sellers_bottom_nav_bar.dart';
import '../widgets/iraq_bid_brand_logo.dart';

/// Dedicated Sellers Wishlist screen — shows ONLY favorites from Sellers listings.
/// Zero emojis used.
class SellerWishlistScreen extends StatefulWidget {
  const SellerWishlistScreen({super.key});

  @override
  State<SellerWishlistScreen> createState() => _SellerWishlistScreenState();
}

class _SellerWishlistScreenState extends State<SellerWishlistScreen> {
  bool _loading = true;
  bool _loggedIn = true;
  String _category = 'All';
  List<Map<String, dynamic>> _items = [];

  static const List<Map<String, String>> _cats = [
    {'id': 'All', 'en': 'All', 'ar': 'الكل', 'ku': 'هەموو', 'tr': 'Tümü'},
    {'id': 'Electronics', 'en': 'Electronics', 'ar': 'إلكترونيات', 'ku': 'ئەلیکترۆنیات', 'tr': 'Elektronik'},
    {'id': 'Luxury', 'en': 'Luxury', 'ar': 'فاخرة', 'ku': 'لوکس', 'tr': 'Lüks'},
    {'id': 'Shoes', 'en': 'Shoes', 'ar': 'أحذية', 'ku': 'پێڵاو', 'tr': 'Ayakkabı'},
    {'id': 'Fashion', 'en': 'Fashion', 'ar': 'أزياء', 'ku': 'فاشن', 'tr': 'Moda'},
    {'id': 'Home', 'en': 'Home', 'ar': 'المنزل', 'ku': 'ماڵ', 'tr': 'Ev'},
  ];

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
      final list = await sellerMarketplaceService.fetchMySellerWishlist();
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

  Future<void> _remove(int id) async {
    HapticFeedback.selectionClick();
    try {
      await sellerMarketplaceService.toggleSellerWishlist(id);
      setState(() => _items.removeWhere((e) => (e['id'] as num?)?.toInt() == id));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _category == 'All'
        ? _items
        : _items.where((e) => (e['category'] ?? '').toString().toLowerCase() == _category.toLowerCase()).toList();

    return ValueListenableBuilder<Locale>(
      valueListenable: LanguageService.languageNotifier,
      builder: (context, _, __) {
        final isRTL = LanguageService.isRTL;
        return Directionality(
          textDirection: isRTL ? TextDirection.rtl : TextDirection.ltr,
          child: Scaffold(
            backgroundColor: const Color(0xFFF8FAFC),
            bottomNavigationBar: const SellersBottomNavBar(currentRoute: '/seller-wishlist'),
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
                            child: const IraqBidBrandLogo(height: 34),
                          ),
                        ),
                        LanguageDropdownButton(compact: true, onChanged: () => setState(() {})),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    child: Align(
                      alignment: isRTL ? Alignment.centerRight : Alignment.centerLeft,
                      child: Text(
                        LanguageService.tr('Seller Favorites', 'مفضلة البائعين', 'دڵخوازەکانی فرۆشیاران', 'Satıcı Favorileri'),
                        style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 38,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _cats.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, idx) {
                        final c = _cats[idx];
                        final active = _category == c['id'];
                        return GestureDetector(
                          onTap: () => setState(() => _category = c['id']!),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: active ? const Color(0xFF0284C7) : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: active ? const Color(0xFF0284C7) : const Color(0xFFE2E8F0)),
                            ),
                            child: Text(
                              LanguageService.tr(c['en']!, c['ar']!, c['ku']!, c['tr']!),
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: active ? Colors.white : const Color(0xFF0F172A)),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: _loading
                        ? const Center(child: CircularProgressIndicator(color: Color(0xFF0284C7)))
                        : (!_loggedIn || filtered.isEmpty)
                            ? _buildEmpty()
                            : RefreshIndicator(
                                color: const Color(0xFF0284C7),
                                onRefresh: _load,
                                child: GridView.builder(
                                  physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    mainAxisSpacing: 12,
                                    crossAxisSpacing: 12,
                                    childAspectRatio: 0.75,
                                  ),
                                  itemCount: filtered.length,
                                  itemBuilder: (_, idx) {
                                    final item = filtered[idx];
                                    final id = (item['id'] as num).toInt();
                                    final imgs = SellerMarketplaceService.parseImages(item['images']);
                                    final img = imgs.isNotEmpty ? imgs.first : '';
                                    final isAuction = item['selling_method'] == 'auction';
                                    final cur = double.tryParse('${item['current_bid'] ?? 0}') ?? 0;
                                    final start = double.tryParse('${item['starting_bid'] ?? 1}') ?? 1;
                                    final price = isAuction ? (cur > 0 ? cur : start) : (double.tryParse('${item['selling_price'] ?? 0}') ?? 0);
                                    return GestureDetector(
                                      onTap: () => context.push('/seller-product/$id').then((_) => _load()),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(18),
                                          border: Border.all(color: const Color(0xFFE2E8F0)),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Expanded(
                                              child: Stack(
                                                children: [
                                                  ClipRRect(
                                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(17)),
                                                    child: Container(
                                                      width: double.infinity,
                                                      height: double.infinity,
                                                      color: const Color(0xFFF8FAFC),
                                                      child: img.isNotEmpty
                                                          ? CachedNetworkImage(imageUrl: img, fit: BoxFit.cover)
                                                          : const Icon(Icons.inventory_2_outlined, color: Color(0xFF94A3B8), size: 32),
                                                    ),
                                                  ),
                                                  Positioned(
                                                    top: 8,
                                                    right: 8,
                                                    child: GestureDetector(
                                                      onTap: () => _remove(id),
                                                      child: Container(
                                                        width: 30,
                                                        height: 30,
                                                        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                                                        child: const Icon(Icons.favorite_rounded, size: 17, color: Color(0xFFEF4444)),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Padding(
                                              padding: const EdgeInsets.all(10),
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    (item['title'] ?? '').toString(),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    SellerMarketplaceService.formatIqd(price),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: Color(0xFFFF6B00)),
                                                  ),
                                                ],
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
                ],
              ),
            ),
          ),
        );
      },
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
              decoration: const BoxDecoration(color: Color(0xFFFEE2E2), shape: BoxShape.circle),
              child: const Icon(Icons.favorite_rounded, size: 40, color: Color(0xFFEF4444)),
            ),
            const SizedBox(height: 16),
            Text(
              LanguageService.tr('No Favorites Yet', 'لا توجد منتجات مفضلة', 'هیچ کاڵایەکی دڵخواز نییە', 'Henüz Favori Yok'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
            ),
            const SizedBox(height: 6),
            Text(
              LanguageService.tr(
                'Tap the heart on any seller product to save it here.',
                'اضغط على القلب في أي منتج للبائع لحفظه هنا.',
                'دڵ لەسەر هەر کاڵایەکی فرۆشیار دابگرە بۆ هەڵگرتن لێرە.',
                'Buraya kaydetmek için herhangi bir satıcı ürününde kalbe dokunun.',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
            ),
          ],
        ),
      ),
    );
  }
}
