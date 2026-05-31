import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_models/src/product.dart';

class EditProductPage extends StatefulWidget {
  final Product product;
  const EditProductPage({super.key, required this.product});

  @override
  State<EditProductPage> createState() => _EditProductPageState();
}

class _EditProductPageState extends State<EditProductPage> {
  final _formKey = GlobalKey<FormState>();
  
  late TextEditingController _nameController;
  late TextEditingController _priceController;
  late TextEditingController _quantityController;
  late TextEditingController _brandController;
  late TextEditingController _minOrderController;
  late TextEditingController _discountController;
  late TextEditingController _descController;
  
  String? _selectedCategory;
  bool _isLoading = false;

  final List<String> _categories = [
    'Food & Grocery',
    'Electronics',
    'Cleaning & Hygiene',
    'Beverages',
    'Stationery',
    'Textiles',
    'Other'
  ];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.product.name);
    _priceController = TextEditingController(text: widget.product.price.toString());
    _quantityController = TextEditingController(text: widget.product.quantity.toString());
    _brandController = TextEditingController(text: widget.product.brand ?? '');
    _minOrderController = TextEditingController(text: widget.product.minimumOrder.toString());
    _discountController = TextEditingController(text: widget.product.discount.toString());
    _descController = TextEditingController(text: widget.product.description ?? '');
    
    _selectedCategory = widget.product.category;
    if (_selectedCategory != null && !_categories.contains(_selectedCategory)) {
       _categories.add(_selectedCategory!);
    } else if (_selectedCategory == null) {
      _selectedCategory = 'Food & Grocery';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _quantityController.dispose();
    _brandController.dispose();
    _minOrderController.dispose();
    _discountController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _updateProduct() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _isLoading = true);
    
    try {
      final session = Supabase.instance.client.auth.currentSession;
      if (session == null) throw Exception('Not authenticated');

      final url = Uri.parse('https://api-jumla-fl7in.onrender.com/product');
      final res = await http.patch(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${session.accessToken}',
        },
        body: jsonEncode({
          'id': widget.product.id,
          'name': _nameController.text.trim(),
          'price': double.tryParse(_priceController.text) ?? widget.product.price,
          'quantity': int.tryParse(_quantityController.text) ?? widget.product.quantity,
          'brand': _brandController.text.trim(),
          'minimumOrder': int.tryParse(_minOrderController.text) ?? widget.product.minimumOrder,
          'discount': double.tryParse(_discountController.text) ?? widget.product.discount,
          'description': _descController.text.trim(),
          'category': _selectedCategory ?? 'Other',
        }),
      );

      if (res.statusCode == 200) {
        if (mounted) {
           ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
             content: Text('Product updated successfully'),
             backgroundColor: Colors.green,
           ));
           Navigator.pop(context, true);
        }
      } else {
        throw Exception('Failed to update: ${res.body}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error updating: $e'),
          backgroundColor: Colors.red,
        ));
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
      backgroundColor: const Color(0xFFF3F3F4),
      appBar: AppBar(
        backgroundColor: const Color(0xFF30364F),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Edit Product',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  ProductHeaderCard(product: widget.product),
                  const SizedBox(height: 24),

                  CustomTextField(
                    label: 'Product Name',
                    icon: Icons.inventory_2,
                    controller: _nameController,
                    validator: (v) => v!.isEmpty ? 'Name is required' : null,
                  ),
                  const SizedBox(height: 20),

                  CustomDropdownField(
                    label: 'Category',
                    icon: Icons.category,
                    value: _selectedCategory,
                    items: _categories,
                    onChanged: (val) {
                      setState(() {
                         _selectedCategory = val;
                      });
                    },
                  ),
                  const SizedBox(height: 20),

                  Row(
                    children: [
                      Expanded(
                        child: CustomTextField(
                          label: 'Stock Quantity',
                          icon: Icons.numbers,
                          controller: _quantityController,
                          isNumber: true,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: CustomTextField(
                          label: 'Price (DA)',
                          icon: Icons.sell,
                          controller: _priceController,
                          isNumber: true,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  CustomTextField(
                    label: 'Brand',
                    icon: Icons.branding_watermark,
                    controller: _brandController,
                  ),
                  const SizedBox(height: 20),

                  Row(
                    children: [
                      Expanded(
                        child: CustomTextField(
                          label: 'Min. Order Qty',
                          icon: Icons.shopping_basket,
                          controller: _minOrderController,
                          isNumber: true,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: CustomTextField(
                          label: 'Discount (%)',
                          icon: Icons.percent,
                          controller: _discountController,
                          isNumber: true,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  CustomTextField(
                    label: 'Product Description',
                    icon: Icons.description,
                    controller: _descController,
                    maxLines: 4,
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
            BottomActionBar(
              onUpdate: _updateProduct, 
              isLoading: _isLoading,
              onDelete: () { 
                // Could call dashboard's delete endpoint but just showing a mocked delete
              },
            ),
          ],
        ),
      ),
    );
  }
}

class ProductHeaderCard extends StatelessWidget {
  final Product product;
  const ProductHeaderCard({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: const Color(0xFF30364F), // Fallback
        image: product.imageUrl != null
            ? DecorationImage(
                image: NetworkImage(product.imageUrl!),
                fit: BoxFit.cover,
                colorFilter: ColorFilter.mode(
                  Colors.black.withOpacity(0.4),
                  BlendMode.darken,
                ),
              )
            : null,
        gradient: product.imageUrl == null
            ? const LinearGradient(
                colors: [Color(0xFF30364F), Color(0xFF1A2138)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
      ),
      child: Stack(
        children: [
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (product.imageUrl == null)
                  Icon(
                    Icons.inventory_2,
                    size: 48,
                    color: Colors.white.withOpacity(0.8),
                  ),
                const SizedBox(height: 8),
                Text(
                  product.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 16,
            left: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: product.isAvailable ? const Color(0xFF2E7D32) : Colors.red,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Row(
                children: [
                  const CircleAvatar(radius: 3, backgroundColor: Colors.white),
                  const SizedBox(width: 6),
                  Text(
                    product.isAvailable ? 'Active' : 'Inactive',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: 16,
            right: 16,
            child: ElevatedButton.icon(
              onPressed: () { 
                // Ideally this would reuse the ImageUploadService
              },
              icon: const Icon(Icons.edit, size: 16),
              label: const Text('Edit Image'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF30364F).withOpacity(0.9),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CustomTextField extends StatelessWidget {
  final String label;
  final IconData icon;
  final TextEditingController controller;
  final bool isNumber;
  final int maxLines;
  final String? Function(String?)? validator;

  const CustomTextField({
    super.key,
    required this.label,
    required this.icon,
    required this.controller,
    this.isNumber = false,
    this.maxLines = 1,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(
          color: Color(0xFF30364F),
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
        prefixIcon: Icon(icon, color: const Color(0xFFACBAC4)),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Color(0xFFACBAC4)),
          borderRadius: BorderRadius.circular(12),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Color(0xFF30364F), width: 2),
          borderRadius: BorderRadius.circular(12),
        ),
        fillColor: Colors.white,
        filled: true,
        floatingLabelBehavior: FloatingLabelBehavior.always,
      ),
      child: TextFormField(
        controller: controller,
        validator: validator,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        maxLines: maxLines,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        decoration: const InputDecoration(
          border: InputBorder.none,
          isDense: true,
          contentPadding: EdgeInsets.zero,
        ),
      ),
    );
  }
}

class CustomDropdownField extends StatelessWidget {
  final String label;
  final IconData icon;
  final String? value;
  final List<String> items;
  final void Function(String?) onChanged;

  const CustomDropdownField({
    super.key,
    required this.label,
    required this.icon,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(
          color: Color(0xFF30364F),
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
        prefixIcon: Icon(icon, color: const Color(0xFFACBAC4)),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Color(0xFFACBAC4)),
          borderRadius: BorderRadius.circular(12),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Color(0xFF30364F), width: 2),
          borderRadius: BorderRadius.circular(12),
        ),
        fillColor: Colors.white,
        filled: true,
        floatingLabelBehavior: FloatingLabelBehavior.always,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isDense: true,
          items: items.map((String val) {
            return DropdownMenuItem<String>(
              value: val,
              child: Text(val, style: const TextStyle(fontSize: 14)),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class BottomActionBar extends StatelessWidget {
  final VoidCallback onUpdate;
  final VoidCallback onDelete;
  final bool isLoading;

  const BottomActionBar({
    super.key, 
    required this.onUpdate,
    required this.onDelete,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            flex: 1,
            child: OutlinedButton(
              onPressed: onDelete,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                side: const BorderSide(color: Colors.red, width: 2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Delete',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              onPressed: isLoading ? null : onUpdate,
              icon: isLoading 
                 ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                 : const Icon(Icons.save, size: 18),
              label: Text(isLoading ? 'Updating...' : 'Update Product'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF30364F),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
