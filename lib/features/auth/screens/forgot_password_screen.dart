// features/auth/screens/forgot_password_screen.dart
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_textfield.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../services/auth_service.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen>
    with SingleTickerProviderStateMixin {
  final emailController = TextEditingController();
  final newPasswordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final AuthService _authService = AuthService();

  bool _isLoading = false;

  bool _emailTouched = false;
  bool _newPasswordTouched = false;
  bool _confirmPasswordTouched = false;

  String? _emailError;
  String? _newPasswordError;
  String? _confirmPasswordError;

  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnimation =
        CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.05),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _fadeController, curve: Curves.easeOut));
    _fadeController.forward();
  }

  @override
  void dispose() {
    emailController.dispose();
    newPasswordController.dispose();
    confirmPasswordController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  void _validateEmail() {
    if (!_emailTouched) return;
    final email = emailController.text.trim();
    setState(() {
      if (email.isEmpty) {
        _emailError = 'Email is required';
      } else if (!email.contains('@') || !email.contains('.')) {
        _emailError = 'Enter a valid email address';
      } else {
        _emailError = null;
      }
    });
  }

  void _validateNewPassword() {
    if (!_newPasswordTouched) return;
    final password = newPasswordController.text;
    setState(() {
      if (password.isEmpty) {
        _newPasswordError = 'Password is required';
      } else if (password.length < 6) {
        _newPasswordError = 'Password must be at least 6 characters';
      } else {
        _newPasswordError = null;
      }
    });
  }

  void _validateConfirmPassword() {
    if (!_confirmPasswordTouched) return;
    setState(() {
      if (confirmPasswordController.text.isEmpty) {
        _confirmPasswordError = 'Please confirm your password';
      } else if (newPasswordController.text != confirmPasswordController.text) {
        _confirmPasswordError = 'Passwords do not match';
      } else {
        _confirmPasswordError = null;
      }
    });
  }

  Future<void> _resetPassword() async {
    setState(() {
      _emailTouched = true;
      _newPasswordTouched = true;
      _confirmPasswordTouched = true;
      _validateEmail();
      _validateNewPassword();
      _validateConfirmPassword();
    });

    if (_emailError != null ||
        _newPasswordError != null ||
        _confirmPasswordError != null) {
      await AppDialog.show(
        context,
        message: 'Please fix the errors above before continuing.',
        isError: true,
        title: 'Check your input',
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _authService.resetPassword(
        email: emailController.text.trim(),
        newPassword: newPasswordController.text,
      );

      if (!mounted) return;

      await AppDialog.show(
        context,
        message: 'Your password has been reset. You can now sign in.',
        isError: false,
        title: 'Password reset',
      );

      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        await AppDialog.show(
          context,
          message: e.toString().replaceAll('Exception: ', ''),
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.background,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 24),

                  // ── Back Button ────────────────────────────────────────────
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkSurfaceVariant
                            : AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.arrow_back_rounded,
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textPrimary,
                        size: 20,
                      ),
                    ),
                    style: IconButton.styleFrom(padding: EdgeInsets.zero),
                  ),

                  const SizedBox(height: 28),

                  // ── Header ─────────────────────────────────────────────────
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: AppColors.buttonShadow,
                    ),
                    child: const Icon(
                      Icons.lock_reset_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Reset password',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Enter your email and a new password to regain access.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                      height: 1.6,
                    ),
                  ),

                  const SizedBox(height: 32),

                  // ── Form Card ──────────────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color:
                      isDark ? AppColors.darkSurface : AppColors.surface,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: isDark ? [] : AppColors.cardShadow,
                      border: Border.all(
                        color: isDark ? AppColors.darkBorder : AppColors.border,
                        width: 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        CustomTextField(
                          hint: 'you@example.com',
                          label: 'Email Address',
                          controller: emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          prefixIcon: const Icon(Icons.mail_outline_rounded),
                          errorText: _emailTouched ? _emailError : null,
                          onChanged: (_) {
                            if (!_emailTouched) {
                              setState(() => _emailTouched = true);
                            } else {
                              _validateEmail();
                            }
                          },
                        ),

                        const SizedBox(height: 20),

                        CustomTextField(
                          hint: '••••••••',
                          label: 'New Password',
                          controller: newPasswordController,
                          isPassword: true,
                          textInputAction: TextInputAction.next,
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          errorText: _newPasswordTouched ? _newPasswordError : null,
                          onChanged: (_) {
                            if (!_newPasswordTouched) {
                              setState(() => _newPasswordTouched = true);
                            } else {
                              _validateNewPassword();
                            }
                            if (_confirmPasswordTouched) {
                              _validateConfirmPassword();
                            }
                          },
                        ),

                        const SizedBox(height: 20),

                        CustomTextField(
                          hint: '••••••••',
                          label: 'Confirm New Password',
                          controller: confirmPasswordController,
                          isPassword: true,
                          textInputAction: TextInputAction.done,
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          errorText: _confirmPasswordTouched
                              ? _confirmPasswordError
                              : null,
                          onChanged: (_) {
                            if (!_confirmPasswordTouched) {
                              setState(() => _confirmPasswordTouched = true);
                            }
                            _validateConfirmPassword();
                          },
                        ),

                        const SizedBox(height: 28),

                        CustomButton(
                          text: 'Reset Password',
                          onPressed: _isLoading ? null : _resetPassword,
                          isLoading: _isLoading,
                          trailingIcon:
                          const Icon(Icons.arrow_forward_rounded),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ── Footer Link ────────────────────────────────────────────
                  Center(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        'Back to Sign In',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}