import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:send/app/services/app_update_service.dart';

import 'main_tab_home.dart';
import 'main_tab_orders.dart';
import 'main_tab_wallet.dart';
import 'main_tab_profile.dart';

class MainNavView extends StatefulWidget {
  const MainNavView({Key? key}) : super(key: key);

  @override
  State<MainNavView> createState() => _MainNavViewState();
}

class _MainNavViewState extends State<MainNavView> {
  int _selectedIndex = 0;

  static final List<Widget> _pages = <Widget>[
    MainTabHome(),
    MainTabOrders(),
    MainTabWallet(),
    MainTabProfile(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  void initState() {
    super.initState();
    // Trigger update check after first frame to ensure a valid context.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // AppUpdateService.checkForStoreUpdate(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      body: _pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        selectedFontSize: 14,
        unselectedFontSize: 13,
        selectedLabelStyle: GoogleFonts.notoSansThai(
          fontWeight: FontWeight.bold,
        ),
        unselectedLabelStyle: GoogleFonts.notoSansThai(),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'หน้าหลัก'),
          BottomNavigationBarItem(
            icon: Icon(Icons.list_alt),
            label: 'คำสั่งซื้อ',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.account_balance_wallet),
            label: 'กระเป๋าตังค์',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'โปรไฟล์'),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.redAccent,
        unselectedItemColor: Colors.grey,
        onTap: _onItemTapped,
      ),
    );
  }
}
