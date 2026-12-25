import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../services/language_service.dart';

/// Dedicated independent bottom navigation bar EXCLUSIVELY for the Sellers section.
/// Matches the exact clean blue-pill visual style of IRAQ BID while keeping
/// Sellers 100% separated from "Our Products" (zero Bids, Wishlist, or Wons tabs).
/// Zero emojis used.
class SellersBottomNavBar extends StatelessWidget {
  final String currentRoute;

  const SellersBottomNavBar({
    super.key,
    required this.currentRoute,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: LanguageService.languageNotifier,
      builder: (context, _, __) {
        final isRTL = LanguageService.isRTL;
        final isSellersActive = currentRoute == '/sellers' ||
            currentRoute.startsWith('/seller-product') ||
            currentRoute.startsWith('/seller-store');
        final isMySalesActive = currentRoute == '/sales-management?tab=sales';
        final isMyProductsActive = currentRoute == '/sales-management';
        final isProfileActive = currentRoute == '/seller-profile';

        return Directionality(
          textDirection: isRTL ? TextDirection.rtl : TextDirection.ltr,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: const Border(
                top: BorderSide(color: Color(0xFFF1F5F9), width: 1.2),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 20,
                  offset: const Offset(0, -6),
                ),
              ],
            ),
            child: SafeArea(
              child: Container(
                height: 64,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _SellersNavItem(
                      icon: Icons.storefront_outlined,
                      activeIcon: Icons.storefront_rounded,
                      label: LanguageService.tr('Sellers', 'البائعين', 'فرۆشیاران', 'Satıcılar'),
                      isActive: isSellersActive,
                      onTap: () {
                        if (currentRoute != '/sellers') {
                          context.go('/sellers');
                        }
                      },
                    ),
                    _SellersNavItem(
                      icon: Icons.inventory_2_outlined,
                      activeIcon: Icons.inventory_2_rounded,
                      label: LanguageService.tr('My Products', 'منتجاتي', 'کاڵاکانم', 'Ürünlerim'),
                      isActive: isMyProductsActive,
                      onTap: () {
                        if (!isMyProductsActive) {
                          context.go('/sales-management');
                        }
                      },
                    ),
                    _SellersNavItem(
                      icon: Icons.payments_outlined,
                      activeIcon: Icons.payments_rounded,
                      label: LanguageService.tr('My Sales', 'مبيعاتي', 'فرۆشتنەکانم', 'Satışlarım'),
                      isActive: isMySalesActive,
                      onTap: () {
                        if (!isMySalesActive) {
                          context.go('/sales-management?tab=sales');
                        }
                      },
                    ),
                    _SellersNavItem(
                      icon: Icons.person_outline_rounded,
                      activeIcon: Icons.person_rounded,
                      label: LanguageService.tr('Profile', 'حسابي', 'پڕۆفایل', 'Profil'),
                      isActive: isProfileActive,
                      onTap: () {
                        if (!isProfileActive) {
                          context.go('/seller-profile');
                        }
                      },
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
}

class _SellersNavItem extends StatefulWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _SellersNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  State<_SellersNavItem> createState() => _SellersNavItemState();
}

class _SellersNavItemState extends State<_SellersNavItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
      reverseDuration: const Duration(milliseconds: 140),
    );
    _scale = Tween<double>(begin: 1.0, end: 0.84).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _tap() async {
    HapticFeedback.selectionClick();
    await _ctrl.forward();
    await _ctrl.reverse();
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    const activeColor = Color(0xFF0284C7);
    const inactiveColor = Color(0xFF94A3B8);

    return GestureDetector(
      onTap: _tap,
      behavior: HitTestBehavior.opaque,
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: widget.isActive ? const Color(0xFFE0F2FE) : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  widget.isActive ? widget.activeIcon : widget.icon,
                  color: widget.isActive ? activeColor : inactiveColor,
                  size: 23,
                ),
              ),
              const SizedBox(height: 2),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                style: TextStyle(
                  fontSize: 11,
                  color: widget.isActive ? activeColor : inactiveColor,
                  fontWeight: widget.isActive ? FontWeight.w800 : FontWeight.w600,
                ),
                child: Text(widget.label, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
