import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../services/language_service.dart';

/// Dedicated independent bottom navigation bar EXCLUSIVELY for the Sellers section.
/// Completely separated from "Our Products" — intentionally excludes My Bids,
/// My Favorites (Wishlist), and My Won Auctions (Wons).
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
        final isMyProductsActive = currentRoute == '/sales-management';

        return Directionality(
          textDirection: isRTL ? TextDirection.rtl : TextDirection.ltr,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: const Border(
                top: BorderSide(color: Color(0xFFE2E8F0), width: 1.1),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 18,
                  offset: const Offset(0, -5),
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
                      activeColor: const Color(0xFF7C3AED),
                      activeBg: const Color(0xFFF3E8FF),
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
                      activeColor: const Color(0xFFFF6B00),
                      activeBg: const Color(0xFFFFF1E6),
                      onTap: () {
                        if (!isMyProductsActive) {
                          context.push('/sales-management');
                        }
                      },
                    ),
                    _SellersNavItem(
                      icon: Icons.grid_view_outlined,
                      activeIcon: Icons.grid_view_rounded,
                      label: LanguageService.tr('Our Products', 'منتجاتنا', 'کاڵاکانمان', 'Ürünlerimiz'),
                      isActive: false,
                      activeColor: const Color(0xFF0284C7),
                      activeBg: const Color(0xFFE0F2FE),
                      onTap: () {
                        context.go('/home');
                      },
                    ),
                    _SellersNavItem(
                      icon: Icons.person_outline_rounded,
                      activeIcon: Icons.person_rounded,
                      label: LanguageService.tr('Profile', 'حسابي', 'پڕۆفایل', 'Profil'),
                      isActive: currentRoute == '/seller-profile',
                      activeColor: const Color(0xFF0F172A),
                      activeBg: const Color(0xFFF1F5F9),
                      onTap: () {
                        if (currentRoute != '/seller-profile') {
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
  final Color activeColor;
  final Color activeBg;
  final VoidCallback onTap;

  const _SellersNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    required this.activeColor,
    required this.activeBg,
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
      duration: const Duration(milliseconds: 120),
      reverseDuration: const Duration(milliseconds: 120),
    );
    _scale = Tween<double>(begin: 1.0, end: 0.85).animate(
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
    const inactiveColor = Color(0xFF64748B);
    return GestureDetector(
      onTap: _tap,
      behavior: HitTestBehavior.opaque,
      child: ScaleTransition(
        scale: _scale,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: widget.isActive ? widget.activeBg : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  widget.isActive ? widget.activeIcon : widget.icon,
                  color: widget.isActive ? widget.activeColor : inactiveColor,
                  size: 22,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: widget.isActive ? FontWeight.w800 : FontWeight.w600,
                  color: widget.isActive ? widget.activeColor : inactiveColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
