import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';


class AuthService {
  String getBaseUrl() {
    return 'https://api-jumla-fl7in.onrender.com';
  }

  Future<String?> getUserRole() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) {
        debugPrint('AuthService: getUserRole() - No authenticated user found.');
        return null;
      }

      final data = await Supabase.instance.client
          .from('profiles')
          .select('role')
          .eq('id', user.id)
          .maybeSingle();

      if (data == null) {
        debugPrint('AuthService: getUserRole() - No profile found in DB for user ${user.id}');
        return null;
      }

      final role = data['role'] as String?;
      debugPrint('AuthService: getUserRole() - Successfully fetched role: $role');
      return role;
    } catch (e) {
      debugPrint('AuthService: getUserRole() - Critical error fetching role: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>> signUp({
    required Map<String, dynamic> data,
  }) async {
    final String url = '${getBaseUrl()}/auth/signUp';
    
    try {
      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(data),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return decoded;
        } else {
          return {'success': true, 'data': decoded};
        }
      } else {
        try {
          final errorData = jsonDecode(response.body);
          if (errorData is Map<String, dynamic>) {
            if (errorData.containsKey('error')) {
              return {'error': true, 'message': errorData['error'].toString()};
            }
            if (errorData.containsKey('message')) {
              return {'error': true, 'message': errorData['message'].toString()};
            }
          }
        } catch (_) {}
        
        return {'error': true, 'message': 'Signup failed with status ${response.statusCode}'};
      }
    } catch (e) {
      return {'error': true, 'message': 'Network error: $e'};
    }
  }

  Future<Map<String, dynamic>> updateProfile({
    required Map<String, dynamic> data,
    required String accessToken,
  }) async {
    final String url = '${getBaseUrl()}/profile';

    try {
      final response = await http.put(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
        body: jsonEncode(data),
      );

      if (response.statusCode == 200) {
        return {'success': true};
      } else {
        return {'error': true, 'message': 'Update failed with status ${response.statusCode}'};
      }
    } catch (e) {
      return {'error': true, 'message': 'Network error: $e'};
    }
  }

  Future<Map<String, dynamic>> setupBusiness({
    required Map<String, dynamic> data,
    required String accessToken,
  }) async {
    final String url = '${getBaseUrl()}/business';

    try {
      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
        body: jsonEncode(data),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return {'success': true};
      } else {
        return {'error': true, 'message': 'Business setup failed with status ${response.statusCode}'};
      }
    } catch (e) {
      return {'error': true, 'message': 'Network error: $e'};
    }
  }

  Future<Map<String, dynamic>> updateBusiness({
    required Map<String, dynamic> data,
    required String accessToken,
  }) async {
    final String url = '${getBaseUrl()}/business';

    try {
      final response = await http.put(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
        body: jsonEncode(data),
      );

      if (response.statusCode == 200) {
        return {'success': true};
      } else {
        return {'error': true, 'message': 'Business update failed with status ${response.statusCode}'};
      }
    } catch (e) {
      return {'error': true, 'message': 'Network error: $e'};
    }
  }

  Future<Map<String, dynamic>> setupDelivery({
    required Map<String, dynamic> data,
    required String accessToken,
  }) async {
    final String url = '${getBaseUrl()}/delivery';

    try {
      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
        body: jsonEncode(data),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return {'success': true};
      } else {
        String err = 'Unknown error';
        try {
          err = jsonDecode(response.body)['error'] ?? 'Unknown error';
        } catch (_) {}
        return {'error': true, 'message': 'Delivery setup failed: $err'};
      }
    } catch (e) {
      return {'error': true, 'message': 'Network error: $e'};
    }
  }

  Future<void> signOut(BuildContext context) async {
    // show spinner while signing out
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(color: Colors.white),
      ),
    );

    try {
      await Supabase.instance.client.auth.signOut();

      if (!context.mounted) return;

      // dismiss the spinner before navigating — leaving it open breaks named route resolution
      Navigator.of(context, rootNavigator: true).pop();

      // clear the stack and go to login
      Navigator.of(context).pushNamedAndRemoveUntil(
        '/login',
        (route) => false,
      );
    } catch (e) {
      if (context.mounted) {
        // close the spinner if still visible
        Navigator.of(context, rootNavigator: true).pop();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Logout failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
