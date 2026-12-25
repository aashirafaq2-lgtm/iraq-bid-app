import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../services/language_service.dart';
import '../services/seller_marketplace_service.dart';
import '../services/storage_service.dart';
import '../widgets/language_dropdown_button.dart';
import '../widgets/sellers_bottom_nav_bar.dart';
import '../widgets/translated_text.dart';

/// Dedicated Sellers Wons screen — shows ONLY auctions won & direct purchases
/// made in the Sellers section. Zero emojis used.
class SellerWonsScreen extends StatefulWidget {
  const SellerWonsScreen({super.key});

  @override
  State<SellerWonsScreen> createState() => _SellerWonsScreenState();
}

class _SellerWonsScreenState extends State<SellerWonsScreen> {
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
      final list = await sellerMarketplaceService.fetchMySellerWons();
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

  String _fmtDate(dynamic raw) {
    final dt = DateTime.tryParse((raw ?? '').toString());
    if (dt == null) return '-';
    return DateFormat('yyyy/MM/dd · HH:mm').format(dt.toLocal());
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
            bottomNavigationBar: const SellersBottomNavBar(currentRoute: '/seller-wons'),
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
                            child: Image.asset('assets/images/iraq_bid_header_logo.png', height: 46, fit: BoxFit.contain),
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
                        LanguageService.tr('Seller Wons', 'مشتريات البائعين', 'براوەکانی فرۆشیاران', 'Satıcı Kazanılanlar'),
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
    final delivery = (item['delivery_status'] ?? 'pending').toString();
    final isDelivered = delivery == 'delivered';
    final isFailed = status == 'failed_delivery' || delivery == 'failed';

    final Color stBg = isFailed
        ? const Color(0xFFFEE2E2)
        : isDelivered
            ? const Color(0xFFDCFCE7)
            : const Color(0xFFFEF3C7);
    final Color stFg = isFailed
        ? const Color(0xFFB91C1C)
        : isDelivered
            ? const Color(0xFF15803D)
            : const Color(0xFFB45309);
    final String stLabel = isFailed
        ? LanguageService.tr('Failed Delivery', 'فشل التوصيل', 'نەگەیشت', 'Teslimat Başarısız')
        : isDelivered
            ? LanguageService.tr('Delivered', 'تم التوصيل', 'گەیشت', 'Teslim Edildi')
            : LanguageService.tr('Pending Shipping', 'قيد الشحن', 'چاوەڕێی گەیاندن', 'Kargoda');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 3))],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 82,
              height: 82,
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
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: const Color(0xFFE0F2FE), borderRadius: BorderRadius.circular(8)),
                      child: Text(
                        (item['category'] ?? 'General').toString(),
                        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Color(0xFF0369A1)),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: stBg, borderRadius: BorderRadius.circular(8)),
                      child: Text(stLabel, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: stFg)),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                TranslatedText(
                  (item['title'] ?? '').toString(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                ),
                const SizedBox(height: 4),
                Text(
                  _fmt(item['sold_price']),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF16A34A)),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.storefront_outlined, size: 13, color: Color(0xFF64748B)),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        (item['seller_store_name'] ?? 'Seller').toString(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11.5, color: Color(0xFF475569), fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text(
                      _fmtDate(item['sold_at']),
                      style: const TextStyle(fontSize: 10.5, color: Color(0xFF94A3B8), fontWeight: FontWeight.w600),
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
              decoration: const BoxDecoration(color: Color(0xFFDCFCE7), shape: BoxShape.circle),
              child: const Icon(Icons.check_circle_outline_rounded, size: 42, color: Color(0xFF16A34A)),
            ),
            const SizedBox(height: 16),
            Text(
              LanguageService.tr('No Seller Purchases Yet', 'لا توجد مشتريات من البائعين', 'هێشتا هیچ کڕینێک نییە', 'Henüz Satıcı Alımı Yok'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
            ),
            const SizedBox(height: 6),
            Text(
              LanguageService.tr(
                'Items you win or buy from Sellers will appear here.',
                'المنتجات التي تفوز بها أو تشتريها من البائعين ستظهر هنا.',
                'ئەو کاڵایانەی لە فرۆشیاران دەیانبەیتەوە یان دەیانکڕیت لێرە دەردەکەون.',
                'Satıcılardan kazandığınız veya satın aldığınız ürünler burada görünür.',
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
