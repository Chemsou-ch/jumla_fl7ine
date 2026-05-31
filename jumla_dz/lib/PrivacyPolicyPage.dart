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
          surface: Colors.white,
        ),
      ),
      home: const PrivacyPolicyPage(),
    );
  }
}

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF30364F), Color(0xFF1A2138)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            title: const Text(
              "Privacy Policy",
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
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
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Privacy Policy",
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1A2E),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              "Effective Date: January 20, 2025",
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFFACBAC4),
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 32),

            // Intro Box
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: const Border(
                  left: BorderSide(color: Color(0xFF30364F), width: 4),
                ),
              ),
              child: const Text(
                "Welcome to Jumla B2B. We value your trust and are committed to protecting your personal and business data. This Privacy Policy explains how we collect, use, and safeguard your information.",
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF536069),
                  height: 1.6,
                ),
              ),
            ),
            const SizedBox(height: 40),

            _buildSection(
              number: "1",
              title: "Information We Collect",
              content:
                  "To provide our professional B2B services, we collect information that identifies you or your business entity. This process is essential for verifying marketplace participants.",
              items: [
                "Business Profile: Company name, tax identification numbers, and trade licenses.",
                "Contact Details: Professional email addresses, phone numbers, and physical warehouse locations.",
              ],
            ),

            _buildSection(
              number: "2",
              title: "How We Use Your Data",
              content:
                  "Your data is primarily used to facilitate bulk transactions and maintain a secure trading environment. We use algorithmic analysis to suggest relevant suppliers and optimize your procurement flow.",
            ),

            _buildSection(
              number: "3",
              title: "Data Sharing & Third Parties",
              content:
                  "Jumla does not sell your data to advertisers. We share information only with logistics partners and financial institutions strictly necessary to fulfill your orders and process payments.",
            ),

            // Security Highlight
            _buildSection(
              number: "4",
              title: "Security Protocols",
              customChild: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F0DB),
                  borderRadius: BorderRadius.circular(8),
                  border: Border(
                    left: BorderSide(
                      color: const Color(0xFF1A2138).withOpacity(0.2),
                      width: 2,
                    ),
                  ),
                ),
                child: const Text(
                  "We employ bank-grade encryption (AES-256) for all sensitive data stored on our servers. Access is strictly audited and limited to authorized personnel.",
                  style: TextStyle(
                    fontSize: 14,
                    color: Color(0xFF1A1A2E),
                    height: 1.6,
                  ),
                ),
              ),
            ),

            // Compliance Card
            const SizedBox(height: 48),
            Center(
              child: Column(
                children: [
                  const Icon(Icons.gavel, size: 40, color: Color(0xFF30364F)),
                  const SizedBox(height: 8),
                  const Text(
                    "Legal Compliance",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      "This policy and our data handling practices are governed by and fully compliant with Algerian Law 18-07 relating to the protection of individuals in the processing of personal data.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF536069),
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 100), // Spacing for footer/navbar
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFF30364F),
        unselectedItemColor: const Color(0xFFACBAC4),
        selectedFontSize: 11,
        unselectedFontSize: 11,
        currentIndex: 3,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.grid_view), label: 'HOME'),
          BottomNavigationBarItem(icon: Icon(Icons.search), label: 'CATALOG'),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long),
            label: 'ORDERS',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'ACCOUNT'),
        ],
      ),
    );
  }

  Widget _buildSection({
    required String number,
    required String title,
    String? content,
    List<String>? items,
    Widget? customChild,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: const BoxDecoration(
                  color: Color(0xFF30364F),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    number,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A2E),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 36, top: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (content != null)
                  Text(
                    content,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF536069),
                      height: 1.6,
                    ),
                  ),
                if (items != null) ...[
                  const SizedBox(height: 12),
                  ...items.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.check_circle,
                            size: 18,
                            color: Color(0xFF30364F),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              item,
                              style: const TextStyle(
                                fontSize: 14,
                                color: Color(0xFF536069),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (customChild != null) customChild,
              ],
            ),
          ),
        ],
      ),
    );
  }
}
