import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';
import 'package:khujo_app/appconstants/appconstants.dart';
import 'package:khujo_app/service_provider/screens/complaints/sp_assigned_tickets_screen.dart';
import 'package:khujo_app/service_provider/screens/profile/provider_profile_screen.dart';
import 'package:khujo_app/service_provider/screens/provider_dashboard_screen.dart';
import 'package:khujo_app/service_provider/screens/provider_home_screen.dart';

class ProviderMScreen extends StatefulWidget {
  final int initialIndex;
  const ProviderMScreen({super.key, this.initialIndex = 0});

  @override
  State<ProviderMScreen> createState() => _ProviderMScreenState();
}

class _ProviderMScreenState extends State<ProviderMScreen> {
  late int selectedIndex;
  String _activeTicketsFilter = 'All';
  Key _ticketsScreenKey = UniqueKey();

  @override
  void initState() {
    super.initState();
    selectedIndex = widget.initialIndex;
  }

  void onTaped(int index) {
    setState(() {
      selectedIndex = index;
    });
  }

  void _onNavigateFromDashboard(int tabIndex, [String? filter]) {
    setState(() {
      selectedIndex = tabIndex;
      if (filter != null) {
        _activeTicketsFilter = filter;
        _ticketsScreenKey = UniqueKey();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    List<Widget> navTabs = [
      ProviderDashboardScreen(
        onNavigate: _onNavigateFromDashboard,
      ),
      SpAssignedTicketsScreen(
        key: _ticketsScreenKey,
        initialTab: _activeTicketsFilter,
      ),
      const ProviderHomeScreen(),
      const ProviderProfileScreen(),
    ];

    return Scaffold(
      body: navTabs[selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        items: [
          BottomNavigationBarItem(
            icon: Icon(Iconsax.home_2, size: 22.sp),
            activeIcon: Icon(Iconsax.home_25, size: 22.sp),
            label: "Dashboard",
          ),
          BottomNavigationBarItem(
            icon: Icon(Iconsax.ticket, size: 22.sp),
            activeIcon: Icon(Iconsax.ticket_star, size: 22.sp),
            label: "Work Orders",
          ),
          BottomNavigationBarItem(
            icon: Icon(Iconsax.category_2, size: 22.sp),
            activeIcon: Icon(Iconsax.category5, size: 22.sp),
            label: "Services",
          ),
          BottomNavigationBarItem(
            icon: Icon(Iconsax.user, size: 22.sp),
            activeIcon: Icon(Iconsax.profile_circle, size: 22.sp),
            label: "Profile",
          ),
        ],
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        currentIndex: selectedIndex,
        selectedItemColor: AppConstants.primaryColor,
        unselectedItemColor: Colors.grey.shade400,
        selectedLabelStyle: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 11.sp,
        ),
        unselectedLabelStyle: TextStyle(fontSize: 11.sp),
        elevation: 12,
        onTap: onTaped,
      ),
    );
  }
}
