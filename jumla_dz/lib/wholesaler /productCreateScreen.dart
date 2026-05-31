import 'dart:io';
import 'dart:ui';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http; // The http package
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/image_upload_service.dart';
import 'dashboard.dart';
import 'orderScreen.dart';
import 'profile.dart';

class AddNewProductScreen extends StatefulWidget {
  const AddNewProductScreen({Key? key}) : super(key: key);

  @override
  State<AddNewProductScreen> createState() => _AddNewProductScreenState();
}

class _AddNewProductScreenState extends State<AddNewProductScreen> {
  final _formKey = GlobalKey<FormState>();

  // Theme Colors
  static const Color primaryDark = Color(0xFF30364F);
  static const Color primary = Color(0xFF1A2138);
  static const Color secondary = Color(0xFF536069);
  static const Color grey = Color(0xFFACBAC4);
  static const Color surface = Color(0xFFF9F9F9);
  static const Color ghostBorder = Color(0x33C7C6CE);

  // Controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _quantityController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _brandController = TextEditingController();
  final TextEditingController _minimumOrderController = TextEditingController(
    text: '1',
  );
  final TextEditingController _discountController = TextEditingController(
    text: '0',
  );

  // Form State
  String? selectedCategory;
  File? _productImage;
  bool _isLoading = false;
  bool _isAvailable = true;

  final ImageUploadService _imageUploadService = ImageUploadService();

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _quantityController.dispose();
    _descriptionController.dispose();
    _brandController.dispose();
    _minimumOrderController.dispose();
    _discountController.dispose();
    super.dispose();
  }

  // --- Backend Logic ---

  Future<void> _pickImage() async {
    final file = await _imageUploadService.pickImage();
    if (file != null) {
      setState(() {
        _productImage = file;
      });
    }
  }

  Future<void> _submitProduct() async {
    if (!_formKey.currentState!.validate()) return;

    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter a product name')));
      return;
    }
    if (double.tryParse(_priceController.text.trim()) == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter a valid price')));
      return;
    }
    if (int.tryParse(_minimumOrderController.text.trim()) == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter a valid minimum order')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      final session = Supabase.instance.client.auth.currentSession;
      if (session == null) {
        throw Exception('User is not authenticated.');
      }

      // 1. Create product row using Dart Frog backend POST /product
      // Using production backend URL
      final String baseUrl = 'https://api-jumla-fl7in.onrender.com';

      final postResponse = await http.post(
        Uri.parse('$baseUrl/product'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${session.accessToken}',
        },
        body: jsonEncode({
          'name': _nameController.text.trim(),
          'price': double.tryParse(_priceController.text.trim()) ?? 0.0,
          'quantity': int.tryParse(_quantityController.text.trim()) ?? 0,
          'category': selectedCategory ?? '',
          'description': _descriptionController.text.trim(),
          'brand': _brandController.text.trim(),
          'minimumOrder': int.tryParse(_minimumOrderController.text.trim()) ?? 1,
          'discount': double.tryParse(_discountController.text.trim()) ?? 0.0,
          'isAvailable': _isAvailable,
        }),
      );

      if (postResponse.statusCode != 201) {
        final error = jsonDecode(postResponse.body)['error'] ?? 'Unknown error';
        throw Exception('Failed to create product: $error');
      }

      final responseData = jsonDecode(postResponse.body);
      final productId = responseData['id'] as String?;

      if (productId != null) {
        // 2. Upload image and get public URL (If image exists)
        if (_productImage != null) {
          try {
            final imageUrl = await _imageUploadService.uploadProductImage(
              _productImage!,
              productId,
            );

            if (imageUrl != null) {
              // 3. Update the product via PATCH /product
              final patchResponse = await http.patch(
                Uri.parse('$baseUrl/product'),
                headers: {
                  'Content-Type': 'application/json',
                  'Authorization': 'Bearer ${session.accessToken}',
                },
                body: jsonEncode({'id': productId, 'image_url': imageUrl}),
              );

              if (patchResponse.statusCode != 200) {
                final errData = jsonDecode(patchResponse.body);
                print('Warning: Failed to update product image_url in DB. Response: $errData');
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Product created, but failed to save image to database: ${errData['error']}'),
                      backgroundColor: Colors.orange,
                    ),
                  );
                }
              }
            }
          } catch (uploadError) {
            // If image fails, the product still exists. Notify user.
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Product created, but image upload failed: $uploadError',
                  ),
                  backgroundColor: Colors.orange,
                ),
              );
            }
          }
        }

        // Success
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Product created successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const DashboardScreen()),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // --- UI Build ---

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: surface,
      appBar: AppBar(
        backgroundColor: primaryDark,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const DashboardScreen()),
          ),
        ),
        title: const Text(
          'Add New Product',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.white,
            letterSpacing: -0.5,
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Image Picker Section
              _buildImagePicker(),
              const SizedBox(height: 32),

              // 2. Product Name
              _buildTextField(
                label: 'Product Name',
                hint: 'e.g. Vegetable Oil Fleur 5L',
                icon: Icons.inventory_2_outlined,
                controller: _nameController,
                validator: (v) => v!.isEmpty ? 'Name is required' : null,
              ),
              const SizedBox(height: 16),

              // 3. Category Dropdown
              _buildDropdownField(
                label: 'Category',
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
                  'Other',
                ],
                onChanged: (val) => setState(() => selectedCategory = val),
              ),
              const SizedBox(height: 16),

              // 4 & 5. Quantity & Price Row
              Row(
                children: [
                  Expanded(
                    child: _buildTextField(
                      label: 'Stock Quantity',
                      hint: 'e.g. 200',
                      icon: Icons.numbers_outlined,
                      controller: _quantityController,
                      keyboardType: TextInputType.number,
                      validator: (v) =>
                          int.tryParse(v!) == null ? 'Invalid quantity' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildTextField(
                      label: 'Price (DA)',
                      hint: 'e.g. 450',
                      icon: Icons.sell_outlined,
                      controller: _priceController,
                      keyboardType: TextInputType.number,
                      validator: (v) =>
                          double.tryParse(v!) == null ? 'Invalid price' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Brand & Unit Row
              Row(
                children: [
                  Expanded(
                    child: _buildTextField(
                      label: 'Brand',
                      hint: 'e.g. Fleur',
                      icon: Icons.branding_watermark_outlined,
                      controller: _brandController,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Min Order & Discount Row
              Row(
                children: [
                  Expanded(
                    child: _buildTextField(
                      label: 'Min Order',
                      hint: 'e.g. 5',
                      icon: Icons.shopping_cart_checkout_outlined,
                      controller: _minimumOrderController,
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildTextField(
                      label: 'Discount (%)',
                      hint: 'e.g. 10',
                      icon: Icons.discount_outlined,
                      controller: _discountController,
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 6. Description
              _buildTextField(
                label: 'Product Description (Optional)',
                hint: 'Describe your product, origin, specifications...',
                icon: Icons.description_outlined,
                controller: _descriptionController,
                maxLines: 4,
              ),
              const SizedBox(height: 24),

              // Availability Switch
              _buildAvailabilitySwitch(),
              const SizedBox(height: 32),

              // Submit Button
              _buildSubmitButton(),
            ],
          ),
        ),
      ),
      // Custom Bottom Navigation Bar
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  // --- Helpers ---

  Widget _buildAvailabilitySwitch() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ghostBorder),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(
                _isAvailable ? Icons.check_circle : Icons.cancel,
                color: _isAvailable ? Colors.green : Colors.red,
                size: 20,
              ),
              const SizedBox(width: 12),
              Text(
                _isAvailable ? 'Available for Sale' : 'Out of Stock',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: primary,
                ),
              ),
            ],
          ),
          Transform.scale(
            scale: 0.8,
            child: Switch(
              value: _isAvailable,
              activeColor: primaryDark,
              onChanged: (val) => setState(() => _isAvailable = val),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubmitButton() {
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [primaryDark, primary],
        ),
        boxShadow: [
          BoxShadow(
            color: primary.withOpacity(0.12),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: _isLoading ? null : _submitProduct,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: _isLoading
            ? const SizedBox(
                height: 24,
                width: 24,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.add_box_outlined, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Create Product',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildImagePicker() {
    return GestureDetector(
      onTap: _pickImage,
      child: _productImage != null
          ? Container(
              width: double.infinity,
              height: 180,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                image: DecorationImage(
                  image: FileImage(_productImage!),
                  fit: BoxFit.cover,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
            )
          : CustomPaint(
              painter: DashedRectPainter(
                color: grey,
                strokeWidth: 1.5,
                gap: 6,
                radius: 12,
              ),
              child: Container(
                width: double.infinity,
                height: 180,
                decoration: BoxDecoration(
                  color: grey.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Stack(
                  children: [
                    Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.08),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.add_photo_alternate_outlined,
                              color: primaryDark,
                              size: 28,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Tap to add product photo',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: primary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'JPG, PNG - recommended 800x800px',
                            style: TextStyle(fontSize: 11, color: secondary),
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

  Widget _buildTextField({
    required String label,
    required String hint,
    required IconData icon,
    TextEditingController? controller,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            label.toUpperCase(),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: secondary,
              letterSpacing: 0.5,
            ),
          ),
        ),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          validator: validator,
          style: const TextStyle(fontSize: 14, color: primary),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: grey),
            prefixIcon: Padding(
              padding: EdgeInsets.only(
                bottom: maxLines > 1 ? (maxLines * 16.0) - 32 : 0,
              ),
              child: Icon(icon, color: secondary, size: 20),
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: ghostBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: primary, width: 2),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String hint,
    required IconData icon,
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
            label.toUpperCase(),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: secondary,
              letterSpacing: 0.5,
            ),
          ),
        ),
        DropdownButtonFormField<String>(
          value: value,
          icon: const Icon(Icons.expand_more, color: secondary, size: 20),
          style: const TextStyle(fontSize: 14, color: primary),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: grey),
            prefixIcon: Icon(icon, color: secondary, size: 20),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: ghostBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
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

  Widget _buildBottomNav() {
    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: const Color(0xFF30364F), // primaryDark
        border: Border(top: BorderSide(color: const Color(0xFFACBAC4).withOpacity(0.3))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(
            Icons.dashboard,
            'Dashboard',
            onTap: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const DashboardScreen()),
              );
            },
          ),
          _buildNavItem(
            Icons.shopping_cart,
            'Orders',
            onTap: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const IncomingOrdersScreen()),
              );
            },
          ),
          _buildNavItem(
            Icons.add_circle,
            'Add Product',
            isActive: true,
          ),
          _buildNavItem(
            Icons.person,
            'Profile',
            onTap: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const BusinessProfileScreen()),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label,
      {bool isActive = false, VoidCallback? onTap}) {
    final color = isActive ? Colors.white : const Color(0xFFACBAC4);
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 4),
          Text(
            label.toUpperCase(),
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

// --- Custom Painter for Dashed Border ---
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

    Path rectPath = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, x, y),
          Radius.circular(radius),
        ),
      );

    Path dashPath = Path();
    double distance = 0.0;
    for (PathMetric pathMetric in rectPath.computeMetrics()) {
      while (distance < pathMetric.length) {
        dashPath.addPath(
          pathMetric.extractPath(distance, distance + gap),
          Offset.zero,
        );
        distance += gap * 2;
      }
    }
    canvas.drawPath(dashPath, dashedPaint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
