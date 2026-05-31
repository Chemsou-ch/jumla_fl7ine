import 'package:flutter/material.dart';

void main() {
  runApp(const JumlaApp());
}

class JumlaApp extends StatelessWidget {
  const JumlaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Inter',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1A2138),
          primary: const Color(0xFF1A2138),
          secondary: const Color(0xFF536069),
          surface: const Color(0xFFF9F9F9),
        ),
      ),
      home: const SupportCenterPage(),
    );
  }
}

class SupportCenterPage extends StatelessWidget {
  const SupportCenterPage({super.key});

  @override
  Widget build(BuildContext context) {
    const primaryNavy = Color(0xFF30364F);
    const secondaryGrey = Color(0xFF536069);

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: AppBar(
        backgroundColor: primaryNavy,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Help & Support",
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16.0),
            child: Center(
              child: Text(
                "JUMLA",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Support Center",
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A2138),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              "Welcome to the Support Center! Select your role below to find quick answers, or contact our team directly.",
              style: TextStyle(fontSize: 14, color: secondaryGrey, height: 1.5),
            ),
            const SizedBox(height: 32),

            // Role Selector Grid
            Row(
              children: [
                Expanded(
                  child: _buildRoleCard(
                    Icons.store,
                    "Wholesalers",
                    "Manage catalog",
                    const Color(0xFF1A2138),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildRoleCard(
                    Icons.shopping_basket,
                    "Store Owners",
                    "Orders & items",
                    secondaryGrey,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildRoleCard(
                    Icons.local_shipping,
                    "Drivers",
                    "Routes & GPS",
                    const Color(0xFF999FBD),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 40),

            // FAQ Sections
            _buildFaqHeader("Section 1", "For Wholesalers"),
            _buildExpandableFaq(
              "How do I update my product catalog?",
              "Navigate to the 'Inventory' tab on your dashboard. From there, you can add new bulk items, adjust pricing, and update stock levels in real-time.",
            ),
            _buildExpandableFaq(
              "How do I assign an order to a delivery vehicle?",
              "Once a store owner places an order and you have prepared the goods, go to 'Pending Orders' and tap 'Assign Delivery.'",
            ),

            const SizedBox(height: 24),
            _buildFaqHeader("Section 2", "For Store Owners"),
            _buildExpandableFaq(
              "How can I track my bulk order?",
              "Go to your 'Active Orders' tab. Once a driver has picked up your goods, you will see a live GPS map tracking their route to your store.",
            ),

            const SizedBox(height: 40),

            // Contact Us Section
            _buildContactSection(),
            const SizedBox(height: 100),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        color: primaryNavy,
        child: BottomNavigationBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          type: BottomNavigationBarType.fixed,
          selectedItemColor: Colors.white,
          unselectedItemColor: const Color(0xFFACBAC4),
          currentIndex: 3,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              label: 'HOME',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_outlined),
              label: 'ORDERS',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.shopping_cart_outlined),
              label: 'CART',
            ),
            BottomNavigationBarItem(icon: Icon(Icons.person), label: 'PROFILE'),
          ],
        ),
      ),
    );
  }

  Widget _buildRoleCard(
    IconData icon,
    String title,
    String subtitle,
    Color accent,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: accent, width: 4)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: 24),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: Color(0xFF1A2138),
            ),
          ),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 10, color: Color(0xFF536069)),
          ),
        ],
      ),
    );
  }

  Widget _buildFaqHeader(String tag, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFEEEEEE),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              tag.toUpperCase(),
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: Color(0xFF536069),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A2138),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpandableFaq(String question, String answer) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E2E2).withOpacity(0.5)),
        ),
        child: ExpansionTile(
          shape: const RoundedRectangleBorder(side: BorderSide.none),
          title: Text(
            question,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1A2138),
            ),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                answer,
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF536069),
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContactSection() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFFE4E4CF).withOpacity(0.3),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFC7C8B4).withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Contact Us",
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A2138),
            ),
          ),
          const SizedBox(height: 16),
          _buildContactItem(Icons.mail, "Email", "support@jumla.com"),
          const SizedBox(height: 16),
          _buildContactItem(Icons.call, "Hotline", "+213 21 00 00 00"),
          const SizedBox(height: 16),
          _buildContactItem(
            Icons.chat,
            "WhatsApp Business",
            "+213 550 00 00 00",
            isSuccess: true,
          ),
        ],
      ),
    );
  }

  Widget _buildContactItem(
    IconData icon,
    String label,
    String value, {
    bool isSuccess = false,
  }) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            gradient: isSuccess
                ? const LinearGradient(
                    colors: [Color(0xFF4CAF50), Color(0xFF2E7D32)],
                  )
                : const LinearGradient(
                    colors: [Color(0xFF30364F), Color(0xFF1A2138)],
                  ),
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label.toUpperCase(),
              style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.bold,
                color: Color(0xFF536069),
                letterSpacing: 1,
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1A2138),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
