import 'package:flutter/material.dart';
import '../auth/signIn.dart';
import 'roleSelectionScreen.dart';
import 'dart:io';
import '../services/image_upload_service.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({Key? key}) : super(key: key);

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  // ─── Theme Colors ───────────────────────────────────────────────────────────
  static const Color primary = Color(0xFF1A2138);
  static const Color primaryContainer = Color(0xFF30364F);
  static const Color secondary = Color(0xFF536069);
  static const Color onSecondaryContainer = Color(0xFF59666F);
  static const Color outlineVariant = Color(0xFFC7C6CE);
  static const Color surfaceLowest = Color(0xFFFFFFFF);
  static const Color surfaceLow = Color(0xFFF3F3F4);
  static const Color success = Color(0xFF10B981);
  static const Color errorColor = Color(0xFFEF4444);
  static const Color warning = Color(0xFFF59E0B);

  // ─── Controllers ────────────────────────────────────────────────────────────
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  // ─── State ──────────────────────────────────────────────────────────────────
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  File? _avatarFile;
  final ImageUploadService _imageUploadService = ImageUploadService();

  /// 0 = empty | 1 = weak | 2 = medium | 3 = strong | 4 = very strong
  int _passwordStrength = 0;
  String _passwordStrengthLabel = '';

  bool? _passwordsMatch; // null = untouched, true = match, false = mismatch

  // ─── Lifecycle ──────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _passwordController.addListener(_onPasswordChanged);
    _confirmPasswordController.addListener(_onConfirmPasswordChanged);
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // ─── Logic ──────────────────────────────────────────────────────────────────
  Future<void> _pickAvatar() async {
    final file = await _imageUploadService.pickImage();
    if (file != null) {
      setState(() {
        _avatarFile = file;
      });
    }
  }

  void _onPasswordChanged() {
    final password = _passwordController.text;
    setState(() {
      _passwordStrength = _calculateStrength(password);
      _passwordStrengthLabel = _strengthLabel(_passwordStrength);
      // Re-evaluate confirm match whenever password changes
      if (_confirmPasswordController.text.isNotEmpty) {
        _passwordsMatch =
            _confirmPasswordController.text == password;
      }
    });
  }

  void _onConfirmPasswordChanged() {
    final confirm = _confirmPasswordController.text;
    setState(() {
      if (confirm.isEmpty) {
        _passwordsMatch = null;
      } else {
        _passwordsMatch = confirm == _passwordController.text;
      }
    });
  }

  int _calculateStrength(String password) {
    if (password.isEmpty) return 0;
    int score = 0;
    if (password.length >= 8) score++;
    if (password.length >= 12) score++;
    if (RegExp(r'[A-Z]').hasMatch(password)) score++;
    if (RegExp(r'[0-9]').hasMatch(password)) score++;
    if (RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(password)) score++;
    // Map 0-5 score to 0-4 levels
    if (score <= 0) return 0;
    if (score == 1) return 1;
    if (score == 2) return 2;
    if (score == 3) return 3;
    return 4;
  }

  String _strengthLabel(int strength) {
    switch (strength) {
      case 1:
        return 'WEAK';
      case 2:
        return 'FAIR';
      case 3:
        return 'MEDIUM';
      case 4:
        return 'STRONG';
      default:
        return '';
    }
  }

  Color _strengthColor(int strength) {
    switch (strength) {
      case 1:
        return errorColor;
      case 2:
        return warning;
      case 3:
        return const Color(0xFF3B82F6); // blue
      case 4:
        return success;
      default:
        return outlineVariant.withOpacity(0.3);
    }
  }

  // ─── Validation ──────────────────────────────────────────────────────────────

  bool _isValidEmail(String email) {
    return RegExp(r'^[\w.+-]+@[\w-]+\.[\w.]+$').hasMatch(email);
  }

  /// Returns an error message string, or null if all fields are valid.
  String? _validateForm() {
    final username = _usernameController.text.trim();
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    final password = _passwordController.text;
    final confirm = _confirmPasswordController.text;

    if (username.isEmpty) return 'Username is required.';
    if (email.isEmpty) return 'Email address is required.';
    if (!_isValidEmail(email)) return 'Please enter a valid email address.';
    if (phone.isEmpty) return 'Phone number is required.';
    if (password.isEmpty) return 'Password is required.';
    if (_passwordStrength < 2) {
      return 'Password is too weak. Use at least 8 characters, a number and an uppercase letter.';
    }
    if (confirm.isEmpty) return 'Please confirm your password.';
    if (confirm != password) return 'Passwords do not match.';
    return null;
  }

  void _onContinuePressed() {
    final error = _validateForm();
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  error,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }

    final data = _collectFormData();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RoleSelectionScreen(formData: data),
      ),
    );
  }

  /// Collect form data (call before submitting)
  Map<String, dynamic> _collectFormData() {
    final email = _emailController.text.trim();
    final username = _usernameController.text.trim();
    final phone = _phoneController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;
    final data = <String, dynamic>{
      'email': email,
      'full_name': username,
      'phone_number': phone,
      'password': password,
      'confirmPassword': confirmPassword,
    };
    if (_avatarFile != null) {
      data['profileImageFile'] = _avatarFile;
    }
    return data;
  }

  // ─── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: surfaceLowest,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 40, 24, 48),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Top Bar ──
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration:
                          const BoxDecoration(shape: BoxShape.circle),
                      child: const Icon(
                        Icons.arrow_back_ios_new,
                        color: primaryContainer,
                        size: 20,
                      ),
                    ),
                  ),
                  const Text(
                    'Step 1 of 3',
                    style: TextStyle(
                        fontSize: 13, color: onSecondaryContainer),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // ── Headline ──
              const Text(
                'Create Account',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: primary,
                  letterSpacing: -0.5,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Fill in your details to get started',
                style: TextStyle(fontSize: 14, color: secondary),
              ),
              const SizedBox(height: 24),

              // ── Step Progress Bar ──
              Container(
                height: 6,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: secondary.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: 0.33,
                  child: Container(
                    decoration: BoxDecoration(
                      color: primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // ── Avatar Upload Picker ──
              Center(
                child: GestureDetector(
                  onTap: _pickAvatar,
                  child: Stack(
                    children: [
                      Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          color: surfaceLow,
                          shape: BoxShape.circle,
                          border: Border.all(color: outlineVariant.withOpacity(0.5)),
                          image: _avatarFile != null
                              ? DecorationImage(
                                  image: FileImage(_avatarFile!),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: _avatarFile == null
                            ? const Icon(Icons.person, size: 50, color: secondary)
                            : null,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: primary,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.camera_alt,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // ── Username ──
              _buildTextField(
                label: 'Username',
                hint: 'johndoe_architect',
                prefixIcon: Icons.alternate_email,
                controller: _usernameController,
              ),
              const SizedBox(height: 24),

              // ── Email ──
              _buildTextField(
                label: 'Email Address',
                hint: 'john@jumla.com',
                prefixIcon: Icons.mail_outline,
                keyboardType: TextInputType.emailAddress,
                controller: _emailController,
              ),
              const SizedBox(height: 24),

              // ── Phone ──
              _buildPhoneField(),
              const SizedBox(height: 24),

              // ── Password ──
              _buildPasswordField(
                label: 'Password',
                hint: '••••••••',
                controller: _passwordController,
                obscureText: _obscurePassword,
                onToggleVisibility: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                showStrengthIndicator: true,
              ),
              const SizedBox(height: 24),

              // ── Confirm Password ──
              _buildPasswordField(
                label: 'Confirm Password',
                hint: '••••••••',
                controller: _confirmPasswordController,
                obscureText: _obscureConfirmPassword,
                onToggleVisibility: () => setState(
                    () => _obscureConfirmPassword = !_obscureConfirmPassword),
                matchState: _passwordsMatch,
              ),
              const SizedBox(height: 32),

              // ── Continue Button ──
              SizedBox(
                width: double.infinity,
                height: 56,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [primaryContainer, primary],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: primary.withOpacity(0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: _onContinuePressed,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Continue',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward,
                            color: Colors.white, size: 20),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // ── Terms Footnote ──
              Center(
                child: RichText(
                  textAlign: TextAlign.center,
                  text: const TextSpan(
                    style: TextStyle(
                        fontSize: 12, color: secondary, height: 1.5),
                    children: [
                      TextSpan(
                          text:
                              "By creating an account, you agree to Jumla's\n"),
                      TextSpan(
                        text: 'Terms of Service',
                        style: TextStyle(
                          color: primary,
                          fontWeight: FontWeight.w600,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                      TextSpan(text: ' and '),
                      TextSpan(
                        text: 'Privacy Policy',
                        style: TextStyle(
                          color: primary,
                          fontWeight: FontWeight.w600,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                      TextSpan(text: '.'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // ── Sign In Link ──
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    "Already have an account? ",
                    style: TextStyle(fontSize: 14, color: secondary),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (context) => const SignInScreen()),
                    ),
                    child: const Text(
                      'Sign In',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: primary,
                        decoration: TextDecoration.underline,
                        decorationColor: outlineVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 48),

              // ── Footer ──
              _buildFooter(),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Widget Helpers ──────────────────────────────────────────────────────────

  Widget _buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    IconData? prefixIcon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: primary,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 52,
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            style: const TextStyle(fontSize: 14),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: outlineVariant),
              prefixIcon: prefixIcon != null
                  ? Icon(prefixIcon, color: secondary, size: 20)
                  : null,
              filled: true,
              fillColor: surfaceLowest,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 16,
                vertical: prefixIcon != null ? 0 : 16,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    BorderSide(color: outlineVariant.withOpacity(0.5)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: primary, width: 2),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPhoneField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Phone Number',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: primary,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 52,
          child: TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            style: const TextStyle(fontSize: 14),
            decoration: InputDecoration(
              hintText: '555 123 456',
              hintStyle: const TextStyle(color: outlineVariant),
              filled: true,
              fillColor: surfaceLowest,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
              prefixIcon: Container(
                width: 80,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: surfaceLow.withOpacity(0.3),
                  border: Border(
                    right: BorderSide(
                        color: outlineVariant.withOpacity(0.5)),
                  ),
                ),
                alignment: Alignment.center,
                child: const Text(
                  '🇩🇿 +213',
                  style: TextStyle(fontSize: 14, color: primary),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    BorderSide(color: outlineVariant.withOpacity(0.5)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: primary, width: 2),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPasswordField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required bool obscureText,
    required VoidCallback onToggleVisibility,
    bool showStrengthIndicator = false,
    // null = untouched, true = match, false = mismatch
    bool? matchState,
  }) {
    // Determine border/icon color based on match state
    Color borderColor = outlineVariant.withOpacity(0.5);
    double borderWidth = 1.0;
    Widget? suffixIcon;

    if (matchState == true) {
      borderColor = success;
      borderWidth = 1.5;
      suffixIcon = const Icon(Icons.check_circle, color: success, size: 20);
    } else if (matchState == false) {
      borderColor = errorColor;
      borderWidth = 1.5;
      suffixIcon =
          const Icon(Icons.cancel, color: errorColor, size: 20);
    } else {
      suffixIcon = IconButton(
        icon: Icon(
          obscureText
              ? Icons.visibility_outlined
              : Icons.visibility_off_outlined,
          color: secondary,
          size: 20,
        ),
        onPressed: onToggleVisibility,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: primary,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 52,
          child: TextField(
            controller: controller,
            obscureText: obscureText,
            style: const TextStyle(fontSize: 14),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: outlineVariant),
              prefixIcon: const Icon(
                Icons.lock_outline,
                color: secondary,
                size: 20,
              ),
              suffixIcon: suffixIcon,
              filled: true,
              fillColor: surfaceLowest,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    BorderSide(color: borderColor, width: borderWidth),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: matchState == false
                      ? errorColor
                      : matchState == true
                          ? success
                          : primary,
                  width: 2,
                ),
              ),
            ),
          ),
        ),

        // ── Password Strength Bar ──
        if (showStrengthIndicator) ...[
          const SizedBox(height: 8),
          // Responsive bar using LayoutBuilder so it never overflows
          LayoutBuilder(
            builder: (context, constraints) {
              final totalWidth = constraints.maxWidth;
              const gap = 4.0;
              const segments = 4;
              final segmentWidth =
                  (totalWidth - gap * (segments - 1)) / segments;

              return Row(
                children: List.generate(segments, (index) {
                  final isActive = _passwordStrength > index;
                  final color = isActive
                      ? _strengthColor(_passwordStrength)
                      : outlineVariant.withOpacity(0.3);
                  return Row(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: segmentWidth,
                        height: 4,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      if (index < segments - 1)
                        const SizedBox(width: gap),
                    ],
                  );
                }),
              );
            },
          ),
          const SizedBox(height: 4),
          if (_passwordStrengthLabel.isNotEmpty)
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Text(
                _passwordStrengthLabel,
                key: ValueKey(_passwordStrengthLabel),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: _strengthColor(_passwordStrength),
                  letterSpacing: 0.5,
                ),
              ),
            ),
        ],

        // ── Confirm Password Feedback ──
        if (matchState != null) ...[
          const SizedBox(height: 6),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Row(
              key: ValueKey(matchState),
              children: [
                Icon(
                  matchState == true ? Icons.check_circle_outline : Icons.error_outline,
                  size: 14,
                  color: matchState ? success : errorColor,
                ),
                const SizedBox(width: 4),
                Text(
                  matchState ? 'Passwords match' : 'Passwords do not match',
                  style: TextStyle(
                    fontSize: 12,
                    color: matchState ? success : errorColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // ─── Footer ──────────────────────────────────────────────────────────────────
  Widget _buildFooter() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(top: 24),
      decoration: BoxDecoration(
        border:
            Border(top: BorderSide(color: outlineVariant.withOpacity(0.2))),
      ),
      child: Column(
        children: [
          const Text(
            'Jumla Logistics',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: primary,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 24,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: const [
              Text('Terms of Service',
                  style: TextStyle(fontSize: 13, color: secondary)),
              Text('Privacy Policy',
                  style: TextStyle(fontSize: 13, color: secondary)),
              Text('Contact Support',
                  style: TextStyle(fontSize: 13, color: secondary)),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            '© 2024 Jumla Logistics. Architectural Authority.',
            style: TextStyle(fontSize: 12, color: secondary),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
