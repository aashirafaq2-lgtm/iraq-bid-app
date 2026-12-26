import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import '../services/language_service.dart';
import '../services/seller_marketplace_service.dart';
import '../widgets/sellers_bottom_nav_bar.dart';
import '../widgets/language_dropdown_button.dart';
import '../widgets/iraq_bid_brand_logo.dart';

class SellerStoreScreen extends StatefulWidget {
  final int sellerId;
  const SellerStoreScreen({super.key, required this.sellerId});

  @override
  State<SellerStoreScreen> createState() => _SellerStoreScreenState();
}

class _SellerStoreScreenState extends State<SellerStoreScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  Map<String, dynamic>? _store;
  List<Map<String, dynamic>> _listings = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await sellerMarketplaceService.fetchStore(widget.sellerId);
      if (mounted) {
        setState(() {
          _store = data['store'] is Map ? Map<String, dynamic>.from(data['store']) : null;
          _listings = (data['listings'] is List)
              ? (data['listings'] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
              : [];
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = q.isEmpty
        ? _listings
        : _listings.where((e) => (e['title'] ?? '').toString().toLowerCase().contains(q)).toList();

    return ValueListenableBuilder<Locale>(
      valueListenable: LanguageService.languageNotifier,
      builder: (context, _, __) {
        final isRTL = LanguageService.isRTL;
        final storeName = (_store?['name'] ?? 'Seller Store').toString();
        final city = (_store?['city'] ?? 'Iraq').toString();
        return Directionality(
          textDirection: isRTL ? TextDirection.rtl : TextDirection.ltr,
          child: Scaffold(
            backgroundColor: const Color(0xFFF8FAFC),
            bottomNavigationBar: const SellersBottomNavBar(currentRoute: '/sellers'),
            body: SafeArea(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFFFF6B00)))
                  : CustomScrollView(
                      physics: const BouncingScrollPhysics(),
                      slivers: [
                        // Top bar with original logo
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                            child: Row(
                              children: [
                                _btn(isRTL ? Icons.chevron_right_rounded : Icons.chevron_left_rounded, () => context.pop()),
                                Expanded(
                                  child: Center(
                                    child: const IraqBidBrandLogo(height: 34),
                                  ),
                                ),
                                LanguageDropdownButton(compact: true, onChanged: () => setState(() {})),
                                const SizedBox(width: 6),
                                Builder(
                                  builder: (btnCtx) => _btn(Icons.share_outlined, () async {
                                    final messenger = ScaffoldMessenger.of(btnCtx);
                                    final shareText = '$storeName - ${LanguageService.tr('IRAQ BID Sellers', 'بائعي مزاد العراق', 'فرۆشیارانی مزادی عێراق', 'IRAQ BID Satıcılar')}\nhttps://link.iraqbid.net/seller-store/${widget.sellerId}';
                                    try {
                                      final box = btnCtx.findRenderObject() as RenderBox?;
                                      final origin = box != null ? (box.localToGlobal(Offset.zero) & box.size) : null;
                                      await Share.share(shareText, sharePositionOrigin: origin);
                                    } catch (_) {
                                      await Clipboard.setData(ClipboardData(text: shareText));
                                      if (mounted) {
                                        messenger.showSnackBar(
                                          SnackBar(
                                            backgroundColor: const Color(0xFF16A34A),
                                            content: Text(LanguageService.tr('Store link copied to clipboard', 'تم نسخ رابط المتجر', 'لینکی دوکان کۆپی کرا', 'Mağaza bağlantısı kopyalandı')),
                                          ),
                                        );
                                      }
                                    }
                                  }),
                                ),
                              ],
                            ),
                          ),
                        ),
                        // Store Cover Banner + Overlapping Logo
                        SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Container(
                                    height: 120,
                                    width: double.infinity,
                                    margin: const EdgeInsets.symmetric(horizontal: 14),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(20),
                                      gradient: const LinearGradient(
                                        colors: [Color(0xFF4338CA), Color(0xFF6D28D9), Color(0xFF7C3AED)],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                    ),
                                    child: Align(
                                      alignment: Alignment.centerRight,
                                      child: Padding(
                                        padding: const EdgeInsets.only(right: 26),
                                        child: Icon(Icons.store_mall_directory_rounded, size: 70, color: Colors.white.withValues(alpha: 0.25)),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: isRTL ? null : 28,
                                    right: isRTL ? 28 : null,
                                    bottom: -30,
                                    child: Container(
                                      width: 72,
                                      height: 72,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(18),
                                        border: Border.all(color: Colors.white, width: 3),
                                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 12, offset: const Offset(0, 4))],
                                      ),
                                      child: const Icon(Icons.storefront_rounded, size: 36, color: Color(0xFF4338CA)),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Padding(
                                padding: EdgeInsets.only(left: isRTL ? 16 : 112, right: isRTL ? 112 : 16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            storeName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        const Icon(Icons.verified_rounded, color: Color(0xFFFF6B00), size: 20),
                                      ],
                                    ),
                                    Text(
                                      '$city · ${_listings.length} ${LanguageService.tr('Live Products', 'منتجات نشطة', 'کاڵای چالاک', 'Aktif Ürün')}',
                                      style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Search bar
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 20, 16, 14),
                            child: Container(
                              height: 44,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: TextField(
                                controller: _searchCtrl,
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  hintText: LanguageService.tr('Search in this store...', 'ابحث في هذا المتجر...', 'لەەم دوکانە بگەڕێ...', 'Bu mağazada ara...'),
                                  prefixIcon: const Icon(Icons.search_rounded, size: 20, color: Color(0xFF64748B)),
                                  border: InputBorder.none,
                                  contentPadding: const EdgeInsets.symmetric(vertical: 11),
                                ),
                              ),
                            ),
                          ),
                        ),
                        // Grid
                        if (filtered.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: Text(
                                LanguageService.tr('No live products in this store.', 'لا توجد منتجات نشطة في هذا المتجر.', 'هیچ کاڵایەکی چالاک لەم دوکانەدا نییە.', 'Bu mağazada aktif ürün yok.'),
                                style: const TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                              ),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                            sliver: SliverGrid(
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                                childAspectRatio: 0.74,
                              ),
                              delegate: SliverChildBuilderDelegate((_, idx) {
                                final item = filtered[idx];
                                final imgs = SellerMarketplaceService.parseImages(item['images']);
                                final img = imgs.isNotEmpty ? imgs.first : '';
                                final isAuction = item['selling_method'] == 'auction';
                                final cur = double.tryParse('${item['current_bid'] ?? 0}') ?? 0;
                                final start = double.tryParse('${item['starting_bid'] ?? 1}') ?? 1;
                                final price = isAuction ? (cur > 0 ? cur : start) : (double.tryParse('${item['selling_price'] ?? 0}') ?? 0);
                                return TweenAnimationBuilder<double>(
                                  tween: Tween(begin: 0, end: 1),
                                  duration: Duration(milliseconds: 280 + (idx.clamp(0, 8) * 55)),
                                  curve: Curves.easeOutCubic,
                                  builder: (_, val, child) => Opacity(
                                    opacity: val,
                                    child: Transform.translate(offset: Offset(0, (1 - val) * 16), child: child),
                                  ),
                                  child: GestureDetector(
                                    onTap: () => context.push('/seller-product/${item['id']}'),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(18),
                                        border: Border.all(color: const Color(0xFFE2E8F0)),
                                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 3))],
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: ClipRRect(
                                              borderRadius: const BorderRadius.vertical(top: Radius.circular(17)),
                                              child: Container(
                                                width: double.infinity,
                                                color: const Color(0xFFF8FAFC),
                                                child: img.isNotEmpty
                                                    ? CachedNetworkImage(imageUrl: img, fit: BoxFit.cover)
                                                    : const Icon(Icons.inventory_2_outlined, size: 32, color: Color(0xFF94A3B8)),
                                              ),
                                            ),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.all(10),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text((item['title'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                                                const SizedBox(height: 5),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                                  decoration: BoxDecoration(
                                                    color: isAuction ? const Color(0xFFFFF1E6) : const Color(0xFFF3E8FF),
                                                    borderRadius: BorderRadius.circular(7),
                                                  ),
                                                  child: Text(
                                                    isAuction
                                                        ? LanguageService.tr('Auction', 'مزاد', 'مەزاد', 'Açık Artırma')
                                                        : LanguageService.tr('Direct Buy', 'شراء مباشر', 'کڕینی ڕاستەوخۆ', 'Doğrudan Al'),
                                                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: isAuction ? const Color(0xFFEA580C) : const Color(0xFF7C3AED)),
                                                  ),
                                                ),
                                                const SizedBox(height: 5),
                                                Text(SellerMarketplaceService.formatIqd(price), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: Color(0xFFFF6B00))),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }, childCount: filtered.length),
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

  Widget _btn(IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(side: BorderSide(color: Color(0xFFE2E8F0))),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(width: 40, height: 40, child: Icon(icon, size: 22, color: const Color(0xFF0F172A))),
      ),
    );
  }
}
