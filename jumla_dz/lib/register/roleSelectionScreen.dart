import 'dart:ui';
import 'package:flutter/material.dart';
import 'businessSetupScreen.dart';
import 'transporterSetupScreen.dart';

class RoleSelectionScreen extends StatefulWidget {
  final Map<String, dynamic> formData;

  const RoleSelectionScreen({
    Key? key,
    required this.formData,
  }) : super(key: key);

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  // Theme Colors from Tailwind Config
  static const Color primary = Color(0xFF1A2138);
  static const Color primaryContainer = Color(0xFF30364F);
  static const Color secondary = Color(0xFF536069);
  static const Color onSecondaryContainer = Color(0xFF59666F);
  static const Color outlineVariant = Color(0xFFC7C6CE);
  static const Color surfaceLowest = Color(0xFFFFFFFF);
  static const Color surfaceHigh = Color(0xFFE8E8E8);
  static const Color tertiaryFixed = Color(0xFFE4E4CF);
  static const Color tertiaryFixedDim = Color(0xFFC7C8B4);

  // Tag Colors
  static const Color tagBg = Color(0xFFF0F0DB);
  static const Color tagBorder = Color(0xFFACBAC4);

  // Role Icon Colors
  static const Color wholesalerIconBg = Color(0xFF1565C0);
  static const Color transporterIconBg = Color(0xFFE65100);

  // State variable to track the selected role
  int? _selectedIndex;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: surfaceLowest,
      body: Stack(
        children: [
          // Decorative Background - Top Right
          Positioned(
            top: -100,
            right: -100,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 100, sigmaY: 100),
              child: Container(
                width: 256,
                height: 256,
                decoration: BoxDecoration(
                  color: tertiaryFixed.withOpacity(
                    0.2,
                  ), // Adjusted for visibility
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),

          // Decorative Background - Bottom Left
          Positioned(
            bottom: -150,
            left: -150,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 120, sigmaY: 120),
              child: Container(
                width: 384,
                height: 384,
                decoration: BoxDecoration(
                  color: primaryContainer.withOpacity(0.05),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),

          // Main Content
          SafeArea(
            child: Column(
              children: [
                // Header & Progress
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          InkWell(
                            onTap: () => Navigator.pop(context),
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.arrow_back,
                                color: primary,
                                size: 24,
                              ),
                            ),
                          ),
                          const Text(
                            'Step 2 of 3',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: secondary,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(width: 40), // Spacer for symmetry
                        ],
                      ),
                      const SizedBox(height: 24),
                      // Progress Bar (66%)
                      Container(
                        height: 4,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: surfaceHigh,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: 0.66,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 400),
                            curve: Curves.easeInOut,
                            decoration: BoxDecoration(
                              color: primaryContainer,
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Scrollable Content
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      24,
                      16,
                      24,
                      100,
                    ), // Extra bottom padding for sticky button
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Headlines
                        const Text(
                          'Who are you?',
                          style: TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.w800,
                            color: primary,
                            letterSpacing: -1.0,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Select your role to personalize your experience',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: secondary,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 40),

                        // Role Cards
                        _buildRoleCard(
                          index: 0,
                          title: 'Retailer',
                          subtitle: 'Shop owner / Small business buyer',
                          icon: Icons.storefront_rounded,
                          iconBgColor: primaryContainer,
                          tags: [
                            'Buy wholesale',
                            'Track orders',
                            'Compare prices',
                          ],
                        ),
                        const SizedBox(height: 14),
                        _buildRoleCard(
                          index: 1,
                          title: 'Wholesaler',
                          subtitle: 'Supplier / Distributor / Manufacturer',
                          icon: Icons.warehouse_rounded,
                          iconBgColor: wholesalerIconBg,
                          tags: [
                            'Manage inventory',
                            'Receive orders',
                            'Analytics',
                          ],
                        ),
                        const SizedBox(height: 14),
                        _buildRoleCard(
                          index: 2,
                          title: 'Transporter',
                          subtitle: 'Driver / Delivery service / Carrier',
                          icon: Icons.local_shipping_rounded,
                          iconBgColor: transporterIconBg,
                          tags: ['Accept jobs', 'Earn money', 'Route info'],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Bottom Action Button (Sticky with Blur)
          Align(
            alignment: Alignment.bottomCenter,
            child: ClipRRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                  color: Colors.white.withOpacity(0.8),
                  child: SizedBox(
                    height: 56,
                    child: ElevatedButton(
                      onPressed: () {
                        if (_selectedIndex == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Please select a role to continue'),
                              backgroundColor: Colors.red,
                            ),
                          );
                          return;
                        }

                        final roles = ['retailer', 'wholesaler', 'deliveryman'];
                        final selectedRole = roles[_selectedIndex!];
                        
                        final Map<String, dynamic> updatedData = Map<String, dynamic>.from(widget.formData);
                        updatedData['role'] = selectedRole;

                        if (selectedRole == 'retailer' || selectedRole == 'wholesaler') {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => BusinessSetupScreen(
                                formData: updatedData,
                              ),
                            ),
                          );
                        } else if (selectedRole == 'deliveryman') {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => TransporterSetupScreen(
                                formData: updatedData,
                              ),
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryContainer,
                        foregroundColor: Colors.white,
                        elevation: 8,
                        shadowColor: primaryContainer.withOpacity(0.3),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Continue',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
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

  Widget _buildRoleCard({
    required int index,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconBgColor,
    required List<String> tags,
  }) {
    final bool isSelected = _selectedIndex == index;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedIndex = index;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected ? tertiaryFixed.withOpacity(0.3) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? tertiaryFixedDim
                : outlineVariant.withOpacity(0.4),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1A2138).withOpacity(0.04),
              blurRadius: 20,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: iconBgColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: primary,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 12,
                          color: onSecondaryContainer,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: tags.map((tag) => _buildTag(tag)).toList(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (isSelected)
              const Positioned(
                top: -4,
                right: -4,
                child: Icon(
                  Icons.check_circle,
                  color: primaryContainer,
                  size: 24,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: tagBg,
        border: Border.all(color: tagBorder.withOpacity(0.5)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: primary,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
