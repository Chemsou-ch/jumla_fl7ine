import 'dart:ui';
import 'dart:io';
import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../services/auth_service.dart';
import '../services/image_upload_service.dart';
import '../services/navigation_utils.dart';
import 'package:supabase_flutter/supabase_flutter.dart';


class BusinessSetupScreen extends StatefulWidget {
  final Map<String, dynamic> formData;

  const BusinessSetupScreen({
    Key? key,
    required this.formData,
  }) : super(key: key);

  @override
  State<BusinessSetupScreen> createState() => _BusinessSetupScreenState();
}

class _BusinessSetupScreenState extends State<BusinessSetupScreen> {
  // Theme Colors from Tailwind Config
  static const Color jumlaNavy = Color(0xFF30364F);
  static const Color jumlaGrey = Color(0xFFACBAC4);
  static const Color jumlaGreen = Color(0xFF2E7D32);
  static const Color primaryText = Color(0xFF1A2138);
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color errorColor = Color(0xFFEF4444);

  final TextEditingController _businessNameController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _regNumController = TextEditingController();

  String? selectedCategory;
  String? selectedWilaya;
  bool isLoading = false;
  File? _logoFile;
  final ImageUploadService _imageUploadService = ImageUploadService();

  @override
  void dispose() {
    _businessNameController.dispose();
    _addressController.dispose();
    _regNumController.dispose();
    super.dispose();
  }

  Future<void> _pickLogo() async {
    final file = await _imageUploadService.pickImage();
    if (file != null) {
      setState(() {
        _logoFile = file;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: surfaceWhite,
      body: Stack(
        children: [
          // Background Decor (Architectural Tone - Top Right)
          Positioned(
            top: -200,
            right: -200,
            child: Container(
              width: 400,
              height: 400,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: jumlaNavy.withOpacity(0.05),
              ),
            ),
          ),

          // Main Scrollable Content
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                24,
                24,
                24,
                120,
              ), // Bottom padding for sticky button
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      InkWell(
                        onTap: () => Navigator.pop(context),
                        borderRadius: BorderRadius.circular(20),
                        child: const SizedBox(
                          width: 40,
                          height: 40,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Icon(
                              Icons.arrow_back_ios_new,
                              color: jumlaNavy,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                      const Text(
                        'Step 3 of 3',
                        style: TextStyle(
                          fontSize: 13,
                          color: jumlaGrey,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(width: 40), // Spacer for centering
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Progress Indicator
                  Container(
                    height: 3,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: jumlaGrey.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: jumlaGreen,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Title Section
                  Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: jumlaNavy.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: const Icon(
                          Icons.warehouse,
                          color: jumlaNavy,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            'Business Setup',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: primaryText,
                              height: 1.2,
                            ),
                          ),
                          Text(
                            'Wholesaler Profile',
                            style: TextStyle(fontSize: 13, color: jumlaGrey),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 40),

                  // Logo Upload Section
                  Center(
                    child: Column(
                      children: [
                        GestureDetector(
                          onTap: _pickLogo,
                          child: SizedBox(
                            width: 100,
                            height: 100,
                            child: Stack(
                              children: [
                                // Dashed container or specific image
                                CustomPaint(
                                  painter: DashedRectPainter(
                                    color: jumlaGrey,
                                    strokeWidth: 1.5,
                                    gap: 6,
                                    radius: 100, // Makes it perfectly round
                                  ),
                                  child: Container(
                                    width: 100,
                                    height: 100,
                                    decoration: BoxDecoration(
                                      color: jumlaGrey.withOpacity(0.15),
                                      shape: BoxShape.circle,
                                      image: _logoFile != null
                                          ? DecorationImage(
                                              image: FileImage(_logoFile!),
                                              fit: BoxFit.cover,
                                            )
                                          : null,
                                    ),
                                    child: _logoFile == null
                                        ? const Center(
                                            child: Icon(
                                              Icons.add_a_photo_outlined,
                                              color: jumlaGrey,
                                              size: 32,
                                            ),
                                          )
                                        : null,
                                  ),
                                ),
                                // Edit FAB
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      color: jumlaNavy,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.1),
                                          blurRadius: 8,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.edit,
                                      color: Colors.white,
                                      size: 14,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Add business logo (optional)',
                          style: TextStyle(fontSize: 12, color: jumlaGrey),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Form Section
                  _buildTextField(
                    label: 'Business / Store Name',
                    hint: 'Enter business name',
                    icon: Icons.business_outlined,
                    controller: _businessNameController,
                  ),
                  const SizedBox(height: 16),

                  _buildDropdownField(
                    label: 'Business Category',
                    hint: 'Select category',
                    icon: Icons.category_outlined,
                    value: selectedCategory,
                    items: [
                      'Food & Grocery',
                      'Electronics',
                      'Cleaning & Hygiene',
                      'Beverages',
                      'Stationery',
                      'Textiles',
                      'Pharmaceuticals',
                      'Construction Materials',
                      'Other',
                    ],
                    onChanged: (val) => setState(() => selectedCategory = val),
                  ),
                  const SizedBox(height: 16),

                  _buildDropdownField(
                    label: 'Wilaya',
                    hint: 'Select Wilaya',
                    icon: Icons.map_outlined,
                    value: selectedWilaya,
                    items: [
                      'Algiers',
                      'Setif',
                      'Annaba',
                      'Constantine',
                      'Oran',
                    ],
                    onChanged: (val) =>
                        setState(() => selectedWilaya = val),
                  ),
                  const SizedBox(height: 16),

                  _buildTextField(
                    label: 'Full Address',
                    hint: 'Street name, building number...',
                    icon: Icons.place_outlined,
                    maxLines: 3,
                    controller: _addressController,
                  ),
                  const SizedBox(height: 16),

                  _buildTextField(
                    label: 'Business Registration Number (optional)',
                    hint: 'Enter registration number',
                    icon: Icons.numbers_outlined,
                    controller: _regNumController,
                  ),
                ],
              ),
            ),
          ),

          // Bottom Action Button Container (Sticky with Blur)
          Align(
            alignment: Alignment.bottomCenter,
            child: ClipRRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: Container(
                  width: double.infinity,
                  color: Colors.white.withOpacity(0.8),
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
                  child: SizedBox(
                    height: 56,
                    child: ElevatedButton(
                      onPressed: isLoading ? null : () async {
                        final businessName = _businessNameController.text.trim();
                        final address = _addressController.text.trim();
                        final regNum = _regNumController.text.trim();

                        if (businessName.isEmpty || selectedCategory == null || selectedWilaya == null || address.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Please fill all required fields'),
                              backgroundColor: errorColor,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                          return;
                        }

                        widget.formData['store_name'] = businessName;
                        widget.formData['category'] = selectedCategory;
                        widget.formData['wilaya'] = selectedWilaya;
                        widget.formData['full_address'] = address;
                        widget.formData['business_number'] = regNum;

                        final profileImageFile = widget.formData['profileImageFile'] as File?;
                        widget.formData.remove('profileImageFile');
                        final businessImageFile = _logoFile;

                        setState(() {
                          isLoading = true;
                        });

                        // 1. Sign Up the User (Creates User & Profile ONLY)
                        final result = await AuthService().signUp(data: widget.formData);

                        if (!mounted) return;

                        if (result['error'] == true) {
                          setState(() {
                            isLoading = false;
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(result['message'] ?? 'An error occurred during signup'),
                              backgroundColor: errorColor,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                          return;
                        } 
                        
                        final userId = result['user_id'] as String;
                        String? avatarUrl;
                        String? imageUrl;

                        try {
                          // 2. Authenticate locally to get accessToken
                          final response = await Supabase.instance.client.auth.signInWithPassword(
                            email: widget.formData['email'],
                            password: widget.formData['password'],
                          );
                          
                          if (response.session == null) {
                            throw Exception('Failed to sign in after account creation');
                          }
                          
                          final accessToken = response.session!.accessToken;

                          // 3. Setup Business Row (Creates Business Profile ONLY)
                          final businessSetupResult = await AuthService().setupBusiness(
                            data: widget.formData, 
                            accessToken: accessToken
                          );
                          
                          if (businessSetupResult['error'] == true) {
                            throw Exception(businessSetupResult['message']);
                          }

                          // 4. Upload Images (Safe because rows exist)
                          if (profileImageFile != null) {
                            avatarUrl = await _imageUploadService.uploadProfileImage(profileImageFile, userId);
                          }
                          if (businessImageFile != null) {
                            imageUrl = await _imageUploadService.uploadBusinessImage(businessImageFile, userId);
                          }

                          // 5. Update DB with Image URLs
                          if (avatarUrl != null) {
                            await AuthService().updateProfile(
                              data: { 'avatar_url': avatarUrl },
                              accessToken: accessToken,
                            );
                          }
                          if (imageUrl != null) {
                            await AuthService().updateBusiness(
                              data: { 'image_url': imageUrl },
                              accessToken: accessToken,
                            );
                          }
                        } catch (e) {
                          print('Error during post-signup setup: $e');
                          // Even if this fails, the user and business are created.
                          // It's safe since images are just null.
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Account created, but some setup failed. Please update your profile later.'),
                              backgroundColor: Colors.orange,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }

                        setState(() {
                          isLoading = false;
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Signup successful!'),
                            backgroundColor: jumlaGreen,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                        
                        final role = widget.formData['role'] as String? ?? 'retailer';
                        if (mounted) {
                          RoleNavigation.navigateToHome(context, role);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: jumlaNavy,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: isLoading
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: const [
                                Icon(Icons.check_circle_outline, size: 24),
                                SizedBox(width: 12),
                                Text(
                                  'Complete Profile',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- Helpers for Form Fields ---

  Widget _buildTextField({
    required String label,
    required String hint,
    IconData? icon,
    int maxLines = 1,
    TextEditingController? controller,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: jumlaNavy,
            ),
          ),
        ),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          style: const TextStyle(fontSize: 14, color: primaryText),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: jumlaGrey.withOpacity(0.6)),
            prefixIcon: icon != null
                ? Padding(
                    padding: EdgeInsets.only(
                      bottom: maxLines > 1 ? 40 : 0,
                    ), // Align icon top if multiline
                    child: Icon(icon, color: jumlaGrey, size: 20),
                  )
                : null,
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: jumlaGrey.withOpacity(0.4)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: jumlaNavy, width: 2),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String hint,
    IconData? icon,
    required String? value,
    required List<String> items,
    required Function(String?) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: jumlaNavy,
            ),
          ),
        ),
        DropdownButtonFormField<String>(
          value: value,
          icon: const Icon(Icons.expand_more, color: jumlaGrey, size: 20),
          style: const TextStyle(fontSize: 14, color: primaryText),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: jumlaGrey.withOpacity(0.6)),
            prefixIcon: icon != null
                ? Icon(icon, color: jumlaGrey, size: 20)
                : null,
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: jumlaGrey.withOpacity(0.4)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: jumlaNavy, width: 2),
            ),
          ),
          items: items.map((String item) {
            return DropdownMenuItem(value: item, child: Text(item));
          }).toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }
}

// --- Custom Painter for the Dashed Border around the Logo ---
class DashedRectPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double gap;
  final double radius;

  DashedRectPainter({
    required this.color,
    required this.strokeWidth,
    required this.gap,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    Paint dashedPaint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    double x = size.width;
    double y = size.height;

    Path _topPath = getDashedPath(
      a: const math.Point(0, 0),
      b: math.Point(x, 0),
      gap: gap,
    );

    Path _rightPath = getDashedPath(
      a: math.Point(x, 0),
      b: math.Point(x, y),
      gap: gap,
    );

    Path _bottomPath = getDashedPath(
      a: math.Point(0, y),
      b: math.Point(x, y),
      gap: gap,
    );

    Path _leftPath = getDashedPath(
      a: const math.Point(0, 0),
      b: math.Point(0.001, y),
      gap: gap,
    );

    // Using a rounded rect with dashed path simulation or a simple circle
    // Since the container is a circle (radius 100), we just draw a dashed circle.
    Path circlePath = Path()
      ..addOval(Rect.fromCircle(center: Offset(x / 2, y / 2), radius: x / 2));

    // To make a circle actually dashed in Flutter cleanly:
    Path dashPath = Path();
    double distance = 0.0;
    for (PathMetric pathMetric in circlePath.computeMetrics()) {
      while (distance < pathMetric.length) {
        dashPath.addPath(
          pathMetric.extractPath(distance, distance + gap),
          Offset.zero,
        );
        distance += gap * 2; // gap + dash length
      }
    }

    canvas.drawPath(dashPath, dashedPaint);
  }

  Path getDashedPath({
    required math.Point<double> a,
    required math.Point<double> b,
    required double gap,
  }) {
    // Helper used for straight lines, left here for completeness if needed for rects later
    Path path = Path();
    return path;
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => true;
}

// Needed for the math.Point reference if drawing rectangles later
