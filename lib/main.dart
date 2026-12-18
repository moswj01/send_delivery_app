import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter_android/google_maps_flutter_android.dart';
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app/routes/app_pages.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Hide status bar on all pages for iOS only
  if (Platform.isIOS) {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: []);
  }

  // Use Hybrid Composition for Google Maps on Android (more stable, prevents crashes)
  final GoogleMapsFlutterPlatform mapsImplementation =
      GoogleMapsFlutterPlatform.instance;
  if (mapsImplementation is GoogleMapsFlutterAndroid) {
    mapsImplementation.useAndroidViewSurface = true;
  }

  // Core bindings are initialized via GetX bindings on routes

  // Initialize locale data for Thai date formatting (used by DateFormat('..', 'th'))
  await initializeDateFormatting('th', null);

  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('token');

  runApp(
    GetMaterialApp(
      title: "SENd",
      initialRoute: token != null && token.isNotEmpty
          ? '/main-nav'
          : AppPages.INITIAL,
      getPages: AppPages.routes,
      debugShowCheckedModeBanner: false,
    ),
  );
}
