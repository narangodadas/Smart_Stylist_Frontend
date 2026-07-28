import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/models/local_user.dart';
import '../../features/home/screens/main_shell_screen.dart';
import 'onboarding_screens.dart';

class OnboardingGate extends StatefulWidget {
  final LocalUser user;
  final bool isNewSignup; // Add this parameter to track if this is a fresh signup
  const OnboardingGate({super.key, required this.user, this.isNewSignup = false});

  @override
  State<OnboardingGate> createState() => _OnboardingGateState();
}

class _OnboardingGateState extends State<OnboardingGate> {
  bool _loading = true;
  bool _showOnboarding = false;

  @override
  void initState() {
    super.initState();
    _checkOnboarding();
  }

  Future<void> _checkOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    // Use user's unique uid to track onboarding per user
    final onboardingKey = 'onboarding_complete_${widget.user.uid}';
    final seen = prefs.getBool(onboardingKey) ?? false;

    debugPrint('🔍 Checking onboarding for user: ${widget.user.email} (UID: ${widget.user.uid})');
    debugPrint('🔍 Onboarding key: $onboardingKey');
    debugPrint('🔍 Has seen onboarding: $seen');
    debugPrint('🔍 Is new signup: ${widget.isNewSignup}');

    setState(() {
      _showOnboarding = !seen;
      _loading = false;
    });

    debugPrint('🔍 Will show onboarding: $_showOnboarding');
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_showOnboarding) {
      debugPrint('📱 Showing onboarding screens for user: ${widget.user.email}');
      return OnboardingScreens(
        onFinish: () async {
          debugPrint('✅ Onboarding completed for user: ${widget.user.email}');
          final prefs = await SharedPreferences.getInstance();
          final onboardingKey = 'onboarding_complete_${widget.user.uid}';
          await prefs.setBool(onboardingKey, true);

          // Only set the profile dialog flag for new signups
          if (widget.isNewSignup) {
            final profileDialogKey = 'profile_setup_dialog_shown_${widget.user.uid}';
            await prefs.setBool(profileDialogKey, false); // false = not shown yet
            debugPrint('✅ New signup - profile dialog will show after onboarding');
          } else {
            // For existing users, mark dialog as already shown to prevent it
            final profileDialogKey = 'profile_setup_dialog_shown_${widget.user.uid}';
            if (!prefs.containsKey(profileDialogKey)) {
              await prefs.setBool(profileDialogKey, true);
            }
            debugPrint('✅ Existing user - profile dialog will NOT show');
          }

          debugPrint('✅ Saved onboarding completion for key: $onboardingKey');
          if (mounted) {
            setState(() => _showOnboarding = false);
          }
        },
      );
    }
    debugPrint('🏠 Navigating to MainShellScreen for user: ${widget.user.email}');
    return MainShellScreen(user: widget.user);
  }
}