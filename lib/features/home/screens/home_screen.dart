// features/home/screens/home_screen.dart
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../my_cupboard/screens/my_cupboard_screen.dart';
import '../../outfit/screens/generate_outfit.dart';
import '../../profile/screens/profile_screen.dart';
import '../../profile/services/profile_service.dart';
import '../../profile/models/profile_model.dart';
import '../../shops/screens/nearest_shops_screen.dart';
import '../widgets/post_carousel.dart';
import '../widgets/weather_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/models/local_user.dart';

class HomeScreen extends StatefulWidget {
  final LocalUser user;
  const HomeScreen({super.key, required this.user});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  int _currentIndex = 0;

  ProfileModel? _profile;
  bool _profileLoading = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() => _profileLoading = true);
    try {
      final profile = await ProfileService().getCurrentUserProfile();
      setState(() {
        _profile = profile;
        _profileLoading = false;
      });
      debugPrint('📊 Profile loaded - isComplete: ${profile?.isComplete ?? false}');
      debugPrint('📊 Profile details - skinColor: ${profile?.skinColor}, profession: ${profile?.profession}, preferredColors count: ${profile?.preferredColors.length}, profileImagePath: ${profile?.profileImagePath != null ? "exists" : "null"}');
    } catch (e) {
      debugPrint('❌ Error loading profile: $e');
      setState(() => _profileLoading = false);
    }
  }

  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnim;

  final List<_NavItem> _navItems = const [
    _NavItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'Home'),
    _NavItem(icon: Icons.checkroom_outlined, activeIcon: Icons.checkroom_rounded, label: 'Outfit'),
    _NavItem(icon: Icons.inventory_2_outlined, activeIcon: Icons.inventory_2_rounded, label: 'Wardrobe'),
    _NavItem(icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: 'Profile'),
  ];

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);
    _fadeController.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeShowProfileDialog(context);
    });
  }

  Future<void> _maybeShowProfileDialog(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    final profileDialogKey = 'profile_setup_dialog_shown_${widget.user.uid}';
    final newSignupKey = 'new_signup_${widget.user.uid}';

    // Check if this is a new signup for THIS user
    final isNewSignup = prefs.getBool(newSignupKey) ?? false;

    // For new users, ALWAYS reset the dialog shown flag to ensure it shows
    if (isNewSignup) {
      // Force delete any existing dialog shown flag for this user
      await prefs.remove(profileDialogKey);
      debugPrint('🔔 Forced reset of dialog flag for new user: ${widget.user.email}');
    }

    // Now check if dialog has been shown (should be false for new users)
    final alreadyShown = prefs.getBool(profileDialogKey) ?? false;

    debugPrint('🔔 Profile dialog check - User: ${widget.user.email} (UID: ${widget.user.uid})');
    debugPrint('🔔 Dialog key: $profileDialogKey');
    debugPrint('🔔 New signup key: $newSignupKey');
    debugPrint('🔔 Already shown: $alreadyShown');
    debugPrint('🔔 Is new signup: $isNewSignup');

    // Only show dialog if:
    // 1. It hasn't been shown before for THIS user AND
    // 2. This is a new signup (flag is true)
    if (!alreadyShown && isNewSignup) {
      // Wait a bit for the UI to settle
      await Future.delayed(const Duration(milliseconds: 800));

      debugPrint('🔔 Showing profile setup dialog for new user: ${widget.user.email}');

      if (!mounted) return;

      final result = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => _ProfileSetupDialog(
          onSetUp: () => Navigator.of(ctx).pop(true),
          onLater: () => Navigator.of(ctx).pop(false),
        ),
      );

      // If user chose to set up now, navigate to profile screen
      if (result == true && mounted) {
        final profileUpdated = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ProfileScreen())
        );

        // Refresh profile after returning from profile screen
        if (profileUpdated == true || profileUpdated == null) {
          await _loadProfile();
        }
      }

      // Mark dialog as shown for THIS user
      await prefs.setBool(profileDialogKey, true);
      debugPrint('🔔 Marked profile dialog as shown for user: ${widget.user.email}');

      // Also clear the new signup flag so it doesn't trigger again
      await prefs.remove(newSignupKey);
      debugPrint('🔔 Cleared new signup flag for user: ${widget.user.email}');
    } else {
      debugPrint('🔔 Skipping profile dialog - conditions not met');
      if (!isNewSignup) {
        debugPrint('🔔 Reason: Not a new signup (flag is false or missing)');
      }
      if (alreadyShown) {
        debugPrint('🔔 Reason: Dialog already shown for this user');
      }
    }
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  void _navigateToScreen(int index) {
    if (index == 0) return;
    Widget screen;
    switch (index) {
      case 1: screen = const GenerateOutfitScreen(); break;
      case 2: screen = const MyCupboardScreen(); break;
      case 3: screen = const ProfileScreen(); break;
      default: return;
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen))
        .then((_) {
      setState(() => _currentIndex = 0);
      // Refresh profile when returning from ProfileScreen
      if (index == 3) {
        _loadProfile();
      }
    });
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'morning';
    if (h < 17) return 'afternoon';
    return 'evening';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.background,
      extendBody: true,
      bottomNavigationBar: _PremiumNavBar(
        currentIndex: _currentIndex,
        items: _navItems,
        isDark: isDark,
        onTap: (index) {
          setState(() => _currentIndex = index);
          _navigateToScreen(index);
        },
      ),
      body: SafeArea(
        bottom: false,
        child: FadeTransition(
          opacity: _fadeAnim,
          child: CustomScrollView(
            slivers: [
              // ── SliverAppBar ─────────────────────────────────────────────
              SliverAppBar(
                backgroundColor: isDark ? AppColors.darkBackground : AppColors.background,
                elevation: 0,
                pinned: false,
                floating: true,
                snap: true,
                toolbarHeight: 80,
                flexibleSpace: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Brand logo mark
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGradient,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: AppColors.buttonShadow,
                        ),
                        child: const Icon(
                          Icons.auto_awesome_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),

                      // Greeting + brand name
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Good ${_greeting()} 👋',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              'SmartStylist',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Body ─────────────────────────────────────────────────────
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // Profile Reminder Banner (only if profile is incomplete)
                    // AND profile has been loaded (not loading)
                    // AND profile exists
                    if (!_profileLoading && _profile != null) ...[
                      if (!_profile!.isComplete)
                        _ProfileReminderBanner(
                          isDark: isDark,
                          onTap: () async {
                            final profileUpdated = await Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const ProfileScreen())
                            );
                            // Refresh profile after returning from profile screen
                            if (profileUpdated == true || profileUpdated == null) {
                              await _loadProfile();
                            }
                          },
                        )
                      else
                      // Optional: Add a debug widget to confirm when profile is complete
                        const SizedBox.shrink(),
                      const SizedBox(height: 16),
                    ],

                    // Weather
                    const WeatherWidget(),
                    const SizedBox(height: 20),

                    // Post Carousel
                    const PostCarousel(),
                    const SizedBox(height: 24),

                    // Quick Access header
                    Text(
                      'Quick Access',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Feature Grid
                    GridView.count(
                      crossAxisCount: 2,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      childAspectRatio: 1.05,
                      children: [
                        _FeatureCard(
                          title: 'Generate Outfit',
                          subtitle: 'AI-powered styling',
                          icon: Icons.checkroom_rounded,
                          gradient: AppColors.primaryGradient,
                          isDark: isDark,
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const GenerateOutfitScreen())),
                        ),
                        _FeatureCard(
                          title: 'My Wardrobe',
                          subtitle: 'Browse wardrobe',
                          icon: Icons.inventory_2_rounded,
                          gradient: const LinearGradient(
                            colors: [Color(0xFF3DA3A0), Color(0xFF2E7D7A)],
                          ),
                          isDark: isDark,
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const MyCupboardScreen())),
                        ),
                        _FeatureCard(
                          title: 'Nearby Shops',
                          subtitle: 'Find stores near you',
                          icon: Icons.store_rounded,
                          gradient: LinearGradient(
                            colors: [Color(0xFF3DA3A0), Color(0xFF2E7D7A)],
                          ),
                          isDark: isDark,
                          onTap: () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => const NearestShopsScreen())),
                        ),
                        _FeatureCard(
                          title: 'Profile',
                          subtitle: 'Manage your style',
                          icon: Icons.person_rounded,
                          gradient: LinearGradient(
                            colors: [AppColors.primaryDark, AppColors.primary],
                          ),
                          isDark: isDark,
                          onTap: () async {
                            final profileUpdated = await Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const ProfileScreen())
                            );
                            if (profileUpdated == true || profileUpdated == null) {
                              await _loadProfile();
                            }
                          },
                        ),
                      ],
                    ),

                    const SizedBox(height: 120),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Premium Nav Bar ────────────────────────────────────────────────────────────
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

// ── Feature Card ───────────────────────────────────────────────────────────────
class _FeatureCard extends StatefulWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final LinearGradient gradient;
  final VoidCallback onTap;
  final bool isDark;

  const _FeatureCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradient,
    required this.onTap,
    required this.isDark,
  });

  @override
  State<_FeatureCard> createState() => _FeatureCardState();
}

class _FeatureCardState extends State<_FeatureCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      reverseDuration: const Duration(milliseconds: 200),
    );
    _scale = Tween<double>(begin: 1, end: 0.96)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _ctrl.forward(),
      onTapUp: (_) { _ctrl.reverse(); widget.onTap(); },
      onTapCancel: () => _ctrl.reverse(),
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          decoration: BoxDecoration(
            gradient: widget.gradient,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: widget.gradient.colors.first.withOpacity(0.35),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(widget.icon, color: Colors.white, size: 24),
              ),
              const Spacer(),
              Text(
                widget.title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: -0.1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                widget.subtitle,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  color: Colors.white.withOpacity(0.8),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Profile Reminder Banner ────────────────────────────────────────────────────
class _ProfileReminderBanner extends StatelessWidget {
  final bool isDark;
  final VoidCallback onTap;

  const _ProfileReminderBanner({required this.isDark, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.gold.withOpacity(0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.gold.withOpacity(0.4), width: 1),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.gold.withOpacity(0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.info_outline_rounded, color: AppColors.gold, size: 20),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Complete your profile for better outfit recommendations',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.gold,
                ),
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.gold),
          ],
        ),
      ),
    );
  }
}

// ── Profile Setup Dialog (Matching your UI design) ────────────────────────────
class _ProfileSetupDialog extends StatelessWidget {
  final VoidCallback onSetUp;
  final VoidCallback onLater;

  const _ProfileSetupDialog({
    required this.onSetUp,
    required this.onLater,
  });

  String _getGreeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'morning';
    if (h < 17) return 'afternoon';
    return 'evening';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.8, end: 1.0),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        builder: (context, scale, child) {
          return Transform.scale(
            scale: scale,
            child: child,
          );
        },
        child: Container(
          width: screenWidth * 0.85,
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : AppColors.surface,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Header Section with Gradient ──────────────────────────────
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(28),
                    topRight: Radius.circular(28),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Greeting and brand
                    Text(
                      'Good ${_getGreeting()}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'SmartStylist',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Set up your profile for better',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.white70,
                      ),
                    ),
                    const Text(
                      'install & recommendations',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),

              // ── Weather Preview Card ──────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isDark
                          ? [const Color(0xFF1E2A3A), const Color(0xFF15202B)]
                          : [const Color(0xFFF5F5F5), const Color(0xFFEEEEEE)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark ? AppColors.darkBorder : AppColors.border,
                      width: 0.5,
                    ),
                  ),
                  child: Row(
                    children: [
                      // Weather icon placeholder
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.wb_sunny_rounded,
                          color: AppColors.primary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Location and temperature
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hapulale',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '24°C • Overcast Clouds',
                              style: TextStyle(
                                fontSize: 11,
                                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                              ),
                            ),
                            Text(
                              'Feels like 24°C',
                              style: TextStyle(
                                fontSize: 10,
                                color: isDark ? AppColors.darkTextSecondary : AppColors.textHint,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Main Content ──────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                child: Column(
                  children: [
                    const Text(
                      'Set Up Your Profile',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'For the best experience, please complete your profile setup. This helps us personalize your outfit recommendations!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // ── Buttons ─────────────────────────────────────────────
                    Row(
                      children: [
                        // Later button
                        Expanded(
                          child: GestureDetector(
                            onTap: onLater,
                            child: Container(
                              height: 48,
                              decoration: BoxDecoration(
                                color: isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isDark ? AppColors.darkBorder : AppColors.border,
                                  width: 1,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  'Later',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Set Up Now button
                        Expanded(
                          child: GestureDetector(
                            onTap: onSetUp,
                            child: Container(
                              height: 48,
                              decoration: BoxDecoration(
                                gradient: AppColors.primaryGradient,
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: AppColors.buttonShadow,
                              ),
                              child: const Center(
                                child: Text(
                                  'Set Up Now',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // ── Footer Tagline ──────────────────────────────────────
                    Column(
                      children: [
                        Text(
                          'dress right',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          "we'll help you pick the perfect match!",
                          style: TextStyle(
                            fontSize: 10,
                            color: isDark ? AppColors.darkTextSecondary : AppColors.textHint,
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
    );
  }
}