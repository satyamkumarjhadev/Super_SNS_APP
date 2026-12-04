import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';
import 'package:khujo_app/appconstants/appconstants.dart';
import 'package:khujo_app/provider/user_provider.dart';
import 'package:khujo_app/screens/Wishlist/wishlist_mscreen.dart';
import 'package:khujo_app/screens/home/home_screen.dart';
import 'package:khujo_app/screens/profile/bookings/bookings_mscreen.dart';
import 'package:khujo_app/screens/profile/profile_screen.dart';

class MScreen extends ConsumerStatefulWidget {
  const MScreen({super.key});

  @override
  ConsumerState<MScreen> createState() => _MScreenState();
}

class _MScreenState extends ConsumerState<MScreen> {
  int selectedIndex = 0;

  void onTaped(int index) {
    setState(() {
      selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser!.uid;
    final currentUserAsync = ref.watch(userDataProvider(currentUserId));

    return currentUserAsync.when(
      loading: () => Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text(e.toString()))),
      data: (user) {
        final bookingFavourites = user.bookingFavourites;

        List<Widget> navTabs = [
          const Homecreen(),
          BookingsMscreen(userData: user),
          WishlistMscreen(bookingFavourites: bookingFavourites),
          const ProfileScreen(),
        ];

        final currentTab = selectedIndex >= navTabs.length ? 0 : selectedIndex;

        return Scaffold(
          body: navTabs[currentTab],
          bottomNavigationBar: BottomNavigationBar(
            items: [
              BottomNavigationBarItem(
                icon: Icon(Iconsax.home, size: 24.sp),
                activeIcon: Icon(Iconsax.home_25, size: 24.sp),
                label: "Home",
              ),
              BottomNavigationBarItem(
                icon: Icon(Iconsax.calendar, size: 24.sp),
                activeIcon: Icon(Iconsax.calendar5, size: 24.sp),
                label: "Bookings",
              ),
              BottomNavigationBarItem(
                icon: Icon(Iconsax.heart, size: 24.sp),
                activeIcon: Icon(Iconsax.heart5, size: 24.sp),
                label: "Wishlist",
              ),
              BottomNavigationBarItem(
                icon: Icon(Iconsax.user, size: 24.sp),
                activeIcon: Icon(Iconsax.user, size: 24.sp),
                label: "Profile",
              ),
            ],
            type: BottomNavigationBarType.fixed,
            backgroundColor: Colors.white,
            currentIndex: currentTab,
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
      },
    );
  }
}
