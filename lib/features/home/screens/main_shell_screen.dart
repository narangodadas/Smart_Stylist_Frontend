import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/local_user.dart';
import '../../my_cupboard/screens/my_cupboard_screen.dart';
import '../../outfit/screens/generate_outfit.dart';
import '../../profile/screens/profile_screen.dart';
import 'home_screen.dart';

class MainShellScreen extends StatefulWidget {
  final LocalUser user;

  const MainShellScreen({super.key, required this.user});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _currentIndex = 0;
  int _homeRefreshToken = 0;
  int _outfitRefreshToken = 0;

  final List<_NavItem> _navItems = const [
    _NavItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'Home'),
    _NavItem(icon: Icons.checkroom_outlined, activeIcon: Icons.checkroom_rounded, label: 'Outfit'),
    _NavItem(icon: Icons.inventory_2_outlined, activeIcon: Icons.inventory_2_rounded, label: 'Wardrobe'),
    _NavItem(icon: Icons.settings_outlined, activeIcon: Icons.settings_rounded, label: 'Settings'),
  ];

  void _onProfileUpdated() {
    setState(() {
      _homeRefreshToken++;
      _outfitRefreshToken++;
    });
  }

  void _onTabSelected(int index) {
    setState(() {
      _currentIndex = index;
      if (index == 0) _homeRefreshToken++;
      if (index == 1) _outfitRefreshToken++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _currentIndex,
        children: [
          HomeScreen(
            user: widget.user,
            onNavigateToTab: _onTabSelected,
            refreshToken: _homeRefreshToken,
          ),
          GenerateOutfitScreen(
            showBackButton: false,
            refreshToken: _outfitRefreshToken,
          ),
          const MyCupboardScreen(showBackButton: false),
          ProfileScreen(
            showBackButton: false,
            onProfileUpdated: _onProfileUpdated,
          ),
        ],
      ),
      bottomNavigationBar: _PremiumNavBar(
        currentIndex: _currentIndex,
        items: _navItems,
        isDark: isDark,
        onTap: _onTabSelected,
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const _NavItem({required this.icon, required this.activeIcon, required this.label});
}

class _PremiumNavBar extends StatelessWidget {
  final int currentIndex;
  final List<_NavItem> items;
  final ValueChanged<int> onTap;
  final bool isDark;

  const _PremiumNavBar({
    required this.currentIndex,
    required this.items,
    required this.onTap,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.surface,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.4 : 0.12),
            blurRadius: 32,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.border,
          width: 1,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(items.length, (i) {
          final selected = currentIndex == i;
          return GestureDetector(
            onTap: () => onTap(i),
            behavior: HitTestBehavior.opaque,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              padding: EdgeInsets.symmetric(
                horizontal: selected ? 16 : 10,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                gradient: selected ? AppColors.primaryGradient : null,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Icon(
                    selected ? items[i].activeIcon : items[i].icon,
                    size: 22,
                    color: selected
                        ? Colors.white
                        : (isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
                  ),
                  if (selected) ...[
                    const SizedBox(width: 6),
                    Text(
                      items[i].label,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
