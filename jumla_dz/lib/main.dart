import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth/signIn.dart';
import 'register/signUpScreen.dart';
import 'services/app_routes.dart';
import 'services/auth_service.dart';
import 'services/navigation_utils.dart';



Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://begxbhnvqyqhxdggixhs.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJlZ3hiaG52cXlxaHhkZ2dpeGhzIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzE5NzE5NTAsImV4cCI6MjA4NzU0Nzk1MH0.io5ZttMxaRa_RaiOp6mxkbuaFlMkH4oooVnzDlVq5QI',
  );
  runApp(const JumlaApp());
}

class JumlaApp extends StatelessWidget {
  const JumlaApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Jumla - B2B Wholesale Platform',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primaryColor: const Color(0xFF30364F),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF30364F),
          brightness: Brightness.light,
        ),
        fontFamily: 'Roboto',
        useMaterial3: true,
      ),
      routes: AppRoutes.routes,
      onGenerateRoute: AppRoutes.onGenerateRoute,
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({Key? key}) : super(key: key);

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    final session = Supabase.instance.client.auth.currentSession;
    if (session != null) {
      final role = await AuthService().getUserRole();
      if (mounted && role != null) {
        RoleNavigation.navigateToHome(context, role);
        return;
      }
    }
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(
            color: Color(0xFF30364F),
          ),
        ),
      );
    }
    return const WelcomeScreen();
  }
}

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({Key? key}) : super(key: key);

  // Theme colors
  static const Color primaryDark = Color(0xFF30364F);
  static const Color textGray = Color(0xFFACBAC4);
  static const Color textDark = Color(0xFF1A2138);
  static const Color textSub = Color(0xFF536069);

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final screenHeight = mq.size.height;
    final screenWidth = mq.size.width;
    final isSmallScreen = screenHeight < 680;
    final isLandscape = screenWidth > screenHeight;

    // Responsive sizing
    final logoSize = isSmallScreen ? 72.0 : 100.0;
    final logoRadius = isSmallScreen ? 20.0 : 28.0;
    final logoIconSize = isSmallScreen ? 38.0 : 52.0;
    final titleFontSize = isSmallScreen ? 28.0 : 36.0;
    final horizontalPad = screenWidth < 400 ? 20.0 : 32.0;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Decorative background element (Top Right)
          Positioned(
            top: -50,
            right: -50,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 60, sigmaY: 60),
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F0DB).withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),

          // Decorative background element (Bottom Left)
          Positioned(
            bottom: 150,
            left: -80,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 80, sigmaY: 80),
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  color: const Color(0xFFD6E4EF).withOpacity(0.3),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),

          // Main Content — scrollable to prevent overflow
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: IntrinsicHeight(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: horizontalPad),
                        child: isLandscape
                            ? _buildLandscapeLayout(
                                context,
                                logoSize: logoSize,
                                logoRadius: logoRadius,
                                logoIconSize: logoIconSize,
                                titleFontSize: titleFontSize,
                              )
                            : _buildPortraitLayout(
                                context,
                                logoSize: logoSize,
                                logoRadius: logoRadius,
                                logoIconSize: logoIconSize,
                                titleFontSize: titleFontSize,
                                isSmallScreen: isSmallScreen,
                              ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ── Portrait Layout ──────────────────────────────────────────────────

  Widget _buildPortraitLayout(
    BuildContext context, {
    required double logoSize,
    required double logoRadius,
    required double logoIconSize,
    required double titleFontSize,
    required bool isSmallScreen,
  }) {
    return Column(
      children: [
        // TOP — Logo + Branding
        SizedBox(height: isSmallScreen ? 32 : 60),
        _buildLogoBranding(
          logoSize: logoSize,
          logoRadius: logoRadius,
          logoIconSize: logoIconSize,
          titleFontSize: titleFontSize,
        ),
        SizedBox(height: isSmallScreen ? 24 : 40),

        // MIDDLE — Feature rows
        _buildFeatureRow(
          icon: Icons.link,
          title: 'Direct Wholesale Access',
          subtitle: 'Connect directly with trusted Algerian wholesalers',
          showBorder: true,
        ),
        SizedBox(height: isSmallScreen ? 16 : 24),
        _buildFeatureRow(
          icon: Icons.sell_outlined,
          title: 'Real Wholesale Prices',
          subtitle: 'No middlemen, no hidden fees',
          showBorder: true,
        ),
        SizedBox(height: isSmallScreen ? 16 : 24),
        _buildFeatureRow(
          icon: Icons.local_shipping_outlined,
          title: 'Trackable Deliveries',
          subtitle: 'Fast and reliable delivery across Algeria',
          showBorder: false,
        ),

        // Spacer pushes the bottom section down
        const Spacer(),

        // BOTTOM — CTA + Login link
        _buildBottomActions(context),
        SizedBox(height: isSmallScreen ? 16 : 40),
      ],
    );
  }

  // ── Landscape Layout ─────────────────────────────────────────────────

  Widget _buildLandscapeLayout(
    BuildContext context, {
    required double logoSize,
    required double logoRadius,
    required double logoIconSize,
    required double titleFontSize,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Left side — Branding + Features
        Expanded(
          flex: 3,
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildLogoBranding(
                    logoSize: logoSize * 0.8,
                    logoRadius: logoRadius,
                    logoIconSize: logoIconSize * 0.8,
                    titleFontSize: titleFontSize * 0.85,
                  ),
                  const SizedBox(height: 24),
                  _buildFeatureRow(
                    icon: Icons.link,
                    title: 'Direct Wholesale Access',
                    subtitle:
                        'Connect directly with trusted Algerian wholesalers',
                    showBorder: true,
                  ),
                  const SizedBox(height: 16),
                  _buildFeatureRow(
                    icon: Icons.sell_outlined,
                    title: 'Real Wholesale Prices',
                    subtitle: 'No middlemen, no hidden fees',
                    showBorder: true,
                  ),
                  const SizedBox(height: 16),
                  _buildFeatureRow(
                    icon: Icons.local_shipping_outlined,
                    title: 'Trackable Deliveries',
                    subtitle: 'Fast and reliable delivery across Algeria',
                    showBorder: false,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 24),
        // Right side — CTA
        Expanded(
          flex: 2,
          child: Center(
            child: _buildBottomActions(context),
          ),
        ),
      ],
    );
  }

  // ── Logo + Branding ──────────────────────────────────────────────────

  Widget _buildLogoBranding({
    required double logoSize,
    required double logoRadius,
    required double logoIconSize,
    required double titleFontSize,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: logoSize,
          height: logoSize,
          decoration: BoxDecoration(
            color: primaryDark,
            borderRadius: BorderRadius.circular(logoRadius),
            boxShadow: [
              BoxShadow(
                color: primaryDark.withOpacity(0.25),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Center(
            child: Icon(
              Icons.storefront_outlined,
              size: logoIconSize,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Jumla',
          style: TextStyle(
            fontSize: titleFontSize,
            fontWeight: FontWeight.bold,
            color: primaryDark,
            letterSpacing: 1.5,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'B2B Wholesale Platform',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: textGray,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  // ── Bottom Actions (CTA + Sign-in link) ──────────────────────────────

  Widget _buildBottomActions(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Pagination Dots
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildDot(isActive: true),
            const SizedBox(width: 8),
            _buildDot(isActive: false),
            const SizedBox(width: 8),
            _buildDot(isActive: false),
          ],
        ),
        const SizedBox(height: 24),

        // Action Button — constrained width for large screens
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const SignUpScreen()),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryDark,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Get Started',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Login Link
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Already have an account? ',
              style: TextStyle(fontSize: 13, color: textSub),
            ),
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const SignInScreen()),
                );
              },
              child: const Text(
                'Sign In',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: primaryDark,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ── Feature Row ──────────────────────────────────────────────────────

  Widget _buildFeatureRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool showBorder,
  }) {
    return Container(
      padding: EdgeInsets.only(bottom: showBorder ? 24.0 : 8.0),
      decoration: BoxDecoration(
        border: showBorder
            ? Border(
                bottom:
                    BorderSide(color: textGray.withOpacity(0.2), width: 1),
              )
            : null,
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: primaryDark.withOpacity(0.08),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: primaryDark),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 13,
                    color: textSub,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Pagination Dot ───────────────────────────────────────────────────

  Widget _buildDot({required bool isActive}) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isActive ? primaryDark : textGray.withOpacity(0.4),
      ),
    );
  }
}
