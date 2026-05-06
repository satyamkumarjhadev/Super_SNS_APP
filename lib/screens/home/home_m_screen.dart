import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';
import 'package:khujo_app/appconstants/appconstants.dart';
import 'package:khujo_app/provider/user_provider.dart';
import 'package:khujo_app/screens/categories/categories_options_screen.dart';
import 'package:khujo_app/screens/home/booking_service/booking_service_screen.dart';
import 'package:khujo_app/screens/home/location_search_screen.dart';
import 'package:khujo_app/screens/home/travel_booking_screen.dart';
import 'package:khujo_app/screens/login/send_otp_screen.dart';
import 'package:khujo_app/screens/profile/profile_screen.dart';

class HomeMScreen extends ConsumerStatefulWidget {
  const HomeMScreen({super.key});

  @override
  ConsumerState<HomeMScreen> createState() => _HomeMScreenState();
}

class _HomeMScreenState extends ConsumerState<HomeMScreen> {
  final List<String> parentCategories = ["Booking Service", "Travel & Market"];
  final List<Widget> screens = [BookingServiceScreen(), TravelBookingScreen()];
  final List<IconData> categoryIcons = [Iconsax.calendar_tick, Iconsax.car];

  int selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser!.uid;
    final currentUserData = ref.watch(userDataProvider(currentUserId));
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F6F6),
      body: Column(
        children: [
          // ── Unified Header ──────────────────────────────────────────────
          Container(
            decoration: BoxDecoration(
              color: AppConstants.primaryColor,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(24.r),
                bottomRight: Radius.circular(24.r),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppConstants.primaryColor.withValues(alpha: 0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                SizedBox(height: size.height * 0.045),
                // Top row: menu + logo/title + notification
                Padding(
                  padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 8.h),
                  child: Row(
                    children: [
                      Builder(
                        builder: (ctx) => GestureDetector(
                          onTap: () => Scaffold.of(ctx).openDrawer(),
                          child: Container(
                            padding: EdgeInsets.all(8.r),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(10.r),
                            ),
                            child: Icon(
                              Icons.menu,
                              color: Colors.white,
                              size: 22.sp,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            "Super SNS",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22.sp,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),
                      // Container(
                      //   padding: EdgeInsets.all(8.r),
                      //   decoration: BoxDecoration(
                      //     color: Colors.white.withValues(alpha: 0.2),
                      //     borderRadius: BorderRadius.circular(10.r),
                      //   ),
                      //   child: Icon(
                      //     Iconsax.notification,
                      //     color: Colors.white,
                      //     size: 22.sp,
                      //   ),
                      // ),
                    ],
                  ),
                ),

                // Location row
                GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => LocationSearchScreen()),
                  ),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 14.h),
                    child: Row(
                      children: [
                        Icon(
                          Icons.location_on,
                          color: Colors.white,
                          size: 18.sp,
                        ),
                        SizedBox(width: 6.w),
                        Expanded(
                          child: currentUserData.when(
                            data: (user) {
                              final parts = user.userAddress.split("-");
                              final main = parts.length >= 2
                                  ? "${parts[0]}- ${parts[1]}"
                                  : parts[0];
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    main,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15.sp,
                                    ),
                                  ),
                                  Text(
                                    user.userAddress,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.8,
                                      ),
                                      fontSize: 11.sp,
                                    ),
                                  ),
                                ],
                              );
                            },
                            loading: () => Text(
                              "Loading location...",
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 13.sp,
                              ),
                            ),
                            error: (_, __) => const SizedBox.shrink(),
                          ),
                        ),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: Colors.white,
                          size: 22.sp,
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: size.height * 0.01),
              ],
            ),
          ),

          SizedBox(height: 16.h),

          // ── Category Tabs ────────────────────────────────────────────────
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            child: Container(
              height: 48.h,
              padding: EdgeInsets.all(4.r),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14.r),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.07),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: List.generate(parentCategories.length, (index) {
                  final isSelected = selectedIndex == index;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => selectedIndex = index),
                      child: AnimatedContainer(
                        padding: EdgeInsets.symmetric(vertical: 5),
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeInOut,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppConstants.primaryColor
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              categoryIcons[index],
                              size: 16.sp,
                              color: isSelected
                                  ? Colors.white
                                  : Colors.grey.shade500,
                            ),
                            SizedBox(width: 6.w),
                            Text(
                              parentCategories[index],
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 15.sp,
                                color: isSelected
                                    ? Colors.white
                                    : Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),

          // ── Screen Content ───────────────────────────────────────────────
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: screens[selectedIndex],
              ),
            ),
          ),
        ],
      ),
      drawer: currentUserData.when(
        data: (user) => _DrawerWidget(ref: ref, currentUserName: user.name),
        loading: () => const SizedBox.shrink(),
        error: (_, __) => const SizedBox.shrink(),
      ),
    );
  }
}

// ── Drawer ───────────────────────────────────────────────────────────────────
class _DrawerWidget extends StatelessWidget {
  final WidgetRef ref;
  final String currentUserName;
  const _DrawerWidget({
    super.key,
    required this.ref,
    required this.currentUserName,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(24.r),
          bottomRight: Radius.circular(24.r),
        ),
      ),
      child: Column(
        children: [
          // Header
          Container(
            width: double.infinity,
            padding: EdgeInsets.only(top: 50.h, bottom: 24.h),
            decoration: BoxDecoration(
              color: AppConstants.primaryColor,
              borderRadius: BorderRadius.only(
                topRight: Radius.circular(24.r),
                bottomLeft: Radius.circular(32.r),
                bottomRight: Radius.circular(32.r),
              ),
            ),
            child: Column(
              children: [
                Container(
                  width: 80.w,
                  height: 80.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      "assets/images/user2.png",
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                SizedBox(height: 12.h),
                Text(
                  currentUserName,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 4.h),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 3.h,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Text(
                    "Member",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: 16.h),

          // Menu Items
          _DrawerItem(
            icon: Iconsax.home_2,
            title: "Home",
            onTap: () => Navigator.pop(context),
          ),
          _DrawerItem(
            icon: Iconsax.profile_circle,
            title: "Profile",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => ProfileScreen()),
            ),
          ),
          _DrawerItem(
            icon: Iconsax.category,
            title: "Categories",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => CategoriesOptionsScreen()),
            ),
          ),

          const Spacer(),

          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            child: Divider(color: Colors.grey.shade200, thickness: 1),
          ),

          _DrawerItem(
            icon: Iconsax.logout,
            title: "Logout",
            iconColor: Colors.redAccent,
            titleColor: Colors.redAccent,
            onTap: () async {
              try {
                final logOutProvider = ref.read(authRepositoryProvider);
                await logOutProvider.signOut();
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => SendOtpScreen()),
                );
              } catch (e) {
                debugPrint("Error during signout: ${e.toString()}");
              }
            },
          ),

          SizedBox(height: 24.h),
        ],
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color? iconColor;
  final Color? titleColor;

  const _DrawerItem({
    required this.icon,
    required this.title,
    required this.onTap,
    this.iconColor,
    this.titleColor,
  });

  @override
  Widget build(BuildContext context) {
    final color = iconColor ?? AppConstants.primaryColor;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 3.h),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
        ),
        leading: Container(
          width: 38.w,
          height: 38.w,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10.r),
          ),
          child: Icon(icon, color: color, size: 20.sp),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 15.sp,
            fontWeight: FontWeight.w600,
            color: titleColor ?? Colors.black87,
          ),
        ),
        trailing: Icon(
          Icons.arrow_forward_ios_rounded,
          size: 14.sp,
          color: Colors.grey.shade400,
        ),
      ),
    );
  }
}
