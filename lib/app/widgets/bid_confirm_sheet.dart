import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import '../services/language_service.dart';

class BidConfirmConfig {
  final bool enabled;
  final double shippingFeeUsd;
  final double freeDeliveryThresholdUsd;
  final String warningEn;
  final String warningAr;

  const BidConfirmConfig({
    this.enabled = true,
    this.shippingFeeUsd = 3,
    this.freeDeliveryThresholdUsd = 30,
    this.warningEn = 'Bids cannot be canceled after they are placed.',
    this.warningAr = 'لا يمكن إلغاء المزايدات بعد تقديمها.',
  });

  factory BidConfirmConfig.fromJson(Map<String, dynamic> data) {
    return BidConfirmConfig(
      enabled: data['bid_confirm_enabled'] != false,
      shippingFeeUsd: double.tryParse('${data['bid_shipping_fee_usd'] ?? 3}') ?? 3,
      freeDeliveryThresholdUsd:
          double.tryParse('${data['bid_free_delivery_threshold_usd'] ?? 30}') ?? 30,
      warningEn: (data['bid_confirm_warning_en'] ?? 'Bids cannot be canceled after they are placed.').toString(),
      warningAr: (data['bid_confirm_warning_ar'] ?? 'لا يمكن إلغاء المزايدات بعد تقديمها.').toString(),
    );
  }
}

class BidConfirmSheet {
  static BidConfirmConfig _cached = const BidConfirmConfig();
  static DateTime? _lastFetch;

  static Future<BidConfirmConfig> _getConfig() async {
    final now = DateTime.now();
    if (_lastFetch != null && now.difference(_lastFetch!).inSeconds < 60) {
      return _cached;
    }
    try {
      final res = await apiService.getPublicSettings();
      if (res['data'] is Map<String, dynamic>) {
        _cached = BidConfirmConfig.fromJson(res['data'] as Map<String, dynamic>);
        _lastFetch = now;
      }
    } catch (_) {}
    return _cached;
  }

  static String _fmtPrice(num v) {
    final d = v.toDouble();
    return d == d.roundToDouble() ? '\$${d.toInt()}' : '\$${d.toStringAsFixed(2)}';
  }

  /// Shows the "Confirm Your Bid" bottom sheet.
  /// Returns `true` if user taps Confirm Bid (or if disabled in Admin Panel), `false` if canceled.
  static Future<bool> show(
    BuildContext context, {
    required num bidAmount,
  }) async {
    final cfg = await _getConfig();
    if (!cfg.enabled) return true;
    if (!context.mounted) return false;

    HapticFeedback.lightImpact();
    final isAr = LanguageService.isArabic;
    final bidStr = _fmtPrice(bidAmount);
    final shipStr = _fmtPrice(cfg.shippingFeeUsd);
    final freeStr = _fmtPrice(cfg.freeDeliveryThresholdUsd);

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Directionality(
          textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              MediaQuery.of(ctx).padding.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Drag handle
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD1D5DB),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),

                // Header: Gavel icon + Title + Bid Amount
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: const BoxDecoration(
                        color: Color(0xFFFFF1E6),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.gavel_rounded,
                        color: Color(0xFFEA580C),
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAr ? 'تأكيد المزايدة' : 'Confirm Your Bid',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF111827),
                            ),
                          ),
                          const SizedBox(height: 2),
                          RichText(
                            text: TextSpan(
                              style: const TextStyle(
                                fontSize: 15,
                                color: Color(0xFF374151),
                                fontWeight: FontWeight.w500,
                              ),
                              children: [
                                TextSpan(
                                  text: isAr ? 'مبلغ مزايدتك: ' : 'Your bid amount: ',
                                ),
                                TextSpan(
                                  text: bidStr,
                                  style: const TextStyle(
                                    color: Color(0xFFEA580C),
                                    fontWeight: FontWeight.w800,
                                    fontSize: 17,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Card 1: Winning rule
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAF8F5),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFF3EFE9)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.emoji_events_outlined, color: Color(0xFFEA580C), size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: RichText(
                          text: TextSpan(
                            style: const TextStyle(
                              fontSize: 13.5,
                              height: 1.4,
                              color: Color(0xFF1F2937),
                            ),
                            children: isAr
                                ? [
                                    const TextSpan(text: 'إذا انتهى المزاد عند '),
                                    TextSpan(
                                      text: bidStr,
                                      style: const TextStyle(
                                        color: Color(0xFFEA580C),
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const TextSpan(
                                      text: ' وكنت صاحب أعلى مزايدة، فسيكون المنتج لك.',
                                    ),
                                  ]
                                : [
                                    const TextSpan(text: 'If the auction ends at '),
                                    TextSpan(
                                      text: bidStr,
                                      style: const TextStyle(
                                        color: Color(0xFFEA580C),
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const TextSpan(
                                      text: ' and you are the highest bidder, the product will be yours.',
                                    ),
                                  ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // Card 2: Delivery fee & Free delivery threshold
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFFED7AA).withOpacity(0.6)),
                  ),
                  child: IntrinsicHeight(
                    child: Row(
                      children: [
                        const Icon(Icons.local_shipping_outlined, color: Color(0xFFEA580C), size: 26),
                        Container(
                          width: 1,
                          margin: const EdgeInsets.symmetric(horizontal: 12),
                          color: const Color(0xFFE5D5C5),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isAr ? 'التوصيل:' : 'Delivery:',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF111827),
                                ),
                              ),
                              const SizedBox(height: 3),
                              RichText(
                                text: TextSpan(
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    color: Color(0xFF1F2937),
                                  ),
                                  children: isAr
                                      ? [
                                          TextSpan(
                                            text: '$shipStr ',
                                            style: const TextStyle(
                                              color: Color(0xFFEA580C),
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          const TextSpan(text: 'رسوم التوصيل لكل طلب.'),
                                        ]
                                      : [
                                          TextSpan(
                                            text: shipStr,
                                            style: const TextStyle(
                                              color: Color(0xFFEA580C),
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          const TextSpan(text: ' shipping fee per order.'),
                                        ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Padding(
                                    padding: EdgeInsets.only(top: 1),
                                    child: Icon(Icons.card_giftcard_rounded, color: Color(0xFFEA580C), size: 18),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: RichText(
                                      text: TextSpan(
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          height: 1.35,
                                          color: Color(0xFF1F2937),
                                        ),
                                        children: isAr
                                            ? [
                                                const TextSpan(text: 'توصيل مجاني عندما يصل '),
                                                const TextSpan(
                                                  text: 'إجمالي طلباتك',
                                                  style: TextStyle(fontWeight: FontWeight.w800),
                                                ),
                                                const TextSpan(text: ' إلى '),
                                                TextSpan(
                                                  text: '$freeStr أو أكثر.',
                                                  style: const TextStyle(
                                                    color: Color(0xFFEA580C),
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                              ]
                                            : [
                                                const TextSpan(text: 'Free delivery when the '),
                                                const TextSpan(
                                                  text: 'total amount of your orders',
                                                  style: TextStyle(fontWeight: FontWeight.w800),
                                                ),
                                                const TextSpan(text: ' reaches '),
                                                TextSpan(
                                                  text: '$freeStr or more.',
                                                  style: const TextStyle(
                                                    color: Color(0xFFEA580C),
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                              ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                // Card 3: Important Warning
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: Color(0xFFDC2626), size: 26),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isAr ? 'مهم:' : 'Important:',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFFDC2626),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isAr ? cfg.warningAr : cfg.warningEn,
                              style: const TextStyle(
                                fontSize: 13.5,
                                color: Color(0xFF991B1B),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Action Buttons: Cancel & Confirm Bid
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFEA580C),
                          side: const BorderSide(color: Color(0xFFEA580C), width: 1.5),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          isAr ? 'إلغاء' : 'Cancel',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        icon: const Icon(Icons.gavel_rounded, size: 18, color: Colors.white),
                        label: Text(
                          isAr ? 'تأكيد المزايدة' : 'Confirm Bid',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFF6B00),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    return confirmed == true;
  }
}
