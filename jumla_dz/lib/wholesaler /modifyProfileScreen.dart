import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../services/auth_service.dart';
import 'dashboard.dart';

void main() {
  runApp(const JumlaApp());
}

class JumlaApp extends StatelessWidget {
  const JumlaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Jumla B2B',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Inter',
        // Changed to white background to match the image
        scaffoldBackgroundColor: Colors.white,
      ),
      home: const EditProfileScreen(),
    );
  }
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  // Dropdown states
  String _selectedCategory = 'Wholesale';
  String _selectedWilaya = '16 - Alger';

  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _storeNameController = TextEditingController();
  final _addressController = TextEditingController();
  final _registerNumberController = TextEditingController();

  bool _isLoading = false;
  bool _isInitializing = true;

  @override
  void initState() {
    super.initState();
    _fetchProfileData();
  }

  Future<void> _fetchProfileData() async {
    try {
      final session = Supabase.instance.client.auth.currentSession;
      if (session == null) {
        if (mounted) setState(() => _isInitializing = false);
        return;
      }

      final url = '${AuthService().getBaseUrl()}/profile';
      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': 'Bearer ${session.accessToken}',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (mounted) {
          setState(() {
            _usernameController.text = data['full_name'] ?? '';
            _emailController.text =
                Supabase.instance.client.auth.currentUser?.email ?? '';
            _phoneController.text = data['phone_number'] ?? '';
            _storeNameController.text = data['store_name'] ?? '';
            _addressController.text = data['full_address'] ?? '';
            _registerNumberController.text = data['business_number'] ?? '';

            final cat = data['category'];
            if (cat != null &&
                [
                  'Wholesale',
                  'Retail',
                  'Distributor',
                  'Manufacturer',
                ].contains(cat)) {
              _selectedCategory = cat;
            }
            final wilaya = data['wilaya'];
            if (wilaya != null &&
                [
                  '16 - Alger',
                  '31 - Oran',
                  '25 - Constantine',
                  '06 - Béjaïa',
                ].contains(wilaya)) {
              _selectedWilaya = wilaya;
            }

            _isInitializing = false;
          });
        }
      } else {
        if (mounted) setState(() => _isInitializing = false);
      }
    } catch (e) {
      debugPrint('Error fetching profile: $e');
      if (mounted) setState(() => _isInitializing = false);
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _storeNameController.dispose();
    _addressController.dispose();
    _registerNumberController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    setState(() => _isLoading = true);

    try {
      final session = Supabase.instance.client.auth.currentSession;
      if (session == null) {
        throw Exception('User not logged in');
      }

      final authService = AuthService();
      final token = session.accessToken;

      // Update profile info
      final profileData = {
        'full_name': _usernameController.text,
        'phone_number': _phoneController.text,
      };

      final profileRes = await authService.updateProfile(
        data: profileData,
        accessToken: token,
      );
      if (profileRes['error'] == true) {
        throw Exception(profileRes['message']);
      }

      // Update business info
      final businessData = {
        'store_name': _storeNameController.text,
        'category': _selectedCategory,
        'wilaya': _selectedWilaya,
        'full_address': _addressController.text,
        'business_number': _registerNumberController.text,
      };

      final businessRes = await authService.updateBusiness(
        data: businessData,
        accessToken: token,
      );
      if (businessRes['error'] == true) {
        throw Exception(businessRes['message']);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating profile: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF30364F),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const DashboardScreen()),
              (route) => false,
            );
          },
        ),
        title: const Text(
          'Edit Profile',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.5,
          ),
        ),
        centerTitle: true,
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _saveProfile,
            child: _isLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Text(
                    'Save',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
          ),
        ],
      ),
      body: _isInitializing
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF30364F)),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 24.0,
                vertical: 32.0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Profile Picture Header
                  Center(child: _buildProfilePictureSection()),
                  const SizedBox(height: 40),

                  // Section Header
                  const Text(
                    'PERSONAL INFORMATION',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Form Fields
                  _buildTextField(
                    label: 'Username',
                    hint: 'Enter username',
                    controller: _usernameController,
                    prefixIcon: Icons.person_outline,
                  ),
                  const SizedBox(height: 20),

                  _buildTextField(
                    label: 'Email Address',
                    hint: 'Email Address',
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    prefixIcon: Icons.email_outlined,
                  ),
                  const SizedBox(height: 20),

                  _buildPhoneField(),
                  const SizedBox(height: 20),

                  _buildTextField(
                    label: 'Store Name',
                    hint: 'Enter your store name',
                    controller: _storeNameController,
                    prefixIcon: Icons.domain_outlined,
                  ),
                  const SizedBox(height: 20),

                  _buildDropdown(
                    label: 'Business Category',
                    value: _selectedCategory,
                    items: [
                      'Wholesale',
                      'Retail',
                      'Distributor',
                      'Manufacturer',
                    ],
                    prefixIcon: Icons.category_outlined,
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedCategory = val);
                    },
                  ),
                  const SizedBox(height: 20),

                  _buildDropdown(
                    label: 'Wilaya',
                    value: _selectedWilaya,
                    items: [
                      '16 - Alger',
                      '31 - Oran',
                      '25 - Constantine',
                      '06 - Béjaïa',
                    ],
                    prefixIcon: Icons.location_on_outlined,
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedWilaya = val);
                    },
                  ),
                  const SizedBox(height: 20),

                  _buildTextField(
                    label: 'Full Address',
                    hint: 'Enter complete business address',
                    controller: _addressController,
                    maxLines: 4,
                    prefixIcon: Icons.map_outlined,
                  ),
                  const SizedBox(height: 20),

                  _buildTextField(
                    label: 'Business Register Number',
                    hint: 'Enter Register Number',
                    controller: _registerNumberController,
                    prefixIcon: Icons.article_outlined,
                  ),
                  const SizedBox(height: 20), // Bottom padding
                ],
              ),
            ),
    );
  }

  // --- Widget Builders ---

  Widget _buildProfilePictureSection() {
    return Column(
      children: [
        Stack(
          alignment: Alignment.bottomRight,
          children: [
            Container(
              width: 104,
              height: 104,
              decoration: const BoxDecoration(
                color: Color(0xFFF1F5F9), // Lighter gray to match image
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Text(
                'H',
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF30364F),
                ),
              ),
            ),
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: const Color(0xFF30364F),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white,
                  width: 3,
                ), // Thicker border
              ),
              child: const Icon(
                Icons.camera_alt,
                color: Colors.white,
                size: 16,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: () {
            // Handle photo change
          },
          child: const Text(
            'Change Photo',
            style: TextStyle(
              color: Color(0xFF30364F),
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, left: 4.0),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Color(0xFF64748B), // Subtle grayish blue for labels
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required String hint,
    TextEditingController? controller,
    int maxLines = 1,
    TextInputType? keyboardType,
    IconData? prefixIcon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          style: const TextStyle(fontSize: 15, color: Color(0xFF1E293B)),
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: Colors.white,
            prefixIcon: prefixIcon != null
                ? Icon(prefixIcon, color: const Color(0xFF64748B), size: 22)
                : null,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                color: Color(0xFFE2E8F0),
              ), // Light gray border
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                color: Color(0xFF30364F),
                width: 1.5,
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
        _buildLabel('Phone Number'),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFFE2E8F0)),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Row(
                children: [
                  Text('🇩🇿', style: TextStyle(fontSize: 18)),
                  SizedBox(width: 8),
                  Text(
                    '+213',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                style: const TextStyle(fontSize: 15, color: Color(0xFF1E293B)),
                decoration: InputDecoration(
                  hintText: 'Phone Number',
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(
                      color: Color(0xFF30364F),
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDropdown({
    required String label,
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    IconData? prefixIcon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label),
        DropdownButtonFormField<String>(
          value: value,
          icon: const Icon(Icons.expand_more, color: Color(0xFF64748B)),
          style: const TextStyle(fontSize: 15, color: Color(0xFF1E293B)),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            prefixIcon: prefixIcon != null
                ? Icon(prefixIcon, color: const Color(0xFF64748B), size: 22)
                : null,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                color: Color(0xFF30364F),
                width: 1.5,
              ),
            ),
          ),
          items: items
              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
              .toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }
}
