import 'dart:async';
import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../services/language_service.dart';
import '../services/seller_marketplace_service.dart';
import '../widgets/sellers_bottom_nav_bar.dart';
import '../widgets/language_dropdown_button.dart';
import '../widgets/translated_text.dart';

class SalesManagementScreen extends StatefulWidget {
  final int initialTab;
  const SalesManagementScreen({super.key, this.initialTab = 0});

  @override
  State<SalesManagementScreen> createState() => _SalesManagementScreenState();
}

class _SalesManagementScreenState extends State<SalesManagementScreen> {
  bool _loading = true;
  late int _mainTab; // 0 = My Products, 1 = My Sales
  String _section = 'company_warehouse';
  // 'company_warehouse' | 'my_warehouse' | 'pending' | 'live' | 'sold' | 'failed_delivery' | 'rejected'

  List<Map<String, dynamic>> _companyItems = [];
  List<Map<String, dynamic>> _returnedCompany = [];
  List<Map<String, dynamic>> _listings = [];
  Map<String, dynamic> _counts = {};
  Timer? _ticker;

  static const Color _red = Color(0xFFDC2626);
  static const Color _orange = Color(0xFFFF6B00);

  @override
  void initState() {
    super.initState();
    _mainTab = widget.initialTab;
    _load();
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String _timeLeft(dynamic endRaw) {
    if (endRaw == null) return '--';
    final end = DateTime.tryParse(endRaw.toString());
    if (end == null) return '--';
    final diff = end.difference(DateTime.now());
    if (diff.isNegative) {
      return LanguageService.tr('Ended', 'انتهى', 'تەواو بوو', 'Bitti');
    }
    if (diff.inDays > 0) {
      return '${diff.inDays}d ${diff.inHours % 24}h ${diff.inMinutes % 60}m';
    }
    if (diff.inHours > 0) {
      return '${diff.inHours}h ${diff.inMinutes % 60}m';
    }
    return '${diff.inMinutes}m';
  }

  @override
  void didUpdateWidget(covariant SalesManagementScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      setState(() => _mainTab = widget.initialTab);
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await sellerMarketplaceService.fetchMyOverview();
      if (mounted) {
        setState(() {
          _companyItems = _asList(data['company_warehouse_items']);
          _returnedCompany = _asList(data['returned_company_items']);
          _listings = _asList(data['listings']);
          _counts = data['counts'] is Map ? Map<String, dynamic>.from(data['counts']) : {};
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(backgroundColor: _red, content: Text(SellerMarketplaceService.extractError(e))),
        );
      }
    }
  }

  List<Map<String, dynamic>> _asList(dynamic raw) {
    if (raw is List) {
      return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return [];
  }

  int _c(String k) => (_counts[k] is num) ? (_counts[k] as num).toInt() : 0;
  double _d(String k) => double.tryParse('${_counts[k] ?? 0}') ?? 0;

  String _fmt(dynamic v) {
    final n = double.tryParse('${v ?? 0}') ?? 0;
    return n % 1 == 0 ? '\$${n.toInt()}' : '\$${n.toStringAsFixed(2)}';
  }

  String _fmtDate(dynamic raw) {
    final dt = DateTime.tryParse((raw ?? '').toString());
    if (dt == null) return '-';
    return DateFormat('dd MMM yyyy, hh:mm a').format(dt.toLocal());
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
            bottomNavigationBar: const SellersBottomNavBar(currentRoute: '/sales-management'),
            body: SafeArea(
              child: Column(
                children: [
                  // Top Bar with original logo
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
                    child: Row(
                      children: [
                        Material(
                          color: Colors.white,
                          shape: const CircleBorder(side: BorderSide(color: Color(0xFFE2E8F0))),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => context.canPop() ? context.pop() : context.go('/seller-profile'),
                            child: SizedBox(
                              width: 40,
                              height: 40,
                              child: Icon(isRTL ? Icons.chevron_right_rounded : Icons.chevron_left_rounded, size: 22),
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

                  // Title Row
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(color: const Color(0xFFFEE2E2), borderRadius: BorderRadius.circular(12)),
                          child: const Icon(Icons.storefront_rounded, color: _red, size: 23),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            LanguageService.tr('My Products & Sales', 'منتجاتي ومبيعاتي', 'کاڵاکانم و فرۆشتنەکانم', 'Ürünlerim ve Satışlarım'),
                            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.refresh_rounded, color: Color(0xFF334155)),
                          onPressed: _load,
                        ),
                      ],
                    ),
                  ),

                  // Main Tabs: My Products | My Sales
                  Container(
                    decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0)))),
                    child: Row(
                      children: [
                        _mainTabBtn(0, Icons.inventory_2_outlined, LanguageService.tr('My Products', 'منتجاتي', 'کاڵاکانم', 'Ürünlerim')),
                        _mainTabBtn(1, Icons.payments_outlined, LanguageService.tr('My Sales', 'مبيعاتي', 'فرۆشتنەکانم', 'Satışlarım')),
                      ],
                    ),
                  ),

                  // Content
                  Expanded(
                    child: _loading
                        ? const Center(child: CircularProgressIndicator(color: _red))
                        : RefreshIndicator(
                            color: _red,
                            onRefresh: _load,
                            child: _mainTab == 0 ? _buildMyProducts() : _buildMySales(),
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

  Widget _mainTabBtn(int idx, IconData icon, String label) {
    final active = _mainTab == idx;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _mainTab = idx);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: active ? _red : Colors.transparent, width: 2.8),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 19, color: active ? _red : const Color(0xFF334155)),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: active ? _red : const Color(0xFF1E293B)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMyProducts() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
      children: [
        // Source Pills: Company Warehouse | My Warehouse
        Row(
          children: [
            Expanded(
              child: _sourcePill(
                keyId: 'company_warehouse',
                icon: Icons.warehouse_outlined,
                label: '${LanguageService.tr('Company Warehouse', 'مخزن الشركة', 'کۆگای کۆمپانیا', 'Şirket Deposu')} (${_c('company_warehouse')})',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _sourcePill(
                keyId: 'my_warehouse',
                icon: Icons.inventory_2_outlined,
                label: '${LanguageService.tr('My Warehouse', 'مخزني الخاص', 'کۆگای خۆم', 'Kendi Depom')} (${_c('my_warehouse')})',
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Status Pills
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _statusPill('pending', Icons.schedule_rounded, '${LanguageService.tr('Pending', 'قيد المراجعة', 'چاوەڕوانی', 'Bekleyen')} (${_c('pending')})'),
            _statusPill('live', Icons.sensors_rounded, '${LanguageService.tr('Live', 'مباشر', 'چالاک', 'Yayında')} (${_c('live')})'),
            _statusPill('sold', Icons.check_circle_outline_rounded, '${LanguageService.tr('Sold', 'مباع', 'فرۆشرا', 'Satıldı')} (${_c('sold')})'),
            _statusPill('failed_delivery', Icons.cancel_outlined, '${LanguageService.tr('Failed Delivery', 'فشل التوصيل', 'نەگەیشتوو', 'Teslim Edilemedi')} (${_c('failed_delivery')})'),
            _statusPill('rejected', Icons.block_rounded, '${LanguageService.tr('Rejected', 'مرفوض', 'ڕەتکراوە', 'Reddedildi')} (${_c('rejected')})'),
          ],
        ),
        const SizedBox(height: 14),

        AnimatedSwitcher(
          duration: const Duration(milliseconds: 240),
          child: KeyedSubtree(
            key: ValueKey(_section),
            child: _buildSectionContent(),
          ),
        ),
      ],
    );
  }

  Widget _sourcePill({required String keyId, required IconData icon, required String label}) {
    final active = _section == keyId;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _section = keyId);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
        decoration: BoxDecoration(
          color: active ? _red : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: active ? _red : const Color(0xFFCBD5E1)),
          boxShadow: active ? [BoxShadow(color: _red.withValues(alpha: 0.25), blurRadius: 10, offset: const Offset(0, 3))] : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: active ? Colors.white : const Color(0xFF0F172A)),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: active ? Colors.white : const Color(0xFF0F172A)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusPill(String keyId, IconData icon, String label) {
    final active = _section == keyId;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _section = keyId);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: active ? _red : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: active ? _red : const Color(0xFFCBD5E1)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: active ? Colors.white : const Color(0xFF334155)),
            const SizedBox(width: 5),
            Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: active ? Colors.white : const Color(0xFF0F172A))),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionContent() {
    switch (_section) {
      case 'company_warehouse':
        return _buildCompanyWarehouse();
      case 'my_warehouse':
        return _buildMyWarehouse();
      case 'pending':
        return _buildPendingList();
      case 'live':
        return _buildLiveList();
      case 'sold':
        return _buildSoldList();
      case 'failed_delivery':
        return _buildFailedList();
      case 'rejected':
        return _buildRejectedList();
      default:
        return _buildCompanyWarehouse();
    }
  }

  // 1. Company Warehouse (mockup 7)
  Widget _buildCompanyWarehouse() {
    final all = [..._returnedCompany, ..._companyItems];
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(color: const Color(0xFFFFF7ED), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFFED7AA))),
          child: Row(
            children: [
              const Icon(Icons.inventory_2_outlined, color: _orange, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  LanguageService.tr(
                    'Company Warehouse Items (Purchased from Our Products)',
                    'منتجات مخزن الشركة (تم شراؤها من منتجاتنا)',
                    'کاڵاکانی کۆگای کۆمپانیا (کڕدراوە لە کاڵاکانمان)',
                    'Şirket Deposu Ürünleri (Ürünlerimizden Satın Alınan)',
                  ),
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (all.isEmpty)
          _emptyBox(
            Icons.warehouse_outlined,
            LanguageService.tr('No Company Warehouse Items', 'لا توجد منتجات في مخزن الشركة', 'هیچ کاڵایەک لە کۆگای کۆمپانیا نییە', 'Şirket Deposunda Ürün Yok'),
            LanguageService.tr(
              'Items you win or buy from IRAQ BID will appear here ready to resell.',
              'المنتجات التي تفوز بها أو تشتريها من مزاد العراق ستظهر هنا لإعادة بيعها.',
              'ئەو کاڵایانەی لە مزاد العراق دەیانبەیتەوە یان دەیانکڕیت لێرە دەردەکەون.',
              'IRAQ BID üzerinden kazandığınız veya aldığınız ürünler burada görünür.',
            ),
          )
        else
          ...all.map((item) {
            final imgs = SellerMarketplaceService.parseImages(item['images']);
            return _listingShell(
              img: imgs.isNotEmpty ? imgs.first : '',
              title: (item['title'] ?? '').toString(),
              badge: _pillTag(LanguageService.tr('Company Warehouse', 'مخزن الشركة', 'کۆگای کۆمپانیا', 'Şirket Deposu'), const Color(0xFFFFF1E6), const Color(0xFFEA580C), Icons.warehouse_outlined),
              priceRow: Text(
                '${LanguageService.tr('Purchase Price:', 'سعر الشراء:', 'نرخی کڕین:', 'Alış Fiyatı:')} ${_fmt(item['purchase_price'])}',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: _red),
              ),
              actions: Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _openAddOrSellSheet(source: 'company_warehouse', prefill: item),
                      icon: const Icon(Icons.shopping_cart_outlined, size: 17, color: Colors.white),
                      label: Text(LanguageService.tr('Sell', 'بيع', 'فرۆشتن', 'Sat'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                      style: ElevatedButton.styleFrom(backgroundColor: _orange, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    ),
                  ),
                ],
              ),
            );
          }),
        const SizedBox(height: 12),
        _bottomSummary(
          leftIcon: Icons.inventory_2_outlined,
          leftVal: '${_c('company_warehouse')}',
          leftLabel: LanguageService.tr('Company Warehouse Items', 'منتج في مخزن الشركة', 'کاڵای کۆگای کۆمپانیا', 'Şirket Deposu Ürünü'),
          rightIcon: Icons.attach_money_rounded,
          rightVal: _fmt(_d('total_purchase_cost')),
          rightLabel: LanguageService.tr('Total Purchase Cost', 'إجمالي التكلفة', 'کۆی گشتی کڕین', 'Toplam Maliyet'),
        ),
      ],
    );
  }

  // 2. My Warehouse (mockup 8)
  Widget _buildMyWarehouse() {
    final mine = _listings.where((l) => l['source'] == 'customer_warehouse' && l['status'] != 'cancelled').toList();
    if (mine.isEmpty) {
      return Column(
        children: [
          const SizedBox(height: 16),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.88, end: 1.0),
            duration: const Duration(milliseconds: 650),
            curve: Curves.elasticOut,
            builder: (_, s, child) => Transform.scale(scale: s, child: child),
            child: SizedBox(
              width: 112,
              height: 108,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                    bottom: 6,
                    child: Container(
                      width: 82,
                      height: 14,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFED7AA).withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 12,
                    child: Container(
                      width: 72,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFB923C), Color(0xFFEA580C)],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFEA580C).withValues(alpha: 0.28),
                            blurRadius: 12,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Icon(Icons.inventory_2_outlined, size: 28, color: Colors.white70),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 6,
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFF922B), Color(0xFFFF6B00)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFF6B00).withValues(alpha: 0.35),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.arrow_upward_rounded, size: 28, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            LanguageService.tr('No Products Yet', 'لا توجد منتجات بعد', 'هێشتا هیچ کاڵایەک نییە', 'Henüz Ürün Yok'),
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              LanguageService.tr(
                'Add your own product and publish it directly in your store (Direct Buy or Auction).',
                'أضف منتجك الخاص وانشره مباشرة في متجرك (شراء مباشر أو مزاد).',
                'کاڵای خۆت زیاد بکە و لە دوکانەکەت بڵاوی بکەرەوە (کڕینی ڕاستەوخۆ یان مەزاد).',
                'Kendi ürününüzü ekleyin ve mağazanızda yayınlayın (Doğrudan Al veya Açık Artırma).',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13.5, color: Color(0xFF475569), height: 1.4),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: () => _openAddOrSellSheet(source: 'customer_warehouse'),
              icon: const Icon(Icons.add_circle_outline_rounded, color: Colors.white, size: 22),
              label: Text(
                LanguageService.tr('Add New Product', 'إضافة منتج جديد', 'زیادکردنی کاڵای نوێ', 'Yeni Ürün Ekle'),
                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
              ),
              style: ElevatedButton.styleFrom(backgroundColor: _orange, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26))),
            ),
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            decoration: BoxDecoration(color: const Color(0xFFFFF1F2), borderRadius: BorderRadius.circular(16)),
            child: Row(
              children: [
                _stepItem(Icons.photo_camera_outlined, LanguageService.tr('1. Add Product\nDetails & Images', '1. التفاصيل\nوالصور', '1. وردەکاری\nو وێنەکان', '1. Ürün Detayı\nve Resimler')),
                const Icon(Icons.chevron_right_rounded, color: _orange, size: 20),
                _stepItem(Icons.layers_outlined, LanguageService.tr('2. Choose\nSelling Method', '2. طريقة\nالبيع', '2. شێوازی\nفرۆشتن', '2. Satış\nYöntemi')),
                const Icon(Icons.chevron_right_rounded, color: _orange, size: 20),
                _stepItem(Icons.storefront_outlined, LanguageService.tr('3. Publish in\nYour Store', '3. النشر في\nمتجرك', '3. بڵاوکردنەوە\nلە دوکان', '3. Mağazada\nYayınla')),
              ],
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 46,
          child: ElevatedButton.icon(
            onPressed: () => _openAddOrSellSheet(source: 'customer_warehouse'),
            icon: const Icon(Icons.add_circle_outline_rounded, color: Colors.white),
            label: Text(
              LanguageService.tr('Add New Product', 'إضافة منتج جديد', 'زیادکردنی کاڵای نوێ', 'Yeni Ürün Ekle'),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
            ),
            style: ElevatedButton.styleFrom(backgroundColor: _orange, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
          ),
        ),
        const SizedBox(height: 12),
        ...mine.map((l) => _simpleStatusCard(l)),
      ],
    );
  }

  // 3. Pending (mockup 9)
  Widget _buildPendingList() {
    final items = _listings.where((l) => l['status'] == 'pending').toList();
    return Column(
      children: [
        if (items.isEmpty)
          _emptyBox(Icons.schedule_rounded, LanguageService.tr('No Pending Listings', 'لا توجد منتجات قيد المراجعة', 'هیچ کاڵایەکی چاوەڕوانی نییە', 'Bekleyen Ürün Yok'), '')
        else
          ...items.map((l) {
            final imgs = SellerMarketplaceService.parseImages(l['images']);
            final isAuction = l['selling_method'] == 'auction';
            final price = isAuction ? l['starting_bid'] : l['selling_price'];
            return _listingShell(
              img: imgs.isNotEmpty ? imgs.first : '',
              title: (l['title'] ?? '').toString(),
              badge: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  _pillTag(LanguageService.tr('Pending Review', 'قيد المراجعة', 'لەژێر پێداچوونەوەدایە', 'İncelemede'), const Color(0xFFFEF3C7), const Color(0xFFB45309), Icons.schedule_rounded),
                  _sourceTag(l['source']),
                ],
              ),
              priceRow: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${LanguageService.tr('Selling Method:', 'الطريقة:', 'شێواز:', 'Yöntem:')} ${isAuction ? LanguageService.tr('Auction', 'مزاد', 'مەزاد', 'Açık Artırma') : LanguageService.tr('Direct Buy', 'شراء مباشر', 'کڕینی ڕاستەوخۆ', 'Doğrudan Al')}  ·  ${_fmt(price)}',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${LanguageService.tr('Submitted:', 'تاريخ الإرسال:', 'نێردراوە:', 'Gönderildi:')} ${_fmtDate(l['created_at'])}',
                    style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            );
          }),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: const Color(0xFFFFF7ED), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFFED7AA))),
          child: Row(
            children: [
              const Icon(Icons.schedule_rounded, color: _orange, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      LanguageService.tr('Pending Review', 'قيد المراجعة', 'لەژێر پێداچوونەوەدایە', 'İnceleme Bekliyor'),
                      style: const TextStyle(fontWeight: FontWeight.w800, color: _red, fontSize: 13.5),
                    ),
                    Text(
                      LanguageService.tr(
                        'Your product is under review and will be published soon once approved by the admin.',
                        'منتجك قيد المراجعة وسيتم نشره قريباً بعد موافقة الإدارة.',
                        'کاڵاکەت لەژێر پێداچوونەوەدایە و دوای پەسەندکردنی ئەدمین بڵاودەکرێتەوە.',
                        'Ürününüz inceleniyor ve yönetici onayından sonra yayınlanacaktır.',
                      ),
                      style: const TextStyle(fontSize: 12, color: Color(0xFF334155)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // 4. Live (mockup 10)
  Widget _buildLiveList() {
    final items = _listings.where((l) => l['status'] == 'live').toList();
    return Column(
      children: [
        if (items.isEmpty)
          _emptyBox(Icons.sensors_rounded, LanguageService.tr('No Live Listings', 'لا توجد منتجات نشطة', 'هیچ کاڵایەکی چالاک نییە', 'Yayında Ürün Yok'), '')
        else
          ...items.map((l) {
            final imgs = SellerMarketplaceService.parseImages(l['images']);
            final isAuction = l['selling_method'] == 'auction';
            final offers = _asList(l['pending_offers']);
            return _listingShell(
              img: imgs.isNotEmpty ? imgs.first : '',
              title: (l['title'] ?? '').toString(),
              topRight: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(10)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.visibility_outlined, size: 13, color: Color(0xFF334155)),
                    const SizedBox(width: 4),
                    Text('${l['views_count'] ?? 0}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
              badge: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  _pillTag(LanguageService.tr('Live', 'مباشر', 'چالاک', 'Yayında'), const Color(0xFFDCFCE7), const Color(0xFF15803D), Icons.sensors_rounded),
                  _sourceTag(l['source']),
                ],
              ),
              priceRow: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isAuction)
                    Text(
                      '${LanguageService.tr('Current Bid:', 'المزايدة الحالية:', 'نرخی ئێستا:', 'Güncel Teklif:')} ${_fmt((double.tryParse('${l['current_bid'] ?? 0}') ?? 0) > 0 ? l['current_bid'] : l['starting_bid'])}',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: _orange),
                    )
                  else
                    Text(
                      '${LanguageService.tr('Selling Price:', 'سعر البيع:', 'نرخی فرۆشتن:', 'Satış Fiyatı:')} ${_fmt(l['selling_price'])}',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: _red),
                    ),
                  if (!isAuction && offers.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    GestureDetector(
                      onTap: () => _showOffersModal(l, offers),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(color: const Color(0xFFF3E8FF), borderRadius: BorderRadius.circular(10)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.local_offer_outlined, size: 14, color: Color(0xFF7C3AED)),
                            const SizedBox(width: 5),
                            Text(
                              '${LanguageService.tr('Customer Offers', 'عروض العملاء', 'پێشنیارەکان', 'Müşteri Teklifleri')} (${offers.length})',
                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Color(0xFF6D28D9)),
                            ),
                            const Icon(Icons.chevron_right_rounded, size: 16, color: Color(0xFF6D28D9)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              actions: Row(
                children: [
                  if (isAuction)
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF1F2),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFFECDD3)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.schedule_rounded, size: 15, color: _red),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                '${LanguageService.tr('Ends in:', 'ينتهي خلال:', 'کۆتایی دێت:', 'Kalan:')} ${_timeLeft(l['auction_end_time'])}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: _red,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    const Spacer(),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await sellerMarketplaceService.cancelListing((l['id'] as num).toInt());
                      _load();
                    },
                    icon: const Icon(Icons.cancel_outlined, size: 16, color: _red),
                    label: Text(LanguageService.tr('Cancel', 'إلغاء', 'هەڵوەشاندنەوە', 'İptal'), style: const TextStyle(color: _red, fontWeight: FontWeight.w800)),
                    style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFFFECACA)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                  ),
                ],
              ),
            );
          }),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
          decoration: BoxDecoration(color: const Color(0xFFFFF1F2), borderRadius: BorderRadius.circular(16)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _miniStat(Icons.sensors_rounded, '${_c('live')}', LanguageService.tr('Live Products', 'نشط', 'چالاک', 'Aktif')),
              _miniStat(Icons.gavel_rounded, '${_c('live_auctions')}', LanguageService.tr('Auctions', 'مزادات', 'مەزاد', 'Açık Artırma')),
              _miniStat(Icons.shopping_cart_outlined, '${_c('live_direct_buy')}', LanguageService.tr('Direct Buy', 'شراء مباشر', 'ڕاستەوخۆ', 'Doğrudan')),
            ],
          ),
        ),
      ],
    );
  }

  // 5. Sold (mockup 11)
  Widget _buildSoldList() {
    final items = _listings.where((l) => l['status'] == 'sold').toList();
    return Column(
      children: [
        if (items.isEmpty)
          _emptyBox(Icons.check_circle_outline_rounded, LanguageService.tr('No Sold Items Yet', 'لا توجد مبيعات بعد', 'هێشتا هیچ فرۆشتنێک نییە', 'Henüz Satış Yok'), '')
        else
          ...items.map((l) {
            final imgs = SellerMarketplaceService.parseImages(l['images']);
            final delivered = l['delivery_status'] == 'delivered';
            return _listingShell(
              img: imgs.isNotEmpty ? imgs.first : '',
              title: (l['title'] ?? '').toString(),
              badge: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  _pillTag(LanguageService.tr('Sold', 'مباع', 'فرۆشرا', 'Satıldı'), const Color(0xFFDCFCE7), const Color(0xFF15803D), Icons.check_circle_rounded),
                  _sourceTag(l['source']),
                ],
              ),
              priceRow: Text(
                '${LanguageService.tr('Sold Price:', 'سعر البيع:', 'نرخی فرۆشتن:', 'Satış Fiyatı:')} ${_fmt(l['sold_price'])}',
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: _red),
              ),
              footer: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: delivered
                              ? null
                              : () async {
                                  await sellerMarketplaceService.updateDelivery((l['id'] as num).toInt(), 'delivered');
                                  _load();
                                },
                          icon: const Icon(Icons.local_shipping_outlined, size: 16, color: Colors.white),
                          label: Text(
                            delivered
                                ? LanguageService.tr('Delivery Successful', 'تم التوصيل', 'بە سەرکەوتوویی گەیشت', 'Teslim Edildi')
                                : LanguageService.tr('Shipping Request', 'طلب شحن', 'داواکاری ناردن', 'Kargo Talebi'),
                            style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: delivered ? const Color(0xFF16A34A) : _orange,
                            disabledBackgroundColor: const Color(0xFF16A34A),
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            await sellerMarketplaceService.updateDelivery((l['id'] as num).toInt(), 'failed');
                            _load();
                          },
                          icon: const Icon(Icons.cancel_outlined, size: 16, color: _red),
                          label: Text(
                            LanguageService.tr('Delivery Failed', 'فشل التوصيل', 'نەگەیشت', 'Başarısız'),
                            style: const TextStyle(color: _red, fontSize: 11.5, fontWeight: FontWeight.w800),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFFFCA5A5)),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _buyerBox(l),
                ],
              ),
            );
          }),
        const SizedBox(height: 10),
        _bottomSummary(
          leftIcon: Icons.check_circle_outline_rounded,
          leftVal: '${_c('sold')}',
          leftLabel: LanguageService.tr('Items Sold', 'منتج مباع', 'کاڵای فرۆشراو', 'Satılan Ürün'),
          rightIcon: Icons.payments_outlined,
          rightVal: _fmt(_d('total_sold_amount')),
          rightLabel: LanguageService.tr('Total Sold Amount', 'إجمالي المبيعات', 'کۆی فرۆشتن', 'Toplam Satış'),
        ),
      ],
    );
  }

  // 6. Failed Delivery (mockup 12)
  Widget _buildFailedList() {
    final items = _listings.where((l) => l['status'] == 'failed_delivery').toList();
    return Column(
      children: [
        if (items.isEmpty)
          _emptyBox(Icons.check_circle_outline_rounded, LanguageService.tr('No Failed Deliveries', 'لا توجد طلبات توصيل فاشلة', 'هیچ گەیاندنێکی شکستخواردوو نییە', 'Başarısız Teslimat Yok'), '')
        else
          ...items.map((l) {
            final imgs = SellerMarketplaceService.parseImages(l['images']);
            final isCompany = l['source'] == 'company_warehouse';
            return _listingShell(
              img: imgs.isNotEmpty ? imgs.first : '',
              title: (l['title'] ?? '').toString(),
              badge: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  _pillTag(LanguageService.tr('Delivery Failed', 'فشل التوصيل', 'نەگەیشتوو', 'Teslim Edilemedi'), const Color(0xFFFEE2E2), const Color(0xFFB91C1C), Icons.cancel_outlined),
                  _sourceTag(l['source']),
                ],
              ),
              priceRow: Text(
                '${LanguageService.tr('Sold Price:', 'سعر البيع:', 'نرخی فرۆشتن:', 'Satış Fiyatı:')} ${_fmt(l['sold_price'])}',
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: _red),
              ),
              footer: Column(
                children: [
                  _buyerBox(l),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isCompany ? const Color(0xFFFEF2F2) : const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: isCompany ? const Color(0xFFFECACA) : const Color(0xFFFDE68A)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.warning_amber_rounded, color: isCompany ? _red : const Color(0xFFD97706), size: 22),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isCompany
                                ? LanguageService.tr(
                                    'Notice: This product will be returned to the company warehouse and placed back into your dedicated inventory.',
                                    'ملاحظة: سيتم إرجاع هذا المنتج إلى مخزن الشركة وإعادته إلى مخزونك المخصص.',
                                    'ئاگاداری: ئەم کاڵایە دەگەڕێندرێتەوە بۆ کۆگای کۆمپانیا بۆ کۆگای تایبەتی خۆت.',
                                    'Not: Bu ürün şirket deposuna iade edilerek size özel stoğa geri eklenecektir.',
                                  )
                                : LanguageService.tr(
                                    'Notice: Customer-owned product return will be handled according to your return arrangement.',
                                    'ملاحظة: سيتم التعامل مع إرجاع منتجك الخاص وفق ترتيب الإرجاع المعتمد.',
                                    'ئاگاداری: گەڕاندنەوەی کاڵای تایبەتی خۆت بەپێی ڕێککەوتنی گەڕانەوە ئەنجام دەدرێت.',
                                    'Not: Size ait ürünün iadesi belirlenen iade düzenlemesine göre yapılacaktır.',
                                  ),
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: isCompany ? const Color(0xFF991B1B) : const Color(0xFF92400E)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        const SizedBox(height: 10),
        _bottomSummary(
          leftIcon: Icons.cancel_outlined,
          leftVal: '${_c('failed_delivery')}',
          leftLabel: LanguageService.tr('Failed Delivery', 'فشل التوصيل', 'نەگەیشتوو', 'Başarısız'),
          rightIcon: Icons.payments_outlined,
          rightVal: _fmt(_d('total_failed_value')),
          rightLabel: LanguageService.tr('Total Value', 'إجمالي القيمة', 'کۆی بەها', 'Toplam Değer'),
        ),
      ],
    );
  }

  Widget _buildRejectedList() {
    final items = _listings.where((l) => l['status'] == 'rejected').toList();
    if (items.isEmpty) {
      return _emptyBox(Icons.check_circle_outline_rounded, LanguageService.tr('No Rejected Listings', 'لا توجد منتجات مرفوضة', 'هیچ کاڵایەکی ڕەتکراوە نییە', 'Reddedilen Ürün Yok'), '');
    }
    return Column(children: items.map((l) => _simpleStatusCard(l)).toList());
  }

  Widget _buildMySales() {
    final sold = _listings.where((l) => l['status'] == 'sold').toList();
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
      padding: const EdgeInsets.all(16),
      children: [
        _bottomSummary(
          leftIcon: Icons.check_circle_outline_rounded,
          leftVal: '${_c('sold')}',
          leftLabel: LanguageService.tr('Items Sold', 'منتج مباع', 'کاڵای فرۆشراو', 'Satılan Ürün'),
          rightIcon: Icons.payments_outlined,
          rightVal: _fmt(_d('total_sold_amount')),
          rightLabel: LanguageService.tr('Total Sold Amount', 'إجمالي المبيعات', 'کۆی فرۆشتن', 'Toplam Satış'),
        ),
        const SizedBox(height: 16),
        if (sold.isEmpty)
          _emptyBox(Icons.payments_outlined, LanguageService.tr('No Sales Yet', 'لا توجد مبيعات بعد', 'هێشتا هیچ فرۆشتنێک نییە', 'Henüz Satış Yok'), '')
        else
          ...sold.map((l) => _simpleStatusCard(l, showBuyer: true)),
      ],
    );
  }

  Widget _simpleStatusCard(Map<String, dynamic> l, {bool showBuyer = false}) {
    final imgs = SellerMarketplaceService.parseImages(l['images']);
    final status = (l['status'] ?? '').toString();
    final Color bg = status == 'live' || status == 'sold'
        ? const Color(0xFFDCFCE7)
        : status == 'pending'
            ? const Color(0xFFFEF3C7)
            : const Color(0xFFFEE2E2);
    final Color fg = status == 'live' || status == 'sold'
        ? const Color(0xFF15803D)
        : status == 'pending'
            ? const Color(0xFFB45309)
            : const Color(0xFFB91C1C);
    return _listingShell(
      img: imgs.isNotEmpty ? imgs.first : '',
      title: (l['title'] ?? '').toString(),
      badge: Wrap(
        spacing: 6,
        children: [
          _pillTag(status.replaceAll('_', ' ').toUpperCase(), bg, fg, Icons.circle),
          _sourceTag(l['source']),
        ],
      ),
      priceRow: Text(
        _fmt(status == 'sold' ? l['sold_price'] : (l['selling_method'] == 'auction' ? l['starting_bid'] : l['selling_price'])),
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: _red),
      ),
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if ((l['rejection_reason'] ?? '').toString().isNotEmpty)
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(10)),
              child: Text(l['rejection_reason'].toString(), style: const TextStyle(fontSize: 12, color: Color(0xFF991B1B))),
            ),
          if (showBuyer) _buyerBox(l),
        ],
      ),
    );
  }

  Widget _buyerBox(Map<String, dynamic> l) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: const Color(0xFFFFF1F2), borderRadius: BorderRadius.circular(10)),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _infoChip(Icons.person_outline_rounded, LanguageService.tr('Buyer', 'المشتري', 'کڕیار', 'Alıcı'), (l['buyer_name'] ?? '-').toString())),
              Expanded(child: _infoChip(Icons.phone_outlined, LanguageService.tr('Mobile', 'الهاتف', 'مۆبایل', 'Telefon'), (l['buyer_phone'] ?? '-').toString())),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(child: _infoChip(Icons.location_on_outlined, LanguageService.tr('Address', 'العنوان', 'ناونیشان', 'Adres'), (l['buyer_address'] ?? '-').toString())),
              Expanded(child: _infoChip(Icons.calendar_today_outlined, LanguageService.tr('Sold on', 'تاريخ البيع', 'بەروار', 'Tarih'), _fmtDate(l['sold_at']))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoChip(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 14, color: const Color(0xFF334155)),
        const SizedBox(width: 4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TranslatedText('$label:', style: const TextStyle(fontSize: 10, color: Color(0xFF64748B), fontWeight: FontWeight.w600)),
              TranslatedText(value, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sourceTag(dynamic source) {
    final isCompany = source == 'company_warehouse';
    return _pillTag(
      isCompany
          ? LanguageService.tr('Company Warehouse', 'مخزن الشركة', 'کۆگای کۆمپانیا', 'Şirket Deposu')
          : LanguageService.tr('My Warehouse', 'مخزني', 'کۆگای خۆم', 'Kendi Depom'),
      isCompany ? const Color(0xFFFFF1E6) : const Color(0xFFE0F2FE),
      isCompany ? const Color(0xFFEA580C) : const Color(0xFF0369A1),
      isCompany ? Icons.warehouse_outlined : Icons.inventory_2_outlined,
    );
  }

  Widget _pillTag(String text, Color bg, Color fg, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: fg),
          const SizedBox(width: 4),
          Text(text, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: fg)),
        ],
      ),
    );
  }

  Widget _listingShell({
    required String img,
    required String title,
    required Widget badge,
    required Widget priceRow,
    Widget? topRight,
    Widget? actions,
    Widget? footer,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 3))],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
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
                          child: TranslatedText(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
                        ),
                        if (topRight != null) topRight,
                      ],
                    ),
                    const SizedBox(height: 5),
                    badge,
                    const SizedBox(height: 6),
                    priceRow,
                  ],
                ),
              ),
            ],
          ),
          if (actions != null) ...[const SizedBox(height: 10), actions],
          if (footer != null) ...[const SizedBox(height: 10), footer],
        ],
      ),
    );
  }

  Widget _bottomSummary({
    required IconData leftIcon,
    required String leftVal,
    required String leftLabel,
    required IconData rightIcon,
    required String rightVal,
    required String rightLabel,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      decoration: BoxDecoration(color: const Color(0xFFFFF1F2), borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Expanded(child: _miniStat(leftIcon, leftVal, leftLabel)),
          Container(width: 1, height: 38, color: const Color(0xFFFECDD3)),
          Expanded(child: _miniStat(rightIcon, rightVal, rightLabel)),
        ],
      ),
    );
  }

  Widget _miniStat(IconData icon, String val, String label) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: _red, size: 19),
            const SizedBox(width: 5),
            Text(val, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: _red)),
          ],
        ),
        const SizedBox(height: 2),
        Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF334155))),
      ],
    );
  }

  Widget _stepItem(IconData icon, String label) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: _red, size: 22),
          const SizedBox(height: 5),
          Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFF0F172A), height: 1.25)),
        ],
      ),
    );
  }

  Widget _emptyBox(IconData icon, String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 16),
      child: Column(
        children: [
          Icon(icon, size: 46, color: const Color(0xFFCBD5E1)),
          const SizedBox(height: 10),
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF334155))),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B))),
          ],
        ],
      ),
    );
  }

  Future<void> _showOffersModal(Map<String, dynamic> listing, List<Map<String, dynamic>> offers) async {
    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              LanguageService.tr('Customer Offers', 'عروض العملاء', 'پێشنیارەکان', 'Müşteri Teklifleri'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 12),
            ...offers.map((o) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE2E8F0))),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text((o['buyer_name'] ?? 'Buyer').toString(), style: const TextStyle(fontWeight: FontWeight.w800)),
                            Text(_fmt(o['amount']), style: const TextStyle(color: _orange, fontWeight: FontWeight.w900, fontSize: 16)),
                            if ((o['note'] ?? '').toString().isNotEmpty)
                              Text(o['note'].toString(), style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          await sellerMarketplaceService.respondToOffer((listing['id'] as num).toInt(), (o['id'] as num).toInt(), 'reject');
                          if (ctx.mounted) Navigator.pop(ctx);
                          _load();
                        },
                        child: Text(LanguageService.tr('Reject', 'رفض', 'ڕەتکردنەوە', 'Reddet'), style: const TextStyle(color: _red, fontWeight: FontWeight.w800)),
                      ),
                      ElevatedButton(
                        onPressed: () async {
                          await sellerMarketplaceService.respondToOffer((listing['id'] as num).toInt(), (o['id'] as num).toInt(), 'accept');
                          if (ctx.mounted) Navigator.pop(ctx);
                          _load();
                        },
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF16A34A), foregroundColor: Colors.white),
                        child: Text(LanguageService.tr('Accept', 'قبول', 'پەسەند', 'Kabul Et')),
                      ),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }

  Future<void> _openAddOrSellSheet({required String source, Map<String, dynamic>? prefill}) async {
    final titleCtrl = TextEditingController(text: (prefill?['title'] ?? '').toString());
    final subtitleCtrl = TextEditingController();
    final descCtrl = TextEditingController(text: (prefill?['description'] ?? '').toString());
    final condCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final storeCtrl = TextEditingController();
    String category = (prefill?['category'] ?? 'Electronics').toString();
    if (!['Luxury', 'Shoes', 'Electronics', 'Watches', 'Gaming', 'Home', 'Fashion'].contains(category)) {
      category = 'Electronics';
    }
    String sellingMethod = 'direct_buy';
    int durationHours = 48;
    final List<String> uploadedUrls = SellerMarketplaceService.parseImages(prefill?['images']);
    bool uploading = false;
    bool saving = false;
    final picker = ImagePicker();

    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Directionality(
          textDirection: LanguageService.isRTL ? TextDirection.rtl : TextDirection.ltr,
          child: Padding(
            padding: EdgeInsets.fromLTRB(18, 12, 18, MediaQuery.of(ctx).viewInsets.bottom + 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(child: Container(width: 42, height: 4, margin: const EdgeInsets.only(bottom: 12), decoration: BoxDecoration(color: const Color(0xFFCBD5E1), borderRadius: BorderRadius.circular(99)))),
                  Text(
                    source == 'company_warehouse'
                        ? LanguageService.tr('Sell Company Warehouse Item', 'بيع منتج من مخزن الشركة', 'فرۆشتنی کاڵای کۆگای کۆمپانیا', 'Şirket Deposu Ürünü Sat')
                        : LanguageService.tr('Add New Product', 'إضافة منتج جديد', 'زیادکردنی کاڵای نوێ', 'Yeni Ürün Ekle'),
                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 12),

                  // Photos row
                  if (source == 'customer_warehouse') ...[
                    SizedBox(
                      height: 76,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          GestureDetector(
                            onTap: uploading
                                ? null
                                : () async {
                                    final picked = await picker.pickMultiImage(imageQuality: 80);
                                    if (picked.isEmpty) return;
                                    setS(() => uploading = true);
                                    for (final xf in picked.take(6 - uploadedUrls.length)) {
                                      try {
                                        final url = await sellerMarketplaceService.uploadImage(File(xf.path));
                                        uploadedUrls.add(url);
                                      } catch (_) {}
                                    }
                                    setS(() => uploading = false);
                                  },
                            child: Container(
                              width: 76,
                              margin: const EdgeInsets.only(right: 8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF1E6),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: const Color(0xFFFDBA74)),
                              ),
                              child: uploading
                                  ? const Center(child: CircularProgressIndicator(strokeWidth: 2, color: _orange))
                                  : const Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.add_a_photo_outlined, color: _orange, size: 22),
                                        SizedBox(height: 2),
                                        Text('Photo', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: _orange)),
                                      ],
                                    ),
                            ),
                          ),
                          ...uploadedUrls.asMap().entries.map((e) => Container(
                                width: 76,
                                margin: const EdgeInsets.only(right: 8),
                                child: Stack(
                                  children: [
                                    ClipRRect(borderRadius: BorderRadius.circular(12), child: CachedNetworkImage(imageUrl: e.value, width: 76, height: 76, fit: BoxFit.cover)),
                                    Positioned(
                                      top: 2,
                                      right: 2,
                                      child: GestureDetector(
                                        onTap: () => setS(() => uploadedUrls.removeAt(e.key)),
                                        child: Container(decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle), child: const Icon(Icons.close, size: 15, color: Colors.white)),
                                      ),
                                    ),
                                  ],
                                ),
                              )),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  TextField(
                    controller: titleCtrl,
                    decoration: InputDecoration(
                      labelText: LanguageService.tr('Product Title *', 'عنوان المنتج *', 'ناوی کاڵا *', 'Ürün Başlığı *'),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: storeCtrl,
                    decoration: InputDecoration(
                      labelText: LanguageService.tr('Store Name (optional)', 'اسم المتجر (اختياري)', 'ناوی دوکان (ئارەزوومەندانە)', 'Mağaza Adı (isteğe bağlı)'),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: InputDecoration(
                      labelText: LanguageService.tr('Category', 'الفئة', 'پۆل', 'Kategori'),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    items: ['Luxury', 'Shoes', 'Electronics', 'Watches', 'Gaming', 'Home', 'Fashion']
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) => setS(() => category = v ?? 'Electronics'),
                  ),
                  const SizedBox(height: 10),

                  // Selling Method Toggle
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          selected: sellingMethod == 'direct_buy',
                          selectedColor: const Color(0xFF7C3AED),
                          label: Center(
                            child: Text(
                              LanguageService.tr('Direct Buy', 'شراء مباشر', 'کڕینی ڕاستەوخۆ', 'Doğrudan Al'),
                              style: TextStyle(color: sellingMethod == 'direct_buy' ? Colors.white : const Color(0xFF0F172A), fontWeight: FontWeight.w800),
                            ),
                          ),
                          onSelected: (_) => setS(() => sellingMethod = 'direct_buy'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          selected: sellingMethod == 'auction',
                          selectedColor: _orange,
                          label: Center(
                            child: Text(
                              LanguageService.tr('Auction', 'مزاد', 'مەزاد', 'Açık Artırma'),
                              style: TextStyle(color: sellingMethod == 'auction' ? Colors.white : const Color(0xFF0F172A), fontWeight: FontWeight.w800),
                            ),
                          ),
                          onSelected: (_) => setS(() => sellingMethod = 'auction'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  TextField(
                    controller: priceCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: sellingMethod == 'auction'
                          ? LanguageService.tr('Starting Bid (\$ USD) *', 'بداية المزاد (\$) *', 'نرخی دەستپێک (\$) *', 'Başlangıç Teklifi (\$) *')
                          : LanguageService.tr('Selling Price (\$ USD) *', 'سعر البيع (\$) *', 'نرخی فرۆشتن (\$) *', 'Satış Fiyatı (\$) *'),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  if (sellingMethod == 'auction') ...[
                    const SizedBox(height: 10),
                    DropdownButtonFormField<int>(
                      initialValue: durationHours,
                      decoration: InputDecoration(
                        labelText: LanguageService.tr('Auction Duration', 'مدة المزاد', 'ماوەی مەزاد', 'Süre'),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      items: const [
                        DropdownMenuItem(value: 12, child: Text('12 Hours')),
                        DropdownMenuItem(value: 24, child: Text('24 Hours')),
                        DropdownMenuItem(value: 48, child: Text('48 Hours')),
                        DropdownMenuItem(value: 72, child: Text('72 Hours')),
                      ],
                      onChanged: (v) => setS(() => durationHours = v ?? 48),
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextField(
                    controller: descCtrl,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: LanguageService.tr('Description', 'الوصف', 'وەسف', 'Açıklama'),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: condCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: LanguageService.tr('Conditions', 'الشروط', 'مەرجەکان', 'Koşullar'),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: saving
                          ? null
                          : () async {
                              final p = double.tryParse(priceCtrl.text.trim()) ?? 0;
                              if (titleCtrl.text.trim().length < 2 || p <= 0) return;
                              setS(() => saving = true);
                              try {
                                await sellerMarketplaceService.createListing({
                                  'source': source,
                                  'source_order_id': prefill?['source_order_id'],
                                  'source_product_id': prefill?['source_product_id'],
                                  'store_name': storeCtrl.text.trim(),
                                  'title': titleCtrl.text.trim(),
                                  'subtitle': subtitleCtrl.text.trim(),
                                  'description': descCtrl.text.trim(),
                                  'conditions': condCtrl.text.trim(),
                                  'category': category,
                                  'images': uploadedUrls,
                                  'selling_method': sellingMethod,
                                  'purchase_price': prefill?['purchase_price'] ?? 0,
                                  'starting_bid': sellingMethod == 'auction' ? p : 1,
                                  'selling_price': sellingMethod == 'direct_buy' ? p : 0,
                                  'duration_hours': durationHours,
                                });
                                if (ctx.mounted) Navigator.pop(ctx, true);
                              } catch (e) {
                                setS(() => saving = false);
                                if (ctx.mounted) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(backgroundColor: _red, content: Text(SellerMarketplaceService.extractError(e))),
                                  );
                                }
                              }
                            },
                      style: ElevatedButton.styleFrom(backgroundColor: _orange, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                      child: saving
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : Text(
                              LanguageService.tr('Submit for Admin Review', 'إرسال للمراجعة', 'ناردن بۆ پێداچوونەوە', 'Yönetici Onayına Gönder'),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (submitted == true && mounted) {
      setState(() => _section = 'pending');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF16A34A),
          content: Text(
            LanguageService.tr(
              'Product submitted! Status: Pending Review.',
              'تم إرسال المنتج! الحالة: قيد المراجعة.',
              'کاڵا نێردرا! دۆخ: لەژێر پێداچوونەوەدایە.',
              'Ürün gönderildi! Durum: İncelemede.',
            ),
          ),
        ),
      );
      _load();
    }
  }
}
