import 'dart:async';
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
import '../services/storage_service.dart';

class SellerProductDetailScreen extends StatefulWidget {
  final int listingId;
  const SellerProductDetailScreen({super.key, required this.listingId});

  @override
  State<SellerProductDetailScreen> createState() => _SellerProductDetailScreenState();
}

class _SellerProductDetailScreenState extends State<SellerProductDetailScreen> {
  Map<String, dynamic>? _item;
  bool _loading = true;
  bool _submitting = false;
  int _activeImage = 0;
  int _infoTab = 0; // 0 = Description, 1 = Conditions
  double _bidAmount = 1;
  bool _wishlisted = false;
  bool _autoBidEnabled = false;
  bool _savingAutoBid = false;
  bool _autoBidUserDirty = false;
  double? _autoBidMax;
  final TextEditingController _autoBidCtrl = TextEditingController();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _item?['selling_method'] == 'auction') setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _autoBidCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final data = await sellerMarketplaceService.fetchListingDetail(widget.listingId);
      final cur = double.tryParse('${data['current_bid'] ?? 0}') ?? 0;
      final start = double.tryParse('${data['starting_bid'] ?? 1}') ?? 1;
      final inc = double.tryParse('${data['bid_increment'] ?? 1}') ?? 1;
      if (mounted) {
        setState(() {
          _item = data;
          _bidAmount = cur > 0 ? (cur + inc) : start;
          _loading = false;
        });
      }
      if (await StorageService.isLoggedIn() && !_autoBidUserDirty) {
        try {
          final ab = await sellerMarketplaceService.getSellerAutoBid(widget.listingId);
          if (mounted && !_autoBidUserDirty) {
            final act = ab['is_active'] == true;
            final mx = double.tryParse('${ab['max_amount'] ?? ''}');
            setState(() {
              _autoBidEnabled = act;
              _autoBidMax = mx;
              if (mx != null && mx > 0 && _autoBidCtrl.text.isEmpty) {
                _autoBidCtrl.text = mx % 1 == 0 ? '${mx.toInt()}' : mx.toStringAsFixed(2);
              }
            });
          }
        } catch (_) {}
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _fmtMoney(double v) => SellerMarketplaceService.formatIqd(v);

  String _timeLeftText(dynamic endRaw) {
    if (endRaw == null) return '--:--:--';
    final end = DateTime.tryParse(endRaw.toString());
    if (end == null) return '--:--:--';
    final diff = end.difference(DateTime.now());
    if (diff.isNegative) {
      return LanguageService.tr('Ended', 'انتهى', 'تەواو بوو', 'Bitti');
    }
    final h = diff.inHours;
    final m = diff.inMinutes % 60;
    final s = diff.inSeconds % 60;
    return '${h.toString().padLeft(2, '0')}h ${m.toString().padLeft(2, '0')}m ${s.toString().padLeft(2, '0')}s';
  }

  String _ago(dynamic raw) {
    final dt = DateTime.tryParse((raw ?? '').toString());
    if (dt == null) return '';
    final d = DateTime.now().difference(dt);
    if (d.inMinutes < 1) return LanguageService.tr('Just now', 'الآن', 'ئێستا', 'Az önce');
    if (d.inHours < 1) return '${d.inMinutes}m ago';
    if (d.inDays < 1) return '${d.inHours}h ago';
    return '${d.inDays}d ago';
  }

  Future<void> _ensureAuth() async {
    final ok = await StorageService.isLoggedIn();
    if (!ok && mounted) {
      context.push('/auth');
      throw Exception('LOGIN_REQUIRED');
    }
  }

  Future<void> _handleAutoBidToggle(bool enable) async {
    try {
      await _ensureAuth();
    } catch (_) {
      return;
    }
    if (!enable) {
      setState(() => _savingAutoBid = true);
      try {
        await sellerMarketplaceService.setSellerAutoBid(widget.listingId, isActive: false);
        if (mounted) {
          setState(() {
            _autoBidUserDirty = false;
            _autoBidEnabled = false;
            _autoBidMax = null;
          });
        }
      } catch (_) {}
      if (mounted) setState(() => _savingAutoBid = false);
      return;
    }
    setState(() {
      _autoBidUserDirty = true;
      _autoBidEnabled = true;
    });
  }

  Future<void> _saveSellerAutoBid() async {
    try {
      await _ensureAuth();
    } catch (_) {
      return;
    }
    final maxAmt = double.tryParse(_autoBidCtrl.text.trim()) ?? 0;
    if (maxAmt <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFFDC2626),
          content: Text(
            LanguageService.tr(
              'Please enter your maximum bid amount',
              'يرجى إدخال الحد الأقصى لمزايدتك',
              'تکایە زۆرترین بڕی مەزادەکەت بنووسە',
              'Lütfen maksimum teklif tutarınızı girin',
            ),
          ),
        ),
      );
      return;
    }
    setState(() => _savingAutoBid = true);
    HapticFeedback.mediumImpact();
    try {
      await sellerMarketplaceService.setSellerAutoBid(
        widget.listingId,
        isActive: true,
        maxAmount: maxAmt,
      );
      if (mounted) {
        setState(() {
          _autoBidUserDirty = false;
          _autoBidEnabled = true;
          _autoBidMax = maxAmt;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF7C3AED),
            content: Text(
              LanguageService.tr(
                'Auto Bid enabled up to ${_fmtMoney(maxAmt)}',
                'تم تفعيل المزايدة التلقائية حتى ${_fmtMoney(maxAmt)}',
                'مەزادی خۆکار چالاککرا تا ${_fmtMoney(maxAmt)}',
                'Otomatik Teklif ${_fmtMoney(maxAmt)} tutarına kadar aktif edildi',
              ),
            ),
          ),
        );
      }
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFFDC2626),
            content: Text(SellerMarketplaceService.extractError(e)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _savingAutoBid = false);
    }
  }

  Future<void> _handleBid() async {
    if (_autoBidEnabled && _autoBidCtrl.text.trim().isNotEmpty) {
      final parsed = double.tryParse(_autoBidCtrl.text.trim()) ?? 0;
      if (parsed > 0 && parsed != _autoBidMax) {
        await _saveSellerAutoBid();
        return;
      }
    }
    try {
      await _ensureAuth();
    } catch (_) {
      return;
    }
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          LanguageService.tr(
            'Confirm Seller Auction Bid',
            'تأكيد مزايدة البائع',
            'دڵنیاکردنەوەی مەزادی فرۆشیار',
            'Satıcı Açık Artırma Teklifi',
          ),
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
        ),
        content: Text(
          LanguageService.tr(
            'You are placing a binding bid of ${_fmtMoney(_bidAmount)} on this seller listing.',
            'أنت تقدم مزايدة ملزمة بمبلغ ${_fmtMoney(_bidAmount)} على منتج هذا البائع.',
            'تۆ مەزادێکی پابەندکەر بە بڕی ${_fmtMoney(_bidAmount)} دەکەیت لەسەر ئەم کاڵایە.',
            'Bu satıcı ürünü için ${_fmtMoney(_bidAmount)} tutarında bağlayıcı teklif veriyorsunuz.',
          ),
          style: const TextStyle(fontSize: 14, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(LanguageService.tr('Cancel', 'إلغاء', 'پاشگەزبوونەوە', 'İptal')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF6B00),
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(
              LanguageService.tr('Confirm Bid', 'تأكيد المزايدة', 'دڵنیاکردنەوە', 'Onayla'),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _submitting = true);
    HapticFeedback.mediumImpact();
    try {
      await sellerMarketplaceService.placeBid(widget.listingId, _bidAmount);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF16A34A),
            content: Text(
              LanguageService.tr(
                'Bid placed successfully at ${_fmtMoney(_bidAmount)}',
                'تم تقديم المزايدة بنجاح بمبلغ ${_fmtMoney(_bidAmount)}',
                'مەزادەکە بە سەرکەوتوویی تۆمارکرا بە ${_fmtMoney(_bidAmount)}',
                'Teklifiniz ${_fmtMoney(_bidAmount)} olarak başarıyla verildi',
              ),
            ),
          ),
        );
      }
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFFDC2626),
            content: Text(SellerMarketplaceService.extractError(e)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _handleBuyNow() async {
    try {
      await _ensureAuth();
    } catch (_) {
      return;
    }
    if (!mounted) return;
    final price = double.tryParse('${_item?['selling_price'] ?? 0}') ?? 0;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: LanguageService.isRTL ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            LanguageService.tr('Confirm Purchase', 'تأكيد الشراء', 'دڵنیابوونەوە لە کڕین', 'Satın Almayı Onayla'),
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          content: Text(
            LanguageService.tr(
              'Buy "${_item?['title']}" now for ${_fmtMoney(price)}?',
              'شراء "${_item?['title']}" الآن بسعر ${_fmtMoney(price)}؟',
              'کڕینی "${_item?['title']}" ئێستا بە ${_fmtMoney(price)}؟',
              '"${_item?['title']}" ürününü ${_fmtMoney(price)} karşılığında satın almak istiyor musunuz?',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(LanguageService.tr('Cancel', 'إلغاء', 'پاشگەزبوونەوە', 'İptal')),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF6B00), foregroundColor: Colors.white),
              child: Text(LanguageService.tr('Buy Now', 'اشترِ الآن', 'ئێستا بکڕە', 'Hemen Al')),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    setState(() => _submitting = true);
    try {
      await sellerMarketplaceService.buyNow(widget.listingId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF16A34A),
            content: Text(
              LanguageService.tr(
                'Order placed! The seller will contact you for delivery.',
                'تم تسجيل الطلب! سيتواصل معك البائع للتوصيل.',
                'داواکاری تۆمارکرا! فرۆشیار بۆ گەیاندن پەیوەندیت پێوە دەکات.',
                'Sipariş alındı! Satıcı teslimat için sizinle iletişime geçecektir.',
              ),
            ),
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(backgroundColor: const Color(0xFFDC2626), content: Text(SellerMarketplaceService.extractError(e))),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _showOfferSheet() async {
    try {
      await _ensureAuth();
    } catch (_) {
      return;
    }
    if (!mounted) return;
    final priceCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Directionality(
        textDirection: LanguageService.isRTL ? TextDirection.rtl : TextDirection.ltr,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(width: 40, height: 4, margin: const EdgeInsets.only(bottom: 14), decoration: BoxDecoration(color: const Color(0xFFCBD5E1), borderRadius: BorderRadius.circular(99))),
              ),
              Text(
                LanguageService.tr('Place an Offer', 'قدم عرضاً', 'پێشنیاری نرخ بنێرە', 'Teklif Ver'),
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: priceCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: LanguageService.tr('Offer Amount (IQD)', 'قيمة العرض (IQD)', 'بڕی پێشنیار (IQD)', 'Teklif Tutarı (IQD)'),
                  prefixIcon: const Icon(Icons.attach_money_rounded, color: Color(0xFFFF6B00)),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: LanguageService.tr('Note (optional)', 'ملاحظة (اختياري)', 'تێبینی (ئارەزوومەندانە)', 'Not (isteğe bağlı)'),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () async {
                  final amt = double.tryParse(priceCtrl.text.trim()) ?? 0;
                  if (amt <= 0) return;
                  try {
                    await sellerMarketplaceService.placeOffer(widget.listingId, amt, note: noteCtrl.text.trim());
                    if (ctx.mounted) Navigator.pop(ctx, true);
                  } catch (e) {
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        SnackBar(backgroundColor: const Color(0xFFDC2626), content: Text(SellerMarketplaceService.extractError(e))),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                label: Text(
                  LanguageService.tr('Send Offer', 'إرسال العرض', 'ناردنی پێشنیار', 'Teklifi Gönder'),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF6B00),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (sent == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF16A34A),
          content: Text(
            LanguageService.tr('Your offer has been sent to the seller.', 'تم إرسال عرضك إلى البائع.', 'پێشنیارەکەت بۆ فرۆشیار نێردرا.', 'Teklifiniz satıcıya gönderildi.'),
          ),
        ),
      );
      _load();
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
            backgroundColor: Colors.white,
            bottomNavigationBar: const SellersBottomNavBar(currentRoute: '/sellers'),
            body: SafeArea(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFFFF6B00)))
                  : _item == null
                      ? Center(
                          child: Text(
                            LanguageService.tr('Product not found', 'المنتج غير موجود', 'کاڵا نەدۆزرایەوە', 'Ürün bulunamadı'),
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                        )
                      : _buildBody(isRTL),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBody(bool isRTL) {
    final item = _item!;
    final imgs = SellerMarketplaceService.parseImages(item['images']);
    final isAuction = item['selling_method'] == 'auction';
    final curBid = double.tryParse('${item['current_bid'] ?? 0}') ?? 0;
    final startBid = double.tryParse('${item['starting_bid'] ?? 1}') ?? 1;
    final inc = double.tryParse('${item['bid_increment'] ?? 1}') ?? 1;
    final sellingPrice = double.tryParse('${item['selling_price'] ?? 0}') ?? 0;
    final bids = (item['bids'] is List) ? (item['bids'] as List).cast<Map>() : <Map>[];
    final storeName = (item['seller_store_name'] ?? item['store_name'] ?? 'IRAQ BID Seller').toString();
    final sellerId = (item['seller_id'] as num?)?.toInt() ?? 0;
    final descLines = (item['description'] ?? '').toString().split('\n').where((l) => l.trim().isNotEmpty).toList();
    final condLines = (item['conditions'] ?? '').toString().split('\n').where((l) => l.trim().isNotEmpty).toList();

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Bar with original logo
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
            child: Row(
              children: [
                _iconCircle(isRTL ? Icons.chevron_right_rounded : Icons.chevron_left_rounded, () => context.pop()),
                Expanded(
                  child: Center(
                    child: const IraqBidBrandLogo(height: 34),
                  ),
                ),
                LanguageDropdownButton(compact: true, onChanged: () => setState(() {})),
                const SizedBox(width: 6),
                Builder(
                  builder: (btnCtx) => _iconCircle(Icons.share_outlined, () async {
                    final shareText = '${item['title']} - ${LanguageService.tr('IRAQ BID Sellers', 'بائعي مزاد العراق', 'فرۆشیارانی مزادی عێراق', 'IRAQ BID Satıcılar')}\nhttps://link.iraqbid.net/seller-product/${widget.listingId}';
                    try {
                      final box = btnCtx.findRenderObject() as RenderBox?;
                      final origin = box != null ? (box.localToGlobal(Offset.zero) & box.size) : null;
                      await Share.share(shareText, sharePositionOrigin: origin);
                    } catch (_) {
                      await Clipboard.setData(ClipboardData(text: shareText));
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: const Color(0xFF16A34A),
                            content: Text(LanguageService.tr('Link copied to clipboard', 'تم نسخ الرابط', 'لینک کۆپی کرا', 'Bağlantı kopyalandı')),
                          ),
                        );
                      }
                    }
                  }),
                ),
                const SizedBox(width: 6),
                _iconCircle(
                  _wishlisted ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  () async {
                    try {
                      await _ensureAuth();
                      final added = await sellerMarketplaceService.toggleSellerWishlist(widget.listingId);
                      if (mounted) setState(() => _wishlisted = added);
                    } catch (_) {}
                  },
                  color: _wishlisted ? const Color(0xFFEF4444) : const Color(0xFF0F172A),
                ),
              ],
            ),
          ),

          // Main Image Viewer
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    height: 245,
                    width: double.infinity,
                    color: const Color(0xFFF8FAFC),
                    child: imgs.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: imgs[_activeImage.clamp(0, imgs.length - 1)],
                            fit: BoxFit.cover,
                          )
                        : const Center(child: Icon(Icons.inventory_2_outlined, size: 64, color: Color(0xFF94A3B8))),
                  ),
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isAuction ? const Color(0xFFFF6B00) : const Color(0xFF7C3AED),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(isAuction ? Icons.gavel_rounded : Icons.shopping_cart_outlined, size: 14, color: Colors.white),
                        const SizedBox(width: 5),
                        Text(
                          isAuction
                              ? LanguageService.tr('Auction', 'مزاد', 'مەزاد', 'Açık Artırma')
                              : LanguageService.tr('Direct Buy', 'شراء مباشر', 'کڕینی ڕاستەوخۆ', 'Doğrudan Al'),
                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                ),
                if (imgs.isNotEmpty)
                  Positioned(
                    bottom: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        '${_activeImage + 1}/${imgs.length}',
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Thumbnails
          if (imgs.length > 1)
            SizedBox(
              height: 68,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                itemCount: imgs.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final sel = idx == _activeImage;
                  return GestureDetector(
                    onTap: () => setState(() => _activeImage = idx),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 62,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: sel ? const Color(0xFFFF6B00) : const Color(0xFFE2E8F0),
                          width: sel ? 2.2 : 1,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: CachedNetworkImage(imageUrl: imgs[idx], fit: BoxFit.cover),
                      ),
                    ),
                  );
                },
              ),
            ),

          // Title & Store Link
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (item['title'] ?? '').toString(),
                  style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: Color(0xFF0F172A), height: 1.2),
                ),
                if ((item['subtitle'] ?? '').toString().trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    item['subtitle'].toString(),
                    style: const TextStyle(fontSize: 13, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                  ),
                ],
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () => context.push('/seller-store/$sellerId'),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.storefront_rounded, size: 17, color: Color(0xFF0F172A)),
                      const SizedBox(width: 6),
                      Text(
                        storeName,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                      ),
                      const SizedBox(width: 2),
                      const Icon(Icons.chevron_right_rounded, size: 18, color: Color(0xFF475569)),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // AUCTION UI (matches mockup 2) vs DIRECT BUY UI (matches mockup 3)
          if (isAuction) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFFED7AA).withValues(alpha: 0.7)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            curBid > 0
                                ? LanguageService.tr('Current Bid', 'المزايدة الحالية', 'نرخی ئێستا', 'Güncel Teklif')
                                : LanguageService.tr('Starting Bid', 'بداية المزاد', 'نرخی دەستپێک', 'Başlangıç Teklifi'),
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF334155)),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _fmtMoney(curBid > 0 ? curBid : startBid),
                            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Color(0xFFFF6B00)),
                          ),
                        ],
                      ),
                    ),
                    Container(width: 1, height: 42, color: const Color(0xFFE5D5C5)),
                    const SizedBox(width: 18),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          LanguageService.tr('Bids', 'المزايدات', 'مەزادەکان', 'Teklifler'),
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF334155)),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(Icons.gavel_rounded, size: 20, color: Color(0xFF0F172A)),
                            const SizedBox(width: 6),
                            Text('${bids.length}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3E8FF),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.schedule_rounded, color: Color(0xFF6D28D9), size: 20),
                    const SizedBox(width: 8),
                    Text(
                      LanguageService.tr('Time Left', 'الوقت المتبقي', 'کاتی ماوە', 'Kalan Süre'),
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Color(0xFF4C1D95)),
                    ),
                    const Spacer(),
                    Text(
                      _timeLeftText(item['auction_end_time']),
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Color(0xFF5B21B6)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4))],
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Text(
                          LanguageService.tr('Place Your Bid', 'قدم مزايدتك', 'مەزادەکەت بنێرە', 'Teklifinizi Verin'),
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                        ),
                        const Spacer(),
                        Text(
                          '${LanguageService.tr('Bid Increment:', 'الزيادة:', 'زیادکردن:', 'Artış:')} ${_fmtMoney(inc)}',
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFFFF6B00)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: [
                          _stepBtn(Icons.remove_rounded, () {
                            final minVal = curBid > 0 ? curBid + inc : startBid;
                            if (_bidAmount - inc >= minVal) {
                              HapticFeedback.selectionClick();
                              setState(() => _bidAmount -= inc);
                            }
                          }),
                          Expanded(
                            child: Center(
                              child: Text(
                                _fmtMoney(_bidAmount),
                                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
                              ),
                            ),
                          ),
                          _stepBtn(Icons.add_rounded, () {
                            HapticFeedback.selectionClick();
                            setState(() => _bidAmount += inc);
                          }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Dedicated Sellers Auto Bid Card (matches mockup)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F3FF),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFDDD6FE), width: 1.2),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.smart_toy_outlined, size: 28, color: Color(0xFF6D28D9)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          LanguageService.tr('Auto Bid', 'مزايدة تلقائية', 'مەزادی خۆکار', 'Otomatik Teklif'),
                                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Color(0xFF1E1B4B)),
                                        ),
                                        const SizedBox(width: 4),
                                        const Icon(Icons.info_outline_rounded, size: 15, color: Color(0xFF6D28D9)),
                                      ],
                                    ),
                                    Text(
                                      LanguageService.tr(
                                        'Automatically place higher bids for you until your maximum amount.',
                                        'يقدم النظام مزايدات أعلى تلقائياً حتى حدك الأقصى.',
                                        'بە شێوەیەکی خۆکار مەزاد دەکات تا زۆرترین بڕەکەت.',
                                        'Maksimum tutarınıza kadar otomatik daha yüksek teklif verir.',
                                      ),
                                      style: const TextStyle(fontSize: 10.5, color: Color(0xFF475569), height: 1.25),
                                    ),
                                  ],
                                ),
                              ),
                              Switch(
                                value: _autoBidEnabled,
                                activeColor: Colors.white,
                                activeTrackColor: const Color(0xFF7C3AED),
                                onChanged: _savingAutoBid ? null : _handleAutoBidToggle,
                              ),
                            ],
                          ),
                          AnimatedCrossFade(
                            duration: const Duration(milliseconds: 220),
                            crossFadeState: _autoBidEnabled ? CrossFadeState.showSecond : CrossFadeState.showFirst,
                            firstChild: const SizedBox.shrink(),
                            secondChild: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      flex: 5,
                                      child: Text(
                                        LanguageService.tr('Your Maximum Bid', 'حدك الأقصى', 'زۆرترین مەزاد', 'Maksimum Teklif'),
                                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 5,
                                      child: SizedBox(
                                        height: 36,
                                        child: TextField(
                                          controller: _autoBidCtrl,
                                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                                          decoration: InputDecoration(
                                            hintText: LanguageService.tr('Enter amount', 'أدخل المبلغ', 'بڕ بنووسە', 'Tutar girin'),
                                            hintStyle: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                                            suffixText: 'IQD',
                                            filled: true,
                                            fillColor: Colors.white,
                                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
                                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
                                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFF7C3AED), width: 1.5)),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(Icons.check_circle_outline_rounded, size: 16, color: Color(0xFF6D28D9)),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        _autoBidMax != null && _autoBidMax! > 0
                                            ? LanguageService.tr(
                                                'Active up to ${_fmtMoney(_autoBidMax!)}. System bids automatically.',
                                                'مفعلة حتى ${_fmtMoney(_autoBidMax!)}. المزايدة تتم تلقائياً.',
                                                'چالاکە تا ${_fmtMoney(_autoBidMax!)}. خۆکارانە مەزاد دەکات.',
                                                '${_fmtMoney(_autoBidMax!)} tutarına kadar aktif.',
                                              )
                                            : LanguageService.tr(
                                                'The system will automatically bid for you up to the maximum amount you enter.',
                                                'سيزايد النظام تلقائياً حتى الحد الأقصى الذي تدخله.',
                                                'سیستەم بە شێوەی خۆکار مەزاد دەکات تا ئەو بڕەی دیاریدەکەیت.',
                                                'Sistem girdiğiniz maksimum tutara kadar otomatik teklif verir.',
                                              ),
                                        style: const TextStyle(fontSize: 10.5, color: Color(0xFF4C1D95), fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                SizedBox(
                                  width: double.infinity,
                                  height: 36,
                                  child: ElevatedButton(
                                    onPressed: _savingAutoBid ? null : _saveSellerAutoBid,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF7C3AED),
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    ),
                                    child: _savingAutoBid
                                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                        : Text(
                                            LanguageService.tr('Save Auto Bid', 'حفظ المزايدة التلقائية', 'پاشەکەوتکردن', 'Otomatik Teklifi Kaydet'),
                                            style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w800),
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: _submitting ? null : _handleBid,
                        icon: _submitting
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : const Icon(Icons.gavel_rounded, color: Colors.white, size: 19),
                        label: Text(
                          LanguageService.tr('Place Bid', 'تقديم المزايدة', 'مەزاد بکە', 'Teklif Ver'),
                          style: const TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w800),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFF6B00),
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            // Bidders Ranked List
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${LanguageService.tr('Bidders', 'المزايدون', 'مەزادکەران', 'Teklif Verenler')} (${bids.length})',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                        ),
                        if (bids.isNotEmpty)
                          GestureDetector(
                            onTap: () => _showAllBiddersSheet(bids),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  LanguageService.tr('View All', 'عرض الكل', 'بینینی هەمووی', 'Tümünü Gör'),
                                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFFFF6B00)),
                                ),
                                Icon(
                                  isRTL ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                                  size: 16,
                                  color: const Color(0xFFFF6B00),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (bids.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          LanguageService.tr('Be the first to place a bid.', 'كن أول من يقدم مزايدة.', 'یەکەم کەس بە کە مەزاد بکات.', 'İlk teklifi siz verin.'),
                          style: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
                        ),
                      )
                    else
                      ...bids.take(10).toList().asMap().entries.map((entry) {
                        final idx = entry.key;
                        final b = entry.value;
                        final color = idx == 0
                            ? const Color(0xFFF59E0B)
                            : idx == 1
                                ? const Color(0xFF94A3B8)
                                : idx == 2
                                    ? const Color(0xFFB45309)
                                    : const Color(0xFFCBD5E1);
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(color: color.withValues(alpha: 0.2), shape: BoxShape.circle),
                                child: Icon(idx < 3 ? Icons.workspace_premium_rounded : Icons.person_rounded, size: 16, color: color),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text((b['bidder_name'] ?? 'Bidder').toString(), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                              ),
                              Text(
                                _fmtMoney(double.tryParse('${b['amount'] ?? 0}') ?? 0),
                                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Color(0xFFFF6B00)),
                              ),
                              const SizedBox(width: 12),
                              Text(_ago(b['created_at']), style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ),
          ] else ...[
            // Direct Buy Price Card
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFFED7AA).withValues(alpha: 0.7)),
                ),
                child: Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          LanguageService.tr('Price', 'السعر', 'نرخ', 'Fiyat'),
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF334155)),
                        ),
                        Text(
                          _fmtMoney(sellingPrice),
                          style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: Color(0xFFFF6B00)),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(20)),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle_rounded, size: 15, color: Color(0xFF16A34A)),
                          const SizedBox(width: 5),
                          Text(
                            LanguageService.tr('In Stock', 'متوفر', 'بەردەستە', 'Stokta'),
                            style: const TextStyle(color: Color(0xFF15803D), fontSize: 12.5, fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _submitting ? null : _handleBuyNow,
                  icon: _submitting
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.shopping_cart_outlined, color: Colors.white, size: 20),
                  label: Text(
                    LanguageService.tr('Buy Now', 'اشترِ الآن', 'ئێستا بکڕە', 'Hemen Al'),
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF6B00),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _showOfferSheet,
                      icon: const Icon(Icons.gavel_rounded, size: 18, color: Color(0xFFEA580C)),
                      label: Text(
                        LanguageService.tr('Place an Offer', 'قدم عرضاً', 'پێشنیار بنێرە', 'Teklif Ver'),
                        style: const TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.w800, fontSize: 13),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFFFDBA74)),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => context.push('/seller-store/$sellerId'),
                      icon: const Icon(Icons.storefront_outlined, size: 18, color: Color(0xFF7C3AED)),
                      label: Text(
                        LanguageService.tr('View Store', 'عرض المتجر', 'بینینی دوکان', 'Mağazayı Gör'),
                        style: const TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.w800, fontSize: 13),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFFE2E8F0)),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 18),

          // Description / Conditions Tabs
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _infoTab = 0),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _infoTab == 0 ? const Color(0xFFFF6B00) : Colors.transparent,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Center(
                          child: Text(
                            LanguageService.tr('Description', 'الوصف', 'وەسف', 'Açıklama'),
                            style: TextStyle(fontWeight: FontWeight.w800, color: _infoTab == 0 ? Colors.white : const Color(0xFF334155)),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _infoTab = 1),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _infoTab == 1 ? const Color(0xFFFF6B00) : Colors.transparent,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Center(
                          child: Text(
                            LanguageService.tr('Conditions', 'الشروط', 'مەرجەکان', 'Koşullar'),
                            style: TextStyle(fontWeight: FontWeight.w800, color: _infoTab == 1 ? Colors.white : const Color(0xFF334155)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: Column(
                key: ValueKey(_infoTab),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: (_infoTab == 0 ? descLines : condLines).isEmpty
                    ? [
                        Text(
                          _infoTab == 0
                              ? LanguageService.tr('No description provided.', 'لا يوجد وصف.', 'هیچ وەسفێک نییە.', 'Açıklama yok.')
                              : LanguageService.tr(
                                  'All sales and returns follow IRAQ BID seller guidelines.',
                                  'تخضع جميع المبيعات والإرجاع لإرشادات البائعين في مزاد العراق.',
                                  'هەموو فرۆشتن و گەڕانەوەکان بەپێی ڕێنماییەکانی مزاد العراق دەبێت.',
                                  'Tüm satış ve iadeler IRAQ BID satıcı kurallarına tabidir.',
                                ),
                          style: const TextStyle(fontSize: 13.5, color: Color(0xFF475569), height: 1.45),
                        ),
                      ]
                    : (_infoTab == 0 ? descLines : condLines)
                        .map(
                          (line) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  margin: const EdgeInsets.only(top: 7, right: 10, left: 4),
                                  decoration: const BoxDecoration(color: Color(0xFFFF6B00), shape: BoxShape.circle),
                                ),
                                Expanded(
                                  child: Text(line.trim(), style: const TextStyle(fontSize: 13.5, color: Color(0xFF1E293B), height: 1.4)),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _iconCircle(IconData icon, VoidCallback onTap, {Color color = const Color(0xFF0F172A)}) {
    return Material(
      color: const Color(0xFFF8FAFC),
      shape: const CircleBorder(side: BorderSide(color: Color(0xFFE2E8F0))),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(width: 40, height: 40, child: Icon(icon, size: 20, color: color)),
      ),
    );
  }

  Future<void> _showAllBiddersSheet(List<Map> bids) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.62,
        minChildSize: 0.35,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, ctrl) => Column(
          children: [
            const SizedBox(height: 10),
            Container(width: 44, height: 4, decoration: BoxDecoration(color: const Color(0xFFCBD5E1), borderRadius: BorderRadius.circular(4))),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
              child: Row(
                children: [
                  Text(
                    '${LanguageService.tr('All Bidders', 'جميع المزايدين', 'هەموو مەزادکەران', 'Tüm Teklif Verenler')} (${bids.length})',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
                  ),
                  const Spacer(),
                  IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(ctx)),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.separated(
                controller: ctrl,
                padding: const EdgeInsets.all(16),
                itemCount: bids.length,
                separatorBuilder: (_, __) => const Divider(height: 14, color: Color(0xFFF1F5F9)),
                itemBuilder: (_, idx) {
                  final b = bids[idx];
                  final color = idx == 0
                      ? const Color(0xFFF59E0B)
                      : idx == 1
                          ? const Color(0xFF94A3B8)
                          : idx == 2
                              ? const Color(0xFFB45309)
                              : const Color(0xFFCBD5E1);
                  return Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(color: color.withValues(alpha: 0.2), shape: BoxShape.circle),
                        child: Icon(idx < 3 ? Icons.workspace_premium_rounded : Icons.person_rounded, size: 17, color: color),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text((b['bidder_name'] ?? 'Bidder').toString(), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                      ),
                      Text(
                        _fmtMoney(double.tryParse('${b['amount'] ?? 0}') ?? 0),
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5, color: Color(0xFFFF6B00)),
                      ),
                      const SizedBox(width: 12),
                      Text(_ago(b['created_at']), style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B))),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepBtn(IconData icon, VoidCallback onTap) {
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
