import 'package:flutter/material.dart';
import '../auth/signIn.dart';
import '../retailer/home.dart';
import '../wholesaler /dashboard.dart';
import '../driver/home.dart';
import '../wholesaler /profile.dart';

// all named route strings in one place
class AppRoutes {
  AppRoutes._(); // prevent instantiation

  static const String login = '/login';
  static const String retailerHome = '/retailer/home';
  static const String wholesalerHome = '/wholesaler/home';
  static const String driverHome = '/driver/home';
  static const String profile = '/profile';

  // named route table wired into MaterialApp
  static Map<String, WidgetBuilder> get routes => {
        login: (context) => const SignInScreen(),
        retailerHome: (context) => const MarketplaceScreen(),
        wholesalerHome: (context) => const DashboardScreen(),
        driverHome: (context) => const DeliveryBoardScreen(),
        profile: (context) => const BusinessProfileScreen(),
      };

  // fallback for any route not in the table above — sends to login rather than crashing
  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    // unknown route — just go to login
    return MaterialPageRoute(
      builder: (context) => const SignInScreen(),
      settings: settings,
    );
  }
}
