import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GoogleSignInService {
  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
  );

  /// Sign in with Google
  static Future<GoogleSignInAccount?> signIn() async {
    try {
      final account = await _googleSignIn.signIn();
      if (account != null) {
        await _saveUserData(account);
      }
      return account;
    } catch (error) {
      print('Google Sign-In error: $error');
      return null;
    }
  }

  /// Save user data to SharedPreferences
  static Future<void> _saveUserData(GoogleSignInAccount account) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final auth = await account.authentication;

      await prefs.setString('user_id', account.id);
      await prefs.setString('user_email', account.email);
      await prefs.setString('user_name', account.displayName ?? '');
      await prefs.setString('user_photo_url', account.photoUrl ?? '');
      await prefs.setString('id_token', auth.idToken ?? '');
      await prefs.setString('access_token', auth.accessToken ?? '');

      print('✓ User data saved to SharedPreferences');
    } catch (e) {
      print('Error saving user data: $e');
    }
  }

  /// Sign out from Google
  static Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
      final prefs = await SharedPreferences.getInstance();

      // Clear Google-related data but keep other app data
      await prefs.remove('user_id');
      await prefs.remove('user_email');
      await prefs.remove('user_name');
      await prefs.remove('user_photo_url');
      await prefs.remove('id_token');
      await prefs.remove('access_token');

      print('✓ User signed out');
    } catch (error) {
      print('Google Sign-Out error: $error');
    }
  }

  /// Get current user
  static Future<GoogleSignInAccount?> getCurrentUser() async {
    return _googleSignIn.currentUser ?? await _googleSignIn.signInSilently();
  }

  /// Get ID Token
  static Future<String?> getIdToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('id_token');
  }

  /// Get Access Token
  static Future<String?> getAccessToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  /// Get user email
  static Future<String?> getUserEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_email');
  }

  /// Get user name
  static Future<String?> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_name');
  }

  /// Check if user is signed in
  static Future<bool> isSignedIn() async {
    final user = await getCurrentUser();
    return user != null;
  }
}
