import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:crypto/crypto.dart';
import 'package:send/app/config/api_config.dart';

class FacebookAuthService {
  static const String _baseUrl = '${ApiConfig.api}';

  static final FacebookAuth _facebookAuth = FacebookAuth.instance;

  /// Initialize Facebook SDK
  static Future<void> initialize() async {
    try {
      // No explicit initialization needed for flutter_facebook_auth
      // SDK is initialized automatically when the app starts
      print('✓ Facebook SDK initialized');
    } catch (e) {
      print('Error initializing Facebook: $e');
    }
  }

  /// Facebook Login
  static Future<Map<String, dynamic>?> facebookLogin() async {
    try {
      print('Starting Facebook login...');

      // DO NOT call logOut() before login — on iOS Limited Login,
      // clearing ASWebAuthenticationSession state breaks the flow.

      // Facebook login — iOS SDK v17+ always uses Limited Login
      // On Android: use webOnly to bypass key hash validation issues
      final LoginResult result = await _facebookAuth.login(
        permissions: ['email', 'public_profile'],
        loginBehavior: LoginBehavior.webOnly,
      );

      print('FB status: ${result.status}, message: ${result.message}');
      print('FB accessToken null: ${result.accessToken == null}');

      if (result.status == LoginStatus.cancelled) {
        print('Facebook login cancelled');
        return null;
      }

      if (result.status != LoginStatus.success) {
        print('Facebook login failed: ${result.message}');
        return {
          'success': false,
          'error':
              'Facebook login ล้มเหลว: ${result.message ?? "ไม่ทราบสาเหตุ"}',
        };
      }

      // Get token — might be null on some iOS versions
      String tokenString = result.accessToken?.tokenString ?? '';

      // Fallback: try fetching from SDK instance
      if (tokenString.isEmpty) {
        try {
          final currentToken = await _facebookAuth.accessToken;
          tokenString = currentToken?.tokenString ?? '';
        } catch (e) {
          print('Fallback token fetch failed: $e');
        }
      }

      final isJwt = tokenString.startsWith('eyJ');
      print('Token length: ${tokenString.length}, isJwt: $isJwt');

      String email = '';
      String name = '';
      String picture = '';
      String facebookId = '';

      // Strategy 1: SDK getUserData() (native Graph API, classic tokens only)
      if (!isJwt && tokenString.isNotEmpty) {
        try {
          final userInfo = await _facebookAuth.getUserData(
            fields: 'id,name,email,picture.width(200)',
          );
          email = (userInfo['email'] ?? '').toString();
          name = (userInfo['name'] ?? '').toString();
          picture = (userInfo['picture']?['data']?['url'] ?? '').toString();
          facebookId = (userInfo['id'] ?? '').toString();
          print('SDK getUserData: name=$name, email=$email, id=$facebookId');
        } catch (e) {
          print('SDK getUserData failed: $e');
        }
      }

      // Strategy 2: Decode JWT (Limited Login)
      if (isJwt) {
        print('Decoding JWT...');
        final claims = _decodeJwtPayload(tokenString);
        print('JWT claims keys: ${claims.keys.toList()}');
        if (email.isEmpty) email = (claims['email'] ?? '').toString();
        if (name.isEmpty) name = (claims['name'] ?? '').toString();
        if (picture.isEmpty) picture = (claims['picture'] ?? '').toString();
        if (facebookId.isEmpty) facebookId = (claims['sub'] ?? '').toString();
        print('JWT: email=$email, name=$name, id=$facebookId');
      }

      // Strategy 3: Graph API REST (last resort)
      if (email.isEmpty && !isJwt && tokenString.isNotEmpty) {
        try {
          final resp = await http
              .get(
                Uri.parse(
                  'https://graph.facebook.com/me?fields=id,name,email,picture.width(200)&access_token=$tokenString',
                ),
              )
              .timeout(const Duration(seconds: 10));
          if (resp.statusCode == 200) {
            final data = jsonDecode(resp.body);
            email = (data['email'] ?? '').toString();
            name = (data['name'] ?? '').toString();
            picture = (data['picture']?['data']?['url'] ?? '').toString();
            facebookId = (data['id'] ?? '').toString();
          }
        } catch (e) {
          print('Graph API REST failed: $e');
        }
      }

      // Strategy 4: Generate synthetic email from Facebook ID
      if (email.isEmpty && facebookId.isNotEmpty) {
        email = 'fb_$facebookId@social.sendgooddelivery.com';
        print('Generated synthetic email: $email');
      }

      if (email.isEmpty) {
        return {
          'success': false,
          'error': 'ไม่สามารถดึงข้อมูลจาก Facebook ได้',
        };
      }

      // Always use local auth (bypass Strapi Facebook provider)
      return await _localAuthFallback(
        email: email,
        name: name,
        picture: picture,
        facebookId: facebookId,
      );
    } catch (e) {
      print('Error during Facebook login: $e');
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Decode JWT payload without verification (for Limited Login)
  static Map<String, dynamic> _decodeJwtPayload(String jwt) {
    try {
      final parts = jwt.split('.');
      if (parts.length != 3) return {};
      String payload = parts[1];
      switch (payload.length % 4) {
        case 2:
          payload += '==';
          break;
        case 3:
          payload += '=';
          break;
      }
      final decoded = utf8.decode(base64Url.decode(payload));
      return jsonDecode(decoded) as Map<String, dynamic>;
    } catch (e) {
      print('JWT decode error: $e');
      return {};
    }
  }

  /// Local auth fallback for Limited Login
  static Future<Map<String, dynamic>?> _localAuthFallback({
    required String email,
    required String name,
    required String picture,
    required String facebookId,
  }) async {
    try {
      if (email.isEmpty)
        return {'success': false, 'error': 'No email from Facebook'};

      final emailPrefix = email
          .split('@')[0]
          .replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_');
      final usernameHash = sha256
          .convert(utf8.encode('${email}_facebook'))
          .toString()
          .substring(0, 6);
      final username = '${emailPrefix}_$usernameHash';

      final passwordBytes = utf8.encode(
        '${email}_facebook_sendapp_v5_salt_2024',
      );
      final passwordHash = sha256.convert(passwordBytes).toString();
      final password = '${passwordHash.substring(0, 28)}Aa1!';

      // Try login first
      var response = await http
          .post(
            Uri.parse('$_baseUrl/auth/local'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'identifier': email, 'password': password}),
          )
          .timeout(const Duration(seconds: 15));

      // If login fails, try register
      if (response.statusCode != 200) {
        response = await http
            .post(
              Uri.parse('$_baseUrl/auth/local/register'),
              headers: {
                'Accept': 'application/json',
                'Content-Type': 'application/json',
              },
              body: jsonEncode({
                'username': username,
                'email': email,
                'password': password,
              }),
            )
            .timeout(const Duration(seconds: 15));

        // If username conflict, retry with timestamp suffix
        if (response.statusCode != 200 && response.statusCode != 201) {
          String regError = '';
          try {
            final errData = jsonDecode(response.body);
            regError = (errData['error']?['message'] ?? '')
                .toString()
                .toLowerCase();
          } catch (_) {}
          if (regError.contains('username') &&
              (regError.contains('taken') || regError.contains('already'))) {
            final retryUsername =
                '${emailPrefix}_${DateTime.now().millisecondsSinceEpoch % 100000}';
            response = await http
                .post(
                  Uri.parse('$_baseUrl/auth/local/register'),
                  headers: {
                    'Accept': 'application/json',
                    'Content-Type': 'application/json',
                  },
                  body: jsonEncode({
                    'username': retryUsername,
                    'email': email,
                    'password': password,
                  }),
                )
                .timeout(const Duration(seconds: 15));
          }
        }
      }

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final jwt = data['jwt'] as String?;
        final rawUser = data['user'];
        Map<String, dynamic>? userMap;
        if (rawUser is Map<String, dynamic>) {
          userMap = Map<String, dynamic>.from(rawUser);
        }
        if (jwt != null && userMap != null) {
          await _saveStrapiToken(jwt, userMap);
          return {'success': true, 'jwt': jwt, 'user': userMap};
        }
      }

      return {'success': false, 'error': 'Registration failed'};
    } catch (e) {
      print('Error in local auth fallback: $e');
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Save Strapi token and user data to SharedPreferences
  static Future<void> _saveStrapiToken(
    String jwt,
    Map<String, dynamic> user,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', jwt);
      await prefs.setInt('userId', user['id'] ?? 0);
      await prefs.setString('user', jsonEncode(user));
      await prefs.setString('phone', user['phone'] ?? user['p_no'] ?? '');
      await prefs.setString('p_no', user['p_no'] ?? user['phone'] ?? '');
      await prefs.setString('email', user['email'] ?? '');
      await prefs.setString('username', user['username'] ?? '');
      await prefs.setString('login_method', 'facebook'); // Track login method
      print('✓ Strapi token and user saved');
    } catch (e) {
      print('Error saving Strapi token: $e');
    }
  }

  /// Facebook Logout
  static Future<void> facebookLogout() async {
    try {
      await _facebookAuth.logOut();

      // Also clear Strapi token
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('token');
      await prefs.remove('strapi_jwt');
      await prefs.remove('login_method');

      print('✓ Facebook logout successful');
    } catch (e) {
      print('Error during Facebook logout: $e');
    }
  }

  /// Check if user is logged in with Facebook
  static Future<bool> isFacebookLoggedIn() async {
    try {
      final accessToken = await _facebookAuth.accessToken;
      return accessToken != null;
    } catch (e) {
      print('Error checking Facebook login status: $e');
      return false;
    }
  }

  /// Get Facebook access token
  static Future<String?> getFacebookAccessToken() async {
    try {
      final accessToken = await _facebookAuth.accessToken;
      return accessToken?.tokenString;
    } catch (e) {
      print('Error getting Facebook access token: $e');
      return null;
    }
  }
}
