// features/auth/screens/signup_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_textfield.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../main.dart';
import '../../onboarding/onboarding_gate.dart';
import '../services/auth_service.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();

  final fullNameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final ageController = TextEditingController();

  String _gender = 'Male';
  bool _isLoading = false;

  bool _fullNameTouched = false;
  bool _emailTouched = false;
  bool _passwordTouched = false;
  bool _ageTouched = false;

  String? _fullNameError;
  String? _emailError;
  String? _passwordError;
  String? _ageError;

  final AuthService _authService = AuthService();

  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnimation =
        CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _fadeController, curve: Curves.easeOut));
    _fadeController.forward();

    fullNameController.addListener(_validateFullName);
    emailController.addListener(_validateEmail);
    passwordController.addListener(_validatePassword);
    ageController.addListener(_validateAge);
  }

  @override
  void dispose() {
    fullNameController.removeListener(_validateFullName);
    emailController.removeListener(_validateEmail);
    passwordController.removeListener(_validatePassword);
    ageController.removeListener(_validateAge);
    fullNameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    ageController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  void _validateFullName() {
    if (!_fullNameTouched) return;
    final name = fullNameController.text.trim();
    setState(() {
      if (name.isEmpty) {
        _fullNameError = 'Full name is required';
      } else if (name.length < 2) {
        _fullNameError = 'Name must be at least 2 characters';
      } else {
        _fullNameError = null;
      }
    });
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

  void _validatePassword() {
    if (!_passwordTouched) return;
    final password = passwordController.text;
    setState(() {
      if (password.isEmpty) {
        _passwordError = 'Password is required';
      } else if (password.length < 6) {
        _passwordError = 'Password must be at least 6 characters';
      } else {
        _passwordError = null;
      }
    });
  }

  void _validateAge() {
    if (!_ageTouched) return;
    final ageText = ageController.text.trim();
    final age = int.tryParse(ageText);
    setState(() {
      if (ageText.isEmpty) {
        _ageError = 'Age is required';
      } else if (age == null || age <= 0) {
        _ageError = 'Enter a valid age';
      } else if (age > 120) {
        _ageError = 'Please enter a valid age (1–120)';
      } else {
        _ageError = null;
      }
    });
  }

  bool _validateAll() {
    setState(() {
      _fullNameTouched = true;
      _emailTouched = true;
      _passwordTouched = true;
      _ageTouched = true;
      _validateFullName();
      _validateEmail();
      _validatePassword();
      _validateAge();
    });
    return _fullNameError == null &&
        _emailError == null &&
        _passwordError == null &&
        _ageError == null;
  }

  Future<void> _signUp() async {
    if (!_validateAll()) {
      await AppDialog.show(
        context,
        message: 'Please review and fix the errors above.',
        isError: true,
        title: 'Check your input',
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final user = await _authService.signUp(
        fullName: fullNameController.text.trim(),
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
        gender: _gender,
        age: ageController.text.trim(),
      );

      if (!mounted) return;

      await AppDialog.show(
        context,
        message: 'Your account has been created. Welcome aboard!',
        isError: false,
        title: 'Account created',
      );

      await Future.delayed(const Duration(milliseconds: 300));

      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => OnboardingGate(user: user)),
              (route) => false,
        );
      }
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
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 24),

                    // ── Back Button ──────────────────────────────────────────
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

                    const SizedBox(height: 24),

                    // ── Header ───────────────────────────────────────────────
                    Text(
                      'Create account',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Fill in the details below to get started',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                      ),
                    ),

                    const SizedBox(height: 32),

                    // ── Form Card ────────────────────────────────────────────
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkSurface : AppColors.surface,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: isDark ? [] : AppColors.cardShadow,
                        border: Border.all(
                          color: isDark ? AppColors.darkBorder : AppColors.border,
                          width: 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Full Name
                          CustomTextField(
                            hint: 'Jane Doe',
                            label: 'Full Name',
                            controller: fullNameController,
                            textInputAction: TextInputAction.next,
                            prefixIcon:
                            const Icon(Icons.person_outline_rounded),
                            errorText:
                            _fullNameTouched ? _fullNameError : null,
                            onChanged: (_) {
                              if (!_fullNameTouched)
                                setState(() => _fullNameTouched = true);
                            },
                          ),

                          const SizedBox(height: 20),

                          // Gender Selector
                          _GenderSelector(
                            selected: _gender,
                            onChanged: (v) => setState(() => _gender = v),
                            isDark: isDark,
                          ),

                          const SizedBox(height: 20),

                          // Age
                          CustomTextField(
                            hint: '25',
                            label: 'Age',
                            controller: ageController,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.next,
                            prefixIcon: const Icon(Icons.cake_outlined),
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly
                            ],
                            errorText: _ageTouched ? _ageError : null,
                            onChanged: (_) {
                              if (!_ageTouched)
                                setState(() => _ageTouched = true);
                            },
                          ),

                          const SizedBox(height: 20),

                          // Email
                          CustomTextField(
                            hint: 'you@example.com',
                            label: 'Email Address',
                            controller: emailController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            prefixIcon: const Icon(Icons.mail_outline_rounded),
                            errorText: _emailTouched ? _emailError : null,
                            onChanged: (_) {
                              if (!_emailTouched)
                                setState(() => _emailTouched = true);
                            },
                          ),

                          const SizedBox(height: 20),

                          // Password
                          CustomTextField(
                            hint: '••••••••',
                            label: 'Password',
                            controller: passwordController,
                            isPassword: true,
                            textInputAction: TextInputAction.done,
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            errorText: _passwordTouched ? _passwordError : null,
                            onChanged: (_) {
                              if (!_passwordTouched)
                                setState(() => _passwordTouched = true);
                            },
                          ),

                          const SizedBox(height: 28),

                          CustomButton(
                            text: 'Create Account',
                            onPressed: _isLoading ? null : _signUp,
                            isLoading: _isLoading,
                            trailingIcon:
                            const Icon(Icons.arrow_forward_rounded),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 28),

                    // ── Footer ───────────────────────────────────────────────
                    Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Already have an account? ',
                            style: TextStyle(
                              fontSize: 14,
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.textSecondary,
                            ),
                          ),
                          GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: Text(
                              'Sign in',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Gender Selector Component ──────────────────────────────────────────────────
class _GenderSelector extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onChanged;
  final bool isDark;

  const _GenderSelector({
    required this.selected,
    required this.onChanged,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Gender',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: ['Male', 'Female', 'Other'].map((g) {
            final isSelected = selected == g;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                    right: g != 'Other' ? 8 : 0),
                child: GestureDetector(
                  onTap: () => onChanged(g),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: 52,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primary
                          : (isDark
                          ? AppColors.darkSurface
                          : AppColors.surface),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primary
                            : (isDark
                            ? AppColors.darkBorder
                            : AppColors.border),
                        width: isSelected ? 2 : 1.5,
                      ),
                      boxShadow: isSelected ? AppColors.buttonShadow : [],
                    ),
                    child: Center(
                      child: Text(
                        g,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? Colors.white
                              : (isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.textSecondary),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}