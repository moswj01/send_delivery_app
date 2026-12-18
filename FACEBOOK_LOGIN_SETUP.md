# Facebook Login Integration Setup Guide

## Overview

Facebook login functionality has been added to your SENd app. Follow these steps to complete the setup.

## Prerequisites

- Facebook Developer Account (https://developers.facebook.com)
- A Facebook App (or create a new one)
- Your app's package name and package ID ready

## Step 1: Get Facebook App ID and Client Token

### 1.1 Create a Facebook App (if you don't have one)

1. Go to [Facebook Developers](https://developers.facebook.com)
2. Click "My Apps" → "Create App"
3. Choose app type: `Consumer`
4. Fill in the app details
5. Select "Facebook Login" as a product

### 1.2 Get Your Credentials

1. In App Settings → Basic, you'll find:

   - **App ID** (your Facebook App ID)
   - **App Secret** (keep this secure, not needed in code)

2. In Settings → Basic, find:
   - **Client Token** (Scroll down to see it)

### 1.3 Configure App Domains

1. In Settings → Basic, add:
   - **App Domains**: `sendapp` (or your custom domain)

---

## Step 2: Android Configuration

### 2.1 Update Android Resources

Edit `/android/app/src/main/res/values/strings.xml`:

```xml
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <string name="app_name">SENd</string>
    <!-- Facebook SDK Configuration -->
    <string name="facebook_app_id">YOUR_FACEBOOK_APP_ID</string>
    <string name="facebook_client_token">YOUR_FACEBOOK_CLIENT_TOKEN</string>
</resources>
```

Replace:

- `YOUR_FACEBOOK_APP_ID` - Your Facebook App ID (e.g., `123456789012345`)
- `YOUR_FACEBOOK_CLIENT_TOKEN` - Your Facebook Client Token

### 2.2 Configure Facebook App Settings for Android

1. Go to your Facebook App Dashboard
2. Products → Facebook Login → Settings
3. Add **Android** platform:
   - **Google Play Package Name**: `com.sendcompany.send_delivery`
   - **Class Name**: `com.sendcompany.send_delivery.MainActivity`
   - **Key Hash**: Generate using:
     ```bash
     keytool -exportcert -alias androiddebugkey -keystore ~/.android/debug.keystore | openssl dgst -sha1 -binary | openssl enc -base64
     # (For release, use your release keystore)
     ```

### 2.3 Run Android Build

```bash
flutter pub get
flutter clean
cd android && ./gradlew clean && cd ..
flutter run
```

---

## Step 3: iOS Configuration

### 3.1 Update iOS Info.plist

Edit `/ios/Runner/Info.plist` and update:

```xml
<key>FacebookAppID</key>
<string>YOUR_FACEBOOK_APP_ID</string>
<key>FacebookClientToken</key>
<string>YOUR_FACEBOOK_CLIENT_TOKEN</string>
<key>CFBundleURLTypes</key>
<array>
    <!-- ... existing entries ... -->
    <dict>
        <key>CFBundleTypeRole</key>
        <string>Editor</string>
        <key>CFBundleURLName</key>
        <string>Facebook</string>
        <key>CFBundleURLSchemes</key>
        <array>
            <string>fbYOUR_FACEBOOK_APP_ID</string>
        </array>
    </dict>
</array>
```

### 3.2 Configure Facebook App Settings for iOS

1. Go to your Facebook App Dashboard
2. Products → Facebook Login → Settings
3. Add **iOS** platform:
   - **Bundle ID**: `com.sendcompany.send_delivery`
   - **App Name**: `SENd`
   - **Class Name**: `com.sendcompany.send_delivery.Runner` (if needed)

### 3.3 Update iOS Minimum Version (if needed)

Edit `/ios/Podfile`:

```ruby
platform :ios, '14.0'  # Facebook requires iOS 12.0+, your current is 14.0 ✓
```

### 3.4 Run iOS Build

```bash
flutter pub get
cd ios && pod deintegrate && pod install && cd ..
flutter clean
flutter run
```

---

## Step 4: Backend Configuration

### 4.1 Strapi Backend Setup

You need to create an endpoint in your Strapi backend at:

```
POST /api/auth/facebook
```

This endpoint should:

1. Accept Facebook credentials:

   ```json
   {
     "facebook_id": "string",
     "email": "string",
     "username": "string",
     "name": "string",
     "picture": "string (URL)",
     "facebook_token": "string"
   }
   ```

2. Authenticate/Register user with Facebook data
3. Return Strapi JWT and user data:
   ```json
   {
     "jwt": "strapi_jwt_token",
     "user": {
       "data": {
         "id": "user_id",
         "attributes": {
           "email": "user@example.com",
           "username": "username",
           "phone": "+66812345678",
           ...
         }
       }
     }
   }
   ```

### 4.2 Update Backend Service (if needed in your app code)

In `/lib/services/facebook_auth_service.dart`, update:

- Line 9: `_facebookAppId = 'YOUR_FACEBOOK_APP_ID'`
- Line 10: `_facebookAppSecret = 'YOUR_FACEBOOK_APP_SECRET'`
- Line 99: Backend endpoint to match your Strapi setup

---

## Step 5: Using Facebook Login in Your UI

### 5.1 Basic Implementation

In your login screen widget:

```dart
import 'package:send/app/modules/home/controllers/home_controller.dart';
import 'package:get/get.dart';

class LoginScreen extends StatelessWidget {
  final controller = Get.find<HomeController>();

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: () => controller.facebookLogin(),
      child: Text('Login with Facebook'),
    );
  }
}
```

### 5.2 Handling Loading and Errors

```dart
Obx(() {
  if (controller.isLoading.value) {
    return CircularProgressIndicator();
  }

  return Column(
    children: [
      ElevatedButton(
        onPressed: () => controller.facebookLogin(),
        child: Text('Login with Facebook'),
      ),
      if (controller.errorMessage.value.isNotEmpty)
        Text(
          controller.errorMessage.value,
          style: TextStyle(color: Colors.red),
        ),
    ],
  );
})
```

### 5.3 Logout

```dart
// Logout from Facebook (already integrated in your existing logout)
await FacebookAuthService.facebookLogout();
```

---

## Step 6: Testing

### 6.1 Test on Android

```bash
flutter run -d <device_id>
# Click "Login with Facebook" button
# Authenticate with a test account
```

### 6.2 Test on iOS

```bash
flutter run -d <device_id>
# Click "Login with Facebook" button
# Authenticate with a test account
```

### 6.3 Using Test Accounts

1. In Facebook App Dashboard → Roles → Test Users
2. Create a test user
3. Use test user credentials to login

---

## Troubleshooting

### Common Issues

#### 1. "App not set up" Error on Android

**Solution:**

- Verify Key Hash is correctly added to Facebook App settings
- Ensure package name matches `com.sendcompany.send_delivery`
- Regenerate key hash if necessary

#### 2. "Invalid OAuth Redirect URI" Error

**Solution:**

- Ensure Facebook App Domains are correctly configured
- For development: Add localhost and your development server
- For production: Add your production domain

#### 3. iOS: "FBSDK is not initialized" Error

**Solution:**

- Clear iOS build: `rm -rf ios/Pods && cd ios && pod install && cd ..`
- Ensure Info.plist keys are correctly set
- Check FacebookAppID and FacebookClientToken are not empty

#### 4. Login button not appearing

**Solution:**

- Ensure facebook_flutter package version is correct (^2.0.0)
- Run: `flutter pub get`
- Rebuild the app

#### 5. Backend /auth/facebook endpoint not found

**Solution:**

- Ensure Strapi backend has the endpoint configured
- Check Strapi logs for errors
- Verify network requests reach the backend

---

## API Reference

### FacebookAuthService Methods

```dart
// Initialize Facebook SDK
await FacebookAuthService.initialize();

// Facebook Login
final result = await FacebookAuthService.facebookLogin();
// Returns: { 'success': bool, 'jwt': String?, 'user': Map?, 'error': String? }

// Check if user is logged in
final isLoggedIn = await FacebookAuthService.isFacebookLoggedIn();

// Get access token
final token = await FacebookAuthService.getFacebookAccessToken();

// Logout
await FacebookAuthService.facebookLogout();
```

### HomeController Methods

```dart
// Facebook Login (exposed through HomeController)
final success = await homeController.facebookLogin();

// Check loading state
homeController.isLoading.watch(); // Observable

// Check for errors
homeController.errorMessage.watch(); // Observable
```

---

## Security Considerations

1. **Never commit credentials** to version control:

   - Add `strings.xml`, `Info.plist` to `.gitignore` if they contain real credentials
   - Use environment variables or secure storage for production

2. **Use HTTPS** for Facebook login redirects

3. **Validate Facebook tokens** on the backend before storing

4. **Never expose App Secret** in client code

5. **Keep SDK versions updated**:
   ```bash
   flutter pub upgrade facebook_flutter
   ```

---

## Additional Resources

- [Facebook Login Documentation](https://developers.facebook.com/docs/facebook-login)
- [Facebook SDK for Flutter](https://pub.dev/packages/facebook_flutter)
- [Facebook App Settings](https://developers.facebook.com/apps)
- [Flutter Authentication Best Practices](https://flutter.dev/docs/development/data-and-backend/firebase)

---

## Support

If you encounter issues:

1. Check the troubleshooting section above
2. Review Facebook app logs in Developer Dashboard
3. Check Flutter console output for errors
4. Verify all configuration values are correct
5. Ensure network connectivity to Facebook and your backend

---

## Completion Checklist

- [ ] Facebook Developer Account created
- [ ] Facebook App created
- [ ] App ID and Client Token obtained
- [ ] Android strings.xml updated
- [ ] Android Facebook App settings configured
- [ ] iOS Info.plist updated
- [ ] iOS Facebook App settings configured
- [ ] Backend /auth/facebook endpoint created
- [ ] Dependencies installed: `flutter pub get`
- [ ] Android build tested: runs without errors
- [ ] iOS build tested: runs without errors
- [ ] Facebook login tested on Android
- [ ] Facebook login tested on iOS
- [ ] User registration via Facebook works
- [ ] User login via Facebook works
