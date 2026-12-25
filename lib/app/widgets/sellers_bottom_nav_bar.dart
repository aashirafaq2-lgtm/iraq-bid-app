import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../services/language_service.dart';

/// Dedicated independent 5-tab bottom navigation bar EXCLUSIVELY for the Sellers section.
/// Exact same clean blue-pill visual style as Our Products, but every tab navigates to
/// Sellers-only screens backed exclusively by seller_* tables & /api/seller-marketplace/*.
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
        final isHomeActive = currentRoute == '/sellers' ||
            currentRoute.startsWith('/seller-product') ||
            currentRoute.startsWith('/seller-store');
        final isBidsActive = currentRoute == '/seller-bids';
        final isWishlistActive = currentRoute == '/seller-wishlist';
        final isWonsActive = currentRoute == '/seller-wons';
        final isProfileActive = currentRoute == '/seller-profile' ||
            currentRoute == '/sales-management';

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
                      icon: Icons.home_outlined,
                      activeIcon: Icons.home_rounded,
                      label: LanguageService.tr('Home', 'الرئيسية', 'سەرەکی', 'Ana Sayfa'),
                      isActive: isHomeActive,
                      onTap: () {
                        if (currentRoute != '/sellers') {
                          context.go('/sellers');
                        }
                      },
                    ),
                    _SellersNavItem(
                      icon: Icons.gavel_outlined,
                      activeIcon: Icons.gavel_rounded,
                      label: LanguageService.tr('Bids', 'المزادات', 'مەزادەکان', 'Teklifler'),
                      isActive: isBidsActive,
                      onTap: () {
                        if (!isBidsActive) {
                          context.go('/seller-bids');
                        }
                      },
                    ),
                    _SellersNavItem(
                      icon: Icons.favorite_border_rounded,
                      activeIcon: Icons.favorite_rounded,
                      label: LanguageService.tr('Wishlist', 'المفضلة', 'دڵخوازەکان', 'Favoriler'),
                      isActive: isWishlistActive,
                      onTap: () {
                        if (!isWishlistActive) {
                          context.go('/seller-wishlist');
                        }
                      },
                    ),
                    _SellersNavItem(
                      icon: Icons.check_circle_outline_rounded,
                      activeIcon: Icons.check_circle_rounded,
                      label: LanguageService.tr('Wons', 'الرابحة', 'براوەکان', 'Kazanılanlar'),
                      isActive: isWonsActive,
                      onTap: () {
                        if (!isWonsActive) {
                          context.go('/seller-wons');
                        }
                      },
                    ),
                    _SellersNavItem(
                      icon: Icons.person_outline_rounded,
                      activeIcon: Icons.person_rounded,
                      label: LanguageService.tr('Profile', 'حسابي', 'پڕۆفایل', 'Profil'),
                      isActive: isProfileActive,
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
    _scale = Tween<double>(begin: 1.0, end: 0.82).animate(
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
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.all(5),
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
