// features/profile/screens/profile_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/app_dialog.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../services/profile_service.dart';
import '../models/profile_model.dart';
import '../../auth/screens/login_screen.dart';

class ProfileScreen extends StatefulWidget {
  final bool showBackButton;
  final VoidCallback? onProfileUpdated;

  const ProfileScreen({
    super.key,
    this.showBackButton = true,
    this.onProfileUpdated,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  final ProfileService _profileService = ProfileService();
  final ImagePicker _imagePicker = ImagePicker();

  ProfileModel? _profile;
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isDetectingSkinColor = false;

  late TextEditingController _nameController;
  late TextEditingController _ageController;
  late TextEditingController _professionController;

  String _selectedGender = 'Male';
  String? _selectedSkinColor;
  List<PreferredColor> _preferredColors = [];

  final List<String> _genderOptions = ['Male', 'Female', 'Other'];
  final List<String> _skinColorOptions = [
    'Fair', 'Light', 'Medium', 'Olive', 'Tan', 'Brown', 'Dark',
  ];

  // Skin color mapping for visual representation
  final Map<String, Color> _skinColorMap = {
    'Fair': const Color(0xFFFFE0BD),
    'Light': const Color(0xFFF1C27D),
    'Medium': const Color(0xFFE0AC69),
    'Olive': const Color(0xFFC68642),
    'Tan': const Color(0xFFA56B2F),
    'Brown': const Color(0xFF8B5A2B),
    'Dark': const Color(0xFF5D3A1A),
  };

  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim = CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _professionController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() => _isLoading = true);
    try {
      final profile = await _profileService.getCurrentUserProfile();
      if (profile != null) {
        setState(() {
          _profile = profile;
          _nameController = TextEditingController(text: profile.fullName);
          _ageController = TextEditingController(text: profile.age);
          _professionController =
              TextEditingController(text: profile.profession ?? '');
          _selectedGender = profile.gender;
          _selectedSkinColor = profile.skinColor;
          _preferredColors = List.from(profile.preferredColors);
        });
      } else {
        _nameController = TextEditingController();
        _ageController = TextEditingController();
        _professionController = TextEditingController();
      }
      _fadeController.forward();
    } catch (e) {
      _nameController = TextEditingController();
      _ageController = TextEditingController();
      _professionController = TextEditingController();
      _showTopSnack('Error loading profile: $e', isError: true);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // Request camera permission
  Future<bool> _requestCameraPermission() async {
    final status = await Permission.camera.request();
    if (status.isGranted) {
      return true;
    } else if (status.isDenied) {
      _showTopSnack('Camera permission denied', isError: true);
      return false;
    } else if (status.isPermanentlyDenied) {
      _showPermissionDialog();
      return false;
    }
    return false;
  }

  // Request gallery/storage permission with rationale dialog
  Future<bool> _requestGalleryPermission() async {
    if (Theme.of(context).platform == TargetPlatform.iOS) {
      return _requestPhotosPermission(Permission.photos);
    }
    return _requestPhotosPermission(Permission.photos, androidFallback: Permission.storage);
  }

  Future<bool> _requestPhotosPermission(
    Permission permission, {
    Permission? androidFallback,
  }) async {
    var status = await permission.status;
    if (status.isGranted || status.isLimited) return true;

    if (status.isPermanentlyDenied) {
      _showGalleryPermissionDialog();
      return false;
    }

    final shouldRequest = await _showGalleryPermissionRationale();
    if (!shouldRequest) return false;

    status = await permission.request();
    if (status.isGranted || status.isLimited) return true;

    if (androidFallback != null) {
      final fallbackStatus = await androidFallback.request();
      if (fallbackStatus.isGranted) return true;
      status = fallbackStatus;
    }

    if (status.isPermanentlyDenied) {
      _showGalleryPermissionDialog();
    } else {
      _showTopSnack('Gallery permission denied', isError: true);
    }
    return false;
  }

  Future<bool> _showGalleryPermissionRationale() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Gallery Permission'),
        content: const Text(
          'SmartStylist needs access to your photo gallery so you can choose a profile picture.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Allow'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _showGalleryPermissionDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Permission Required'),
        content: const Text(
          'Gallery permission is required to choose a profile picture. Please enable it from app settings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              openAppSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  // Show permission dialog for permanently denied permissions
  void _showPermissionDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Permission Required'),
        content: const Text(
          'Camera permission is permanently denied. Please enable it from app settings to use the camera feature.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              openAppSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  // Show image picker options (Camera or Gallery)
  Future<void> _showImagePickerOptions() async {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded, color: AppColors.primary),
              title: const Text('Take Photo'),
              onTap: () {
                Navigator.pop(context);
                _pickImageFromCamera();
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded, color: AppColors.primary),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickImageFromGallery();
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  // Pick image from camera
  Future<void> _pickImageFromCamera() async {
    final hasPermission = await _requestCameraPermission();
    if (!hasPermission) return;

    try {
      final pickedFile = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
      );
      if (pickedFile != null && _profile != null) {
        await _processPickedImage(File(pickedFile.path));
      }
    } catch (e) {
      _showTopSnack('Error taking photo: $e', isError: true);
    }
  }

  // Pick image from gallery
  Future<void> _pickImageFromGallery() async {
    final hasPermission = await _requestGalleryPermission();
    if (!hasPermission) {
      _showTopSnack('Gallery permission denied', isError: true);
      return;
    }

    try {
      final pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );
      if (pickedFile != null && _profile != null) {
        await _processPickedImage(File(pickedFile.path));
      }
    } catch (e) {
      _showTopSnack('Error picking image: $e', isError: true);
    }
  }

  // Process the picked image (upload and detect skin color)
  Future<void> _processPickedImage(File imageFile) async {
    setState(() {
      _isDetectingSkinColor = true;
      _isSaving = true;
    });

    try {
      final result = await _profileService.saveProfileImageWithSkinDetection(
        imageFile, _profile!.uid,
      );
      final imagePath = result['imagePath'];
      final detectedSkinColor = result['detectedSkinColor'];

      if (imagePath != null) {
        final updatedProfile = _profile!.copyWith(
          profileImagePath: imagePath,
          skinColor: detectedSkinColor ?? _selectedSkinColor,
        );
        await _profileService.updateProfile(updatedProfile);
        setState(() {
          _profile = updatedProfile;
          if (detectedSkinColor != null && detectedSkinColor.isNotEmpty) {
            _selectedSkinColor = detectedSkinColor;
            _showTopSnack('Skin color detected: $detectedSkinColor');
          } else {
            _showTopSnack('Profile photo updated');
          }
        });
        widget.onProfileUpdated?.call();
      }
    } catch (e) {
      _showTopSnack('Error uploading image: $e', isError: true);
    } finally {
      setState(() {
        _isDetectingSkinColor = false;
        _isSaving = false;
      });
    }
  }

  // Legacy method - kept for compatibility
  Future<void> _pickImage() async {
    await _showImagePickerOptions();
  }

  Future<void> _addColor() async {
    if (_preferredColors.length >= 3) {
      _showTopSnack('Maximum 3 colors allowed');
      return;
    }
    Color selectedColor = Colors.blue;
    await showDialog(
      context: context,
      builder: (_) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Dialog(
          backgroundColor: isDark ? AppColors.darkSurface : AppColors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Pick a Color',
                  style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w700,
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                ColorPicker(
                  pickerColor: selectedColor,
                  onColorChanged: (c) => selectedColor = c,
                  showLabel: true,
                  pickerAreaHeightPercent: 0.6,
                  enableAlpha: false,
                  displayThumbColor: true,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context);
                          _saveColor(selectedColor);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('Add',
                            style: TextStyle(color: Colors.white)),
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
  }

  void _saveColor(Color color) {
    final colorName = _getColorName(color);
    final hexCode =
        '#${color.value.toRadixString(16).substring(2).padLeft(6, '0')}';
    setState(() {
      _preferredColors.add(PreferredColor(
          name: colorName, value: color.value, hexCode: hexCode));
    });
    _showTopSnack('Added $colorName to your colors');
  }

  void _removeColor(PreferredColor color) {
    setState(() => _preferredColors.remove(color));
  }

  String _getColorName(Color color) {
    final hex =
    '#${color.value.toRadixString(16).substring(2).padLeft(6, '0')}'.toUpperCase();
    const colorMap = {
      '#FF0000': 'Red', '#FFA500': 'Orange', '#FFFF00': 'Yellow',
      '#008000': 'Green', '#0000FF': 'Blue', '#800080': 'Purple',
      '#FFC0CB': 'Pink', '#A52A2A': 'Brown', '#000000': 'Black',
      '#FFFFFF': 'White', '#808080': 'Gray', '#00FFFF': 'Cyan',
      '#FFD700': 'Gold', '#C0C0C0': 'Silver',
    };
    return colorMap[hex] ?? 'Custom';
  }

  Future<void> _saveProfile() async {
    if (_profile == null) return;
    setState(() => _isSaving = true);
    try {
      final updatedProfile = _profile!.copyWith(
        fullName: _nameController.text.trim(),
        age: _ageController.text.trim(),
        gender: _selectedGender,
        skinColor: _selectedSkinColor,
        profession: _professionController.text.trim(),
        preferredColors: _preferredColors,
        preferredOutfits: [],
      );
      await _profileService.updateProfile(updatedProfile);
      setState(() => _profile = updatedProfile);
      widget.onProfileUpdated?.call();
      _showTopSnack('Profile updated successfully');
    } catch (e) {
      _showTopSnack('Error updating profile: $e', isError: true);
    } finally {
      setState(() => _isSaving = false);
    }
  }

  Future<void> _logout() async {
    await AppDialog.show(
      context,
      message: 'You will be signed out of your account.',
      isError: false,
      title: 'Sign out?',
      confirmLabel: 'Sign Out',
      onConfirm: () async {
        try {
          await _profileService.logout();
          if (!mounted) return;
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
          );
        } catch (e) {
          _showTopSnack('Error logging out: $e', isError: true);
        }
      },
    );
  }

// Updated snackbar to show at TOP of screen
  void _showTopSnack(String msg, {bool isError = false}) {
    AppSnackbar.show(context, msg, isError: isError, atTop: true);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: isDark ? AppColors.darkBackground : AppColors.background,
        body: const Center(
          child: CircularProgressIndicator(
              color: AppColors.primary, strokeWidth: 2.5),
        ),
      );
    }

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.background,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.darkBackground : AppColors.background,
        elevation: 0,
        leading: widget.showBackButton
            ? IconButton(
          icon: Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.arrow_back_rounded,
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                size: 18),
          ),
          onPressed: () => Navigator.pop(context),
          style: IconButton.styleFrom(padding: EdgeInsets.zero),
        )
            : null,
        title: Text(
          'Settings',
          style: TextStyle(
            fontSize: 20, fontWeight: FontWeight.w700,
            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        actions: [
          IconButton(
            icon: Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: AppColors.error.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.logout_rounded,
                  color: AppColors.error, size: 18),
            ),
            onPressed: _logout,
            style: IconButton.styleFrom(padding: EdgeInsets.zero),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: FadeTransition(
        opacity: _fadeAnim,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              const SizedBox(height: 12),

              // ── Profile Avatar ──────────────────────────────────────
              GestureDetector(
                onTap: _showImagePickerOptions,
                child: Stack(
                  children: [
                    Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: AppColors.primaryGradient,
                        boxShadow: AppColors.buttonShadow,
                      ),
                      padding: const EdgeInsets.all(3),
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isDark
                              ? AppColors.darkSurface
                              : AppColors.surface,
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: _isDetectingSkinColor
                            ? const Center(
                            child: CircularProgressIndicator(
                                color: AppColors.primary, strokeWidth: 2))
                            : (_profile?.profileImagePath != null &&
                            File(_profile!.profileImagePath!)
                                .existsSync()
                            ? Image.file(
                          File(_profile!.profileImagePath!),
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.person_rounded,
                            size: 48,
                            color: AppColors.textHint,
                          ),
                        )
                            : const Icon(
                          Icons.person_rounded,
                          size: 48,
                          color: AppColors.textHint,
                        )),
                      ),
                    ),
                    Positioned(
                      bottom: 2,
                      right: 2,
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGradient,
                          shape: BoxShape.circle,
                          boxShadow: AppColors.subtleShadow,
                        ),
                        child: const Icon(Icons.camera_alt_rounded,
                            size: 14, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),
              Text(
                'Tap to update your photo',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Upload a clear full-body photo for better recommendations',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textHint,
                  height: 1.4,
                ),
              ),

              const SizedBox(height: 28),

              // ── Form Card ────────────────────────────────────────────
              _ProfileCard(
                isDark: isDark,
                title: 'Personal Info',
                icon: Icons.person_outline_rounded,
                children: [
                  _ProfileField(
                    label: 'Full Name',
                    icon: Icons.person_outline_rounded,
                    controller: _nameController,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 14),
                  _ProfileField(
                    label: 'Age',
                    icon: Icons.cake_outlined,
                    controller: _ageController,
                    keyboardType: TextInputType.number,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 14),
                  _ProfileDropdown(
                    label: 'Gender',
                    icon: Icons.people_outline_rounded,
                    value: _selectedGender,
                    items: _genderOptions,
                    isDark: isDark,
                    onChanged: (v) => setState(() => _selectedGender = v!),
                  ),
                  const SizedBox(height: 14),
                  _ProfileField(
                    label: 'Email Address',
                    icon: Icons.mail_outline_rounded,
                    controller:
                    TextEditingController(text: _profile?.email ?? ''),
                    readOnly: true,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 14),
                  // Updated Skin Color Selector with visual examples
                  _SkinColorSelector(
                    label: 'Skin Color',
                    icon: Icons.face_outlined,
                    selectedValue: _selectedSkinColor,
                    options: _skinColorOptions,
                    colorMap: _skinColorMap,
                    isDark: isDark,
                    isDetecting: _isDetectingSkinColor,
                    onChanged: (value) => setState(() => _selectedSkinColor = value),
                  ),
                  const SizedBox(height: 14),
                  _ProfileField(
                    label: 'Profession',
                    icon: Icons.work_outline_rounded,
                    controller: _professionController,
                    isDark: isDark,
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // ── Preferred Colors Card ─────────────────────────────────
              _ProfileCard(
                isDark: isDark,
                title: 'Preferred Colors',
                icon: Icons.palette_outlined,
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primarySurface,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${_preferredColors.length}/3',
                    style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                children: [
                  Text(
                    'Select up to 3 colors that best represent your style',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (_preferredColors.isNotEmpty) ...[
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: _preferredColors.map((pc) {
                        return GestureDetector(
                          onTap: () => _removeColor(pc),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkSurfaceVariant
                                  : AppColors.surfaceVariant,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: isDark
                                    ? AppColors.darkBorder
                                    : AppColors.border,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 22,
                                  height: 22,
                                  decoration: BoxDecoration(
                                    color: pc.color,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: AppColors.border, width: 1),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  pc.name,
                                  style: TextStyle(
                                    fontSize: 13, fontWeight: FontWeight.w500,
                                    color: isDark
                                        ? AppColors.darkTextPrimary
                                        : AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Icon(Icons.close_rounded,
                                    size: 14,
                                    color: isDark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.textSecondary),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Column(
                        children: [
                          Icon(Icons.color_lens_outlined,
                              size: 40,
                              color: isDark
                                  ? AppColors.darkBorder
                                  : AppColors.border),
                          const SizedBox(height: 8),
                          Text(
                            'No colors selected yet',
                            style: TextStyle(
                              fontSize: 13,
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (_preferredColors.length < 3)
                    GestureDetector(
                      onTap: _addColor,
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: AppColors.primary.withOpacity(0.4),
                            width: 1.5,
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.add_circle_outline_rounded,
                                size: 18, color: AppColors.primary),
                            SizedBox(width: 8),
                            Text(
                              'Add Color',
                              style: TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 28),

              CustomButton(
                text: 'Save Changes',
                onPressed: _isSaving ? null : _saveProfile,
                isLoading: _isSaving,
              ),

              SizedBox(height: widget.showBackButton ? 40 : 120),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Profile Card ───────────────────────────────────────────────────────────────
class _ProfileCard extends StatelessWidget {
  final bool isDark;
  final String title;
  final IconData icon;
  final Widget? trailing;
  final List<Widget> children;

  const _ProfileCard({
    required this.isDark,
    required this.title,
    required this.icon,
    required this.children,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.border,
          width: 1,
        ),
        boxShadow: isDark ? [] : AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700,
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  ),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }
}

// ── Profile Field ──────────────────────────────────────────────────────────────
class _ProfileField extends StatelessWidget {
  final String label;
  final IconData icon;
  final TextEditingController controller;
  final TextInputType keyboardType;
  final bool readOnly;
  final bool isDark;

  const _ProfileField({
    required this.label,
    required this.icon,
    required this.controller,
    this.keyboardType = TextInputType.text,
    this.readOnly = false,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12, fontWeight: FontWeight.w600,
            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: readOnly
                ? (isDark
                ? AppColors.darkSurfaceVariant
                : AppColors.surfaceVariant)
                : (isDark ? AppColors.darkSurface : AppColors.surface),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.border,
              width: 1.5,
            ),
          ),
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            readOnly: readOnly,
            style: TextStyle(
              fontSize: 14, fontWeight: FontWeight.w500,
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
            decoration: InputDecoration(
              border: InputBorder.none,
              contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              prefixIcon: Icon(icon,
                  size: 18,
                  color: readOnly ? AppColors.textHint : AppColors.primary),
              prefixIconConstraints: const BoxConstraints(minWidth: 44),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Skin Color Selector with Visual Examples ───────────────────────────────────
class _SkinColorSelector extends StatelessWidget {
  final String label;
  final IconData icon;
  final String? selectedValue;
  final List<String> options;
  final Map<String, Color> colorMap;
  final bool isDark;
  final bool isDetecting;
  final ValueChanged<String?> onChanged;

  const _SkinColorSelector({
    required this.label,
    required this.icon,
    required this.selectedValue,
    required this.options,
    required this.colorMap,
    required this.isDark,
    required this.isDetecting,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12, fontWeight: FontWeight.w600,
            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.border,
              width: 1.5,
            ),
          ),
          child: isDetecting
              ? const Padding(
            padding: EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            child: Row(
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primary,
                  ),
                ),
                SizedBox(width: 12),
                Text('Detecting skin color...'),
              ],
            ),
          )
              : DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: options.contains(selectedValue) ? selectedValue : null,
              isExpanded: true,
              hint: Text(
                'Select skin color',
                style: TextStyle(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textHint,
                ),
              ),
              icon: const Icon(Icons.arrow_drop_down, color: AppColors.primary),
              dropdownColor: isDark ? AppColors.darkSurface : AppColors.surface,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              ),
              items: options.map((option) {
                final colorValue = colorMap[option];
                return DropdownMenuItem<String>(
                  value: option,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        // Color swatch example
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: colorValue ?? Colors.grey,
                            border: Border.all(
                              color: isDark ? AppColors.darkBorder : AppColors.border,
                              width: 1,
                            ),
                            gradient: colorValue != null
                                ? LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                colorValue,
                                colorValue.withOpacity(0.7),
                              ],
                            )
                                : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(option),
                      ],
                    ),
                  ),
                );
              }).toList(),
              onChanged: onChanged,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Profile Dropdown ───────────────────────────────────────────────────────────
class _ProfileDropdown extends StatelessWidget {
  final String label;
  final IconData icon;
  final String? value;
  final String? hint;
  final List<String> items;
  final ValueChanged<String?> onChanged;
  final bool isDark;

  const _ProfileDropdown({
    required this.label,
    required this.icon,
    required this.value,
    required this.items,
    required this.onChanged,
    required this.isDark,
    this.hint,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12, fontWeight: FontWeight.w600,
            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.border,
              width: 1.5,
            ),
          ),
          child: DropdownButtonFormField<String>(
            value: items.contains(value) ? value : null,
            isExpanded: true,
            style: TextStyle(
              fontSize: 14, fontWeight: FontWeight.w500,
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
            dropdownColor: isDark ? AppColors.darkSurface : AppColors.surface,
            hint: hint != null
                ? Text(hint!,
                style: TextStyle(
                  fontSize: 14,
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textHint,
                ))
                : null,
            decoration: InputDecoration(
              border: InputBorder.none,
              contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              prefixIcon: Icon(icon, size: 18, color: AppColors.primary),
              prefixIconConstraints: const BoxConstraints(minWidth: 44),
            ),
            items: items
                .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                .toList(),
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}