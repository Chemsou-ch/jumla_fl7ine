import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/image_upload_service.dart';
import '../services/navigation_utils.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:io';

class TransporterSetupScreen extends StatefulWidget {
  final Map<String, dynamic> formData;

  const TransporterSetupScreen({
    Key? key,
    required this.formData,
  }) : super(key: key);

  @override
  State<TransporterSetupScreen> createState() => _TransporterSetupScreenState();
}

class _TransporterSetupScreenState extends State<TransporterSetupScreen> {
  // Extracted Colors from your Tailwind Config
  static const Color primary = Color(0xFF1A2138);
  static const Color headerNav = Color(0xFF30364F);
  static const Color secondaryText = Color(0xFF536069);
  static const Color outlineVariant = Color(0xFFC7C6CE);
  static const Color progressGreen = Color(0xFF2E7D32);
  static const Color errorColor = Color(0xFFEF4444);

  // Orange Accents
  static const Color orangeAccent = Color(0xFFF97316);
  static const Color orangeLight = Color(0xFFFFF7ED);
  static const Color orangeBorder = Color(0xFFFDBA74);

  final TextEditingController _licenseController = TextEditingController();
  final TextEditingController _plateController = TextEditingController();
  final TextEditingController _brandModelController = TextEditingController();

  String? selectedVehicleType;
  String? selectedWilaya;
  bool isLoading = false;
  final ImageUploadService _imageUploadService = ImageUploadService();

  @override
  void dispose() {
    _licenseController.dispose();
    _plateController.dispose();
    _brandModelController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // Custom Top Navigation Header
          _buildHeader(),

          // Main Scrollable Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 24.0,
                vertical: 32.0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Profile Header Section
                  Row(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: orangeLight,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.local_shipping_outlined,
                          color: orangeAccent,
                          size: 36,
                        ),
                      ),
                      const SizedBox(width: 20),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            'Driver Setup',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: primary,
                              letterSpacing: -0.5,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Transporter Profile',
                            style: TextStyle(
                              fontSize: 14,
                              color: secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  // Info Banner
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: orangeLight,
                      border: Border.all(color: orangeBorder),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Icon(Icons.info_outline, color: orangeAccent, size: 20),
                        SizedBox(width: 16),
                        Expanded(
                          child: Text(
                            'Your documents will be verified before your account is activated.',
                            style: TextStyle(
                              fontSize: 14,
                              color: primary,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Form Section
                  _buildTextField(
                    label: "Driver's License Number",
                    hint: "Enter license number",
                    controller: _licenseController,
                  ),
                  const SizedBox(height: 16),

                  // Vehicle Details Row
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField(
                          label: "Vehicle Reg. Plate",
                          hint: "00000-000-00",
                          controller: _plateController,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildDropdown(
                          label: "Vehicle Type",
                          hint: "Select Type",
                          value: selectedVehicleType,
                          items: [
                            'Utility Van',
                            'Light Truck',
                            'Medium Truck',
                            'Heavy Truck',
                          ],
                          onChanged: (val) =>
                              setState(() => selectedVehicleType = val),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  _buildTextField(
                    label: "Vehicle Brand & Model",
                    hint: "e.g. Mercedes Sprinter 2022",
                    controller: _brandModelController,
                  ),
                  const SizedBox(height: 16),

                  _buildDropdown(
                    label: "Home Wilaya",
                    hint: "Select Wilaya",
                    value: selectedWilaya,
                    icon: Icons.map_outlined,
                    items: [
                      '01 - Adrar',
                      '02 - Chlef',
                      '06 - Béjaïa',
                      '09 - Blida',
                      '16 - Algiers',
                      '19 - Sétif',
                      '31 - Oran',
                      '35 - Boumerdès',
                    ],
                    onChanged: (val) => setState(() => selectedWilaya = val),
                  ),

                  const SizedBox(height: 48),

                  // Submit Button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: isLoading ? null : () async {
                        final license = _licenseController.text.trim();
                        final plate = _plateController.text.trim();
                        final brandModel = _brandModelController.text.trim();

                        if (license.isEmpty ||
                            plate.isEmpty ||
                            selectedVehicleType == null ||
                            brandModel.isEmpty ||
                            selectedWilaya == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Please fill all required fields'),
                              backgroundColor: errorColor,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                          return;
                        }

                        widget.formData['driving_license_num'] = license;
                        widget.formData['car_id'] = plate;
                        widget.formData['car_type'] = selectedVehicleType;
                        widget.formData['car_model'] = brandModel;
                        widget.formData['wilaya'] = selectedWilaya;

                        final profileImageFile = widget.formData['profileImageFile'] as File?;
                        widget.formData.remove('profileImageFile');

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

                          // 3. Setup Delivery Row
                          final deliverySetupResult = await AuthService().setupDelivery(
                            data: widget.formData,
                            accessToken: accessToken
                          );

                          if (deliverySetupResult['error'] == true) {
                            throw Exception(deliverySetupResult['message']);
                          }

                          // 4. Upload Image (Safe because profile row exists)
                          if (profileImageFile != null) {
                            avatarUrl = await _imageUploadService.uploadProfileImage(profileImageFile, userId);
                          }

                          // 5. Update DB with Image URL
                          if (avatarUrl != null) {
                            await AuthService().updateProfile(
                              data: { 'avatar_url': avatarUrl },
                              accessToken: accessToken,
                            );
                          }
                        } catch (e) {
                          print('Error during post-signup setup: $e');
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
                            backgroundColor: progressGreen,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                        
                        final role = widget.formData['role'] as String? ?? 'deliveryman';
                        if (mounted) {
                          RoleNavigation.navigateToHome(context, role);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: headerNav,
                        foregroundColor: Colors.white,
                        elevation: 4,
                        shadowColor: headerNav.withOpacity(0.4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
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
                                Text(
                                  'Complete Profile',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(width: 12),
                                Icon(Icons.check_circle_outline, size: 20),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Helper Widget for the Top Header
  Widget _buildHeader() {
    return Container(
      color: headerNav,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 8, // Handle Safe Area
        bottom: 16,
        left: 16,
        right: 24,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
              const SizedBox(width: 4),
              const Text(
                'JUMLA',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'STEP 3 OF 3',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: 96,
                height: 6,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: progressGreen,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Helper Widget for Text Input Fields
  Widget _buildTextField({
    required String label,
    required String hint,
    TextEditingController? controller,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            label.toUpperCase(),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              color: secondaryText,
            ),
          ),
        ),
        TextFormField(
          controller: controller,
          style: const TextStyle(fontSize: 14, color: primary),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: outlineVariant),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: outlineVariant, width: 1),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: primary, width: 2),
            ),
          ),
        ),
      ],
    );
  }

  // Helper Widget for Dropdown Input Fields
  Widget _buildDropdown({
    required String label,
    required String hint,
    required List<String> items,
    required String? value,
    required Function(String?) onChanged,
    IconData? icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            label.toUpperCase(),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              color: secondaryText,
            ),
          ),
        ),
        DropdownButtonFormField<String>(
          value: value,
          icon: Icon(icon ?? Icons.expand_more, color: secondaryText, size: 20),
          style: const TextStyle(fontSize: 14, color: primary),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: outlineVariant),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: outlineVariant, width: 1),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: primary, width: 2),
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
