import 'package:flutter/material.dart';
import '../retailer/home.dart';
import '../wholesaler%20/dashboard.dart';
import '../driver/home.dart';
import '../admin/home.dart';

class RoleNavigation {
  static void navigateToHome(BuildContext context, String role) {
    Widget homeScreen;
    
    switch (role.toLowerCase()) {
      case 'admin':
        homeScreen = const AdminOverviewPage();
        break;
      case 'retailer':
        homeScreen = const MarketplaceScreen();
        break;
      case 'wholesaler':
        homeScreen = const DashboardScreen();
        break;
      case 'delivery':
      case 'driver': // Handling potential naming variations
      case 'deliveryman':
        homeScreen = const DeliveryBoardScreen();
        break;
      default:
        _showError(context, 'Unknown role: $role');
        return;
    }

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => homeScreen),
      (route) => false,
    );
  }

  static void _showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }
}
