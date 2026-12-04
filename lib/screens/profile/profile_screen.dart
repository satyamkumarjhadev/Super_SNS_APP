import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';
import 'package:khujo_app/admin/admin_all_bookings_screen.dart';
import 'package:khujo_app/admin/admin_users_list_screen.dart';
import 'package:khujo_app/admin/masters/admin_masters_screen.dart';
import 'package:khujo_app/admin/tickets/admin_tickets_screen.dart';
import 'package:khujo_app/appconstants/appconstants.dart';
import 'package:khujo_app/models/user_model.dart';
import 'package:khujo_app/provider/user_provider.dart';
import 'package:khujo_app/repository/helper_repository/helper_repo.dart';
import 'package:khujo_app/screens/complaints/customer_tickets_screen.dart';
import 'package:khujo_app/screens/login/login_screen.dart';
import 'package:khujo_app/screens/profile/address_screen.dart';
import 'package:khujo_app/screens/profile/bookings/bookings_mscreen.dart';
import 'package:khujo_app/screens/profile/edit_profile_screen.dart';
import 'package:khujo_app/screens/profile/help_support_screen.dart';
import 'package:khujo_app/service_provider/screens/complaints/sp_assigned_tickets_screen.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  // Confirm & Logout Dialog
  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.r),
          ),
          title: Row(
            children: [
              Icon(Iconsax.logout, color: Colors.red.shade600, size: 22.sp),
              SizedBox(width: 10.w),
              Text(
                "Sign Out",
                style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: Text(
            "Are you sure you want to sign out of your account?",
            style: TextStyle(fontSize: 14.sp, color: Colors.grey.shade700),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade600,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.r),
                ),
              ),
              onPressed: () async {
                Navigator.pop(ctx);
                try {
                  final authRepo = ref.read(authRepositoryProvider);
                  await authRepo.signOut();
                  if (!mounted) return;
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false,
                  );
                } catch (e) {
                  debugPrint("Signout error: $e");
                }
              },
              child: const Text("Log Out", style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

    if (currentUserId == null) {
      return Scaffold(
        backgroundColor: Colors.grey.shade50,
        body: Center(
          child: ElevatedButton(
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
            child: const Text("Please Sign In"),
          ),
        ),
      );
    }

    final currentUserAsync = ref.watch(userDataProvider(currentUserId));

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        centerTitle: true,
        title: Text(
          "My Profile",
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 18.sp,
          ),
        ),
      ),
      body: currentUserAsync.when(
        data: (user) {
          final role = user.userType.trim().isEmpty ? 'Customer' : user.userType.trim();

          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Profile Header Card
                _buildProfileHeaderCard(user, role),
                SizedBox(height: 16.h),

                // 2. Role-specific activities & features
                _buildRoleFeaturesSection(user, role),
                SizedBox(height: 16.h),

                // 3. Support & Policies
                _buildSupportSection(),
                SizedBox(height: 20.h),

                // 4. Logout Button
                SizedBox(
                  width: double.infinity,
                  height: 50.h,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red.shade600,
                      side: BorderSide(color: Colors.red.shade300, width: 1.2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      backgroundColor: Colors.white,
                    ),
                    onPressed: _showLogoutDialog,
                    icon: const Icon(Iconsax.logout, size: 20),
                    label: Text(
                      "Log Out",
                      style: TextStyle(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 14.h),

                Center(
                  child: Text(
                    "SuperSnS v1.0.0",
                    style: TextStyle(
                      fontSize: 11.sp,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ),
                SizedBox(height: 20.h),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text("Error: $err")),
      ),
    );
  }

  // -------------------------------------------------------------
  // PROFILE HEADER CARD
  // -------------------------------------------------------------
  Widget _buildProfileHeaderCard(UserModel user, String role) {
    Color badgeColor;
    Color badgeTextColor;
    IconData badgeIcon;

    if (role == 'Admin') {
      badgeColor = Colors.purple.shade50;
      badgeTextColor = Colors.purple.shade800;
      badgeIcon = Iconsax.shield_tick;
    } else if (role == 'Service Provider') {
      badgeColor = Colors.teal.shade50;
      badgeTextColor = Colors.teal.shade800;
      badgeIcon = Iconsax.briefcase;
    } else {
      badgeColor = Colors.blue.shade50;
      badgeTextColor = Colors.blue.shade800;
      badgeIcon = Iconsax.user;
    }

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Avatar
              CircleAvatar(
                radius: 34.r,
                backgroundColor: AppConstants.primaryColor.withOpacity(0.12),
                backgroundImage: user.userImage.isNotEmpty
                    ? NetworkImage(user.userImage)
                    : null,
                child: user.userImage.isEmpty
                    ? Text(
                        user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
                        style: TextStyle(
                          fontSize: 26.sp,
                          fontWeight: FontWeight.bold,
                          color: AppConstants.primaryColor,
                        ),
                      )
                    : null,
              ),
              SizedBox(width: 14.w),

              // Name, contact & role
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            user.name.isNotEmpty ? user.name : "User",
                            style: TextStyle(
                              fontSize: 18.sp,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        // Role Badge
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 3.h,
                          ),
                          decoration: BoxDecoration(
                            color: badgeColor,
                            borderRadius: BorderRadius.circular(6.r),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(badgeIcon, size: 12.sp, color: badgeTextColor),
                              SizedBox(width: 4.w),
                              Text(
                                role.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.bold,
                                  color: badgeTextColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 4.h),
                    if (user.email.isNotEmpty)
                      Text(
                        user.email,
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: Colors.grey.shade600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    if (user.phoneNumber.isNotEmpty)
                      Text(
                        user.phoneNumber,
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: Colors.grey.shade600,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),

          const Divider(height: 22),

          // Edit profile row button
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => EditProfileScreen(userData: user),
                ),
              );
            },
            borderRadius: BorderRadius.circular(8.r),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 4.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Iconsax.edit_2, size: 16.sp, color: AppConstants.primaryColor),
                  SizedBox(width: 6.w),
                  Text(
                    "Edit Profile Information",
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                      color: AppConstants.primaryColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // ROLE-SPECIFIC FEATURES SECTION
  // -------------------------------------------------------------
  Widget _buildRoleFeaturesSection(UserModel user, String role) {
    if (role == 'Admin') {
      return _buildSectionContainer(
        title: "Admin Control Center",
        items: [
          _MenuItem(
            icon: Iconsax.ticket,
            title: "Customer Tickets & Complaints",
            subtitle: "Assign complaints to providers",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdminTicketsScreen()),
            ),
          ),
          _MenuItem(
            icon: Iconsax.layer,
            title: "Master Management",
            subtitle: "Manage Products & Brands Master",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdminMastersScreen()),
            ),
          ),
          _MenuItem(
            icon: Iconsax.people,
            title: "Users & Providers Directory",
            subtitle: "View and manage all registered accounts",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdminUsersListScreen()),
            ),
          ),
          _MenuItem(
            icon: Iconsax.calendar_tick,
            title: "All System Bookings",
            subtitle: "Track order status across the platform",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdminAllBookingsScreen()),
            ),
          ),
        ],
      );
    } else if (role == 'Service Provider') {
      return _buildSectionContainer(
        title: "Provider Dashboard",
        items: [
          _MenuItem(
            icon: Iconsax.ticket,
            title: "Assigned Work Orders",
            subtitle: "Review, accept and complete service jobs",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const SpAssignedTicketsScreen(),
              ),
            ),
          ),
          _MenuItem(
            icon: Iconsax.location,
            title: "Service Area & Address",
            subtitle: user.serviceArea.isNotEmpty
                ? user.serviceArea
                : "Configure your operating radius",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => AddressScreen(userData: user)),
            ),
          ),
        ],
      );
    } else {
      // Customer
      return _buildSectionContainer(
        title: "My Activity & Services",
        items: [
          _MenuItem(
            icon: Iconsax.ticket_star,
            title: "My Service Tickets",
            subtitle: "Track complaints and repair status",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const CustomerTicketsScreen(),
              ),
            ),
          ),
          _MenuItem(
            icon: Iconsax.calendar_2,
            title: "My Service Bookings",
            subtitle: "View upcoming and past appointments",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BookingsMscreen(userData: user),
              ),
            ),
          ),
          _MenuItem(
            icon: Iconsax.location,
            title: "Saved Addresses",
            subtitle: user.userAddress.isNotEmpty
                ? user.userAddress
                : "Add your service location",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => AddressScreen(userData: user)),
            ),
          ),
        ],
      );
    }
  }

  // -------------------------------------------------------------
  // SUPPORT & POLICIES SECTION
  // -------------------------------------------------------------
  Widget _buildSupportSection() {
    return _buildSectionContainer(
      title: "Help & Information",
      items: [
        _MenuItem(
          icon: Iconsax.message_question,
          title: "Help & Support",
          subtitle: "Get in touch with customer care",
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => HelpSupportScreen()),
          ),
        ),
        _MenuItem(
          icon: Iconsax.document_text,
          title: "Terms & Conditions",
          onTap: () async {
            try {
              await HelperRepoServices.openTermsAndConditions();
            } catch (_) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Could not open link")),
                );
              }
            }
          },
        ),
        _MenuItem(
          icon: Iconsax.shield_security,
          title: "Privacy Policy",
          onTap: () async {
            try {
              await HelperRepoServices.openPrivacyPolicy();
            } catch (_) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Could not open link")),
                );
              }
            }
          },
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // HELPER CONTAINER
  // -------------------------------------------------------------
  Widget _buildSectionContainer({
    required String title,
    required List<_MenuItem> items,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(left: 4.w, bottom: 8.h),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade700,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16.r),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: items.asMap().entries.map((entry) {
              final idx = entry.key;
              final item = entry.value;
              final isLast = idx == items.length - 1;

              return Column(
                children: [
                  ListTile(
                    onTap: item.onTap,
                    leading: Container(
                      padding: EdgeInsets.all(8.w),
                      decoration: BoxDecoration(
                        color: AppConstants.primaryColor.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Icon(
                        item.icon,
                        color: AppConstants.primaryColor,
                        size: 20.sp,
                      ),
                    ),
                    title: Text(
                      item.title,
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    subtitle: item.subtitle != null
                        ? Text(
                            item.subtitle!,
                            style: TextStyle(
                              fontSize: 11.sp,
                              color: Colors.grey.shade500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          )
                        : null,
                    trailing: Icon(
                      Icons.chevron_right,
                      color: Colors.grey.shade400,
                      size: 20.sp,
                    ),
                  ),
                  if (!isLast)
                    Divider(
                      height: 1,
                      indent: 56.w,
                      color: Colors.grey.shade100,
                    ),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _MenuItem {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  _MenuItem({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
  });
}
