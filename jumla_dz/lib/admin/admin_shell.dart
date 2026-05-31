import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../auth/signIn.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Page index — kept in sync with BottomNavigationBar items order
// ─────────────────────────────────────────────────────────────────────────────
enum AdminPage { overview, orders }

// ─────────────────────────────────────────────────────────────────────────────
// AdminShell
//
// Usage: wrap each admin screen's body inside AdminShell:
//
//   AdminShell(
//     currentPage: AdminPage.overview,
//     pageNavigator: AdminPageNavigator.instance,   // see below
//     child: MyBodyWidget(),
//   )
// ─────────────────────────────────────────────────────────────────────────────
class AdminShell extends StatelessWidget {
  const AdminShell({
    super.key,
    required this.currentPage,
    required this.pageNavigator,
    required this.child,
    this.onRefresh,
  });

  final AdminPage currentPage;
  final AdminPageNavigator pageNavigator;
  final Widget child;
  final VoidCallback? onRefresh;

  static const _primaryColor = Color(0xFF30364F);
  static const _secondaryColor = Color(0xFFACBAC4);
  static const _surfaceColor = Color(0xFFF3F3F4);

  // ── Logout ───────────────────────────────────────────────────────────────

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Log out',
            style: TextStyle(
                color: _primaryColor, fontWeight: FontWeight.bold)),
        content:
            const Text('Are you sure you want to log out of Jumla Admin?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel',
                style: TextStyle(color: _secondaryColor)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await Supabase.instance.client.auth.signOut();
      if (context.mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const SignInScreen()),
          (r) => false,
        );
      }
    }
  }

  // ── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 800;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _buildAppBar(context),
      body: Row(
        children: [
          if (isDesktop) _buildSidebar(context),
          Expanded(child: child),
        ],
      ),
      bottomNavigationBar:
          isDesktop ? null : _buildBottomNav(context),
    );
  }

  // ── AppBar ───────────────────────────────────────────────────────────────

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: _primaryColor,
      foregroundColor: Colors.white,
      elevation: 0,
      title: const Text(
        'Jumla Admin',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
      actions: [
        if (onRefresh != null)
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white70),
            tooltip: 'Refresh',
            onPressed: onRefresh,
          ),
        IconButton(
          icon: const Icon(Icons.logout, color: Colors.white70),
          tooltip: 'Log out',
          onPressed: () => _logout(context),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: CircleAvatar(
            radius: 16,
            backgroundColor: Colors.white24,
            child: Text(
              'AD',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }

  // ── Sidebar ──────────────────────────────────────────────────────────────

  Widget _buildSidebar(BuildContext context) {
    return Container(
      width: 250,
      color: _surfaceColor.withOpacity(0.5),
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Brand header
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _primaryColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: const Text(
                  'J',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Logistics Command',
                      style: TextStyle(
                          color: _primaryColor,
                          fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'SOVEREIGN CURATOR',
                      style: TextStyle(
                          color: _secondaryColor,
                          fontSize: 10,
                          letterSpacing: 1.2),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),

          // Nav items
          _navItem(
            context,
            icon: Icons.dashboard_outlined,
            label: 'Overview',
            page: AdminPage.overview,
          ),
          _navItem(
            context,
            icon: Icons.local_shipping_outlined,
            label: 'Orders',
            page: AdminPage.orders,
          ),

          const Spacer(),
          const Divider(color: Color(0xFFE2E8F0)),
          const SizedBox(height: 4),

          // Logout
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text(
              'Log out',
              style: TextStyle(
                  color: Colors.red, fontWeight: FontWeight.w600),
            ),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8)),
            onTap: () => _logout(context),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _navItem(
    BuildContext context, {
    required IconData icon,
    required String label,
    required AdminPage page,
  }) {
    final active = currentPage == page;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: active ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        boxShadow: active
            ? [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                )
              ]
            : null,
      ),
      child: ListTile(
        leading:
            Icon(icon, color: active ? _primaryColor : _secondaryColor),
        title: Text(
          label,
          style: TextStyle(
            color: active ? _primaryColor : _secondaryColor,
            fontWeight:
                active ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        onTap: () => pageNavigator.go(context, page),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  // ── Bottom Nav ───────────────────────────────────────────────────────────

  Widget _buildBottomNav(BuildContext context) {
    return BottomNavigationBar(
      currentIndex: currentPage.index,
      onTap: (i) {
        if (i == 2) {
          _logout(context);
        } else {
          pageNavigator.go(context, AdminPage.values[i]);
        }
      },
      type: BottomNavigationBarType.fixed,
      backgroundColor: _primaryColor,
      selectedItemColor: Colors.white,
      unselectedItemColor: Colors.white60,
      selectedFontSize: 10,
      unselectedFontSize: 10,
      items: const [
        BottomNavigationBarItem(
            icon: Icon(Icons.dashboard), label: 'OVERVIEW'),
        BottomNavigationBarItem(
            icon: Icon(Icons.local_shipping), label: 'ORDERS'),
        BottomNavigationBarItem(
            icon: Icon(Icons.logout, color: Colors.redAccent), label: 'LOG OUT'),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// AdminPageNavigator — injected into AdminShell, avoids circular imports.
// Each screen provides its own concrete implementation that builds the target.
// ─────────────────────────────────────────────────────────────────────────────
abstract class AdminPageNavigator {
  void go(BuildContext context, AdminPage page);

  /// Replaces the current route with [target] using a fade transition.
  static void replace(BuildContext context, Widget target) {
    if (!context.mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => target,
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 220),
      ),
    );
  }
}
