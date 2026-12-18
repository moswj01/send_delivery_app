import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:send/app/config/api_config.dart';

class StrapiAuthService {
  static const String _baseUrl = '${ApiConfig.api}';

  /// Get Strapi JWT from local storage
  static Future<String?> getStrapiJwt() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // HomeController saves JWT under 'token' key
      return prefs.getString('token') ?? prefs.getString('strapi_jwt');
    } catch (e) {
      print('Error getting Strapi JWT: $e');
      return null;
    }
  }

  /// Verify if Strapi JWT is still valid
  static Future<bool> isJwtValid() async {
    try {
      final jwt = await getStrapiJwt();

      if (jwt == null) return false;

      final response = await http
          .get(
            Uri.parse('$_baseUrl/users/me'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $jwt',
            },
          )
          .timeout(Duration(seconds: 5));

      return response.statusCode == 200;
    } catch (e) {
      print('Error verifying JWT: $e');
      return false;
    }
  }

  /// Logout and clear Strapi JWT
  static Future<void> logout() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('token');
      await prefs.remove('strapi_jwt');
      print('✓ Strapi logout successful');
    } catch (e) {
      print('Error logging out from Strapi: $e');
    }
  }

  /// Fetch user profile from Strapi
  static Future<Map<String, dynamic>?> getUserProfile() async {
    try {
      final jwt = await getStrapiJwt();

      if (jwt == null) return null;

      final response = await http
          .get(
            Uri.parse('$_baseUrl/users/me'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $jwt',
            },
          )
          .timeout(Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      print('Error fetching user profile: $e');
    }

    return null;
  }

  /// Make authenticated API call to Strapi
  static Future<http.Response?> authenticatedGet(
    String endpoint, {
    Map<String, String>? queryParams,
  }) async {
    try {
      final jwt = await getStrapiJwt();

      if (jwt == null) {
        print('No Strapi JWT available');
        return null;
      }

      final uri = queryParams != null
          ? Uri.parse(
              '$_baseUrl$endpoint',
            ).replace(queryParameters: queryParams)
          : Uri.parse('$_baseUrl$endpoint');

      final response = await http
          .get(
            uri,
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $jwt',
            },
          )
          .timeout(Duration(seconds: 10));

      return response;
    } catch (e) {
      print('Error in authenticated GET: $e');
      return null;
    }
  }

  /// Make authenticated POST call to Strapi
  static Future<http.Response?> authenticatedPost(
    String endpoint, {
    required Map<String, dynamic> body,
  }) async {
    try {
      final jwt = await getStrapiJwt();

      if (jwt == null) {
        print('No Strapi JWT available');
        return null;
      }

      final response = await http
          .post(
            Uri.parse('$_baseUrl$endpoint'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $jwt',
            },
            body: jsonEncode(body),
          )
          .timeout(Duration(seconds: 10));

      return response;
    } catch (e) {
      print('Error in authenticated POST: $e');
      return null;
    }
  }
}
