import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';
import 'package:khujo_app/appconstants/appconstants.dart';
import 'package:khujo_app/models/user_model.dart';
import 'package:khujo_app/provider/complaint_provider.dart';
import 'package:khujo_app/provider/user_provider.dart';
import 'package:khujo_app/repository/helper_repository/helper_repo.dart';
import 'package:khujo_app/screens/login/login_screen.dart';
import 'package:khujo_app/screens/profile/address_screen.dart';
import 'package:khujo_app/screens/profile/edit_profile_screen.dart';
import 'package:khujo_app/screens/profile/help_support_screen.dart';
import 'package:khujo_app/service_provider/screens/complaints/sp_assigned_tickets_screen.dart';
import 'package:khujo_app/service_provider/screens/provider_home_screen.dart';

class ProviderProfileScreen extends ConsumerStatefulWidget {
  const ProviderProfileScreen({super.key});

  @override
  ConsumerState<ProviderProfileScreen> createState() =>
      _ProviderProfileScreenState();
}

class _ProviderProfileScreenState
    extends ConsumerState<ProviderProfileScreen> {
  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.r),
          ),
          title: Text(
            "Log Out",
            style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold),
          ),
          content: Text(
            "Are you sure you want to sign out of your partner account?",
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
              child:
                  const Text("Log Out", style: TextStyle(color: Colors.white)),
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
    final ticketsAsync =
        ref.watch(providerAssignedComplaintsProvider(currentUserId));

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
          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Profile Header Card
                _buildProfileHeaderCard(user),
                SizedBox(height: 16.h),

                // 2. Performance Stats Summary Bar
                _buildStatsCard(ticketsAsync),
                SizedBox(height: 16.h),

                // 3. Partner Work Center
                _buildSectionContainer(
                  title: "Partner Work Center",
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
                      icon: Iconsax.category,
                      title: "My Service Offerings",
                      subtitle: "Manage and add your services catalog",
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ProviderHomeScreen(),
                        ),
                      ),
                    ),
                    _MenuItem(
                      icon: Iconsax.location,
                      title: "Service Area & Location",
                      subtitle: user.serviceArea.isNotEmpty
                          ? user.serviceArea
                          : (user.userAddress.isNotEmpty
                              ? user.userAddress
                              : "Configure your operating radius"),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AddressScreen(userData: user),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16.h),

                // 4. Support & Legal
                _buildSectionContainer(
                  title: "Support & Legal",
                  items: [
                    _MenuItem(
                      icon: Iconsax.message_question,
                      title: "Help & Support",
                      subtitle: "Contact admin and customer assistance",
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => HelpSupportScreen(),
                        ),
                      ),
                    ),
                    _MenuItem(
                      icon: Iconsax.document_text,
                      title: "Terms & Conditions",
                      subtitle: "Partner guidelines and policies",
                      onTap: () async {
                        try {
                          await HelperRepoServices.openTermsAndConditions();
                        } catch (_) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Could not open link"),
                              ),
                            );
                          }
                        }
                      },
                    ),
                    _MenuItem(
                      icon: Iconsax.shield_security,
                      title: "Privacy Policy",
                      subtitle: "Data protection and privacy rules",
                      onTap: () async {
                        try {
                          await HelperRepoServices.openPrivacyPolicy();
                        } catch (_) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Could not open link"),
                              ),
                            );
                          }
                        }
                      },
                    ),
                  ],
                ),
                SizedBox(height: 20.h),

                // 5. Logout Button
                SizedBox(
                  width: double.infinity,
                  height: 50.h,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red.shade600,
                      side:
                          BorderSide(color: Colors.red.shade300, width: 1.2),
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
                    "SuperSnS Partner v1.0.0",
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
  Widget _buildProfileHeaderCard(UserModel user) {
    final isApproved = user.isApprovedByAdmin == true;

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
                        user.name.isNotEmpty
                            ? user.name[0].toUpperCase()
                            : 'P',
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
                            user.name.isNotEmpty
                                ? user.name
                                : "Service Partner",
                            style: TextStyle(
                              fontSize: 18.sp,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        // Verification Badge
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 3.h,
                          ),
                          decoration: BoxDecoration(
                            color: isApproved
                                ? Colors.green.shade50
                                : Colors.amber.shade50,
                            borderRadius: BorderRadius.circular(6.r),
                            border: Border.all(
                              color: isApproved
                                  ? Colors.green.shade300
                                  : Colors.amber.shade300,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isApproved
                                    ? Icons.verified
                                    : Icons.access_time_rounded,
                                size: 11.sp,
                                color: isApproved
                                    ? Colors.green.shade800
                                    : Colors.amber.shade900,
                              ),
                              SizedBox(width: 3.w),
                              Text(
                                isApproved ? "VERIFIED" : "PENDING",
                                style: TextStyle(
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.bold,
                                  color: isApproved
                                      ? Colors.green.shade800
                                      : Colors.amber.shade900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 4.h),
                    if (user.phoneNumber.isNotEmpty)
                      Text(
                        user.phoneNumber,
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: Colors.grey.shade600,
                        ),
                      ),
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
                    SizedBox(height: 4.h),
                    Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 8.w, vertical: 2.h),
                      decoration: BoxDecoration(
                        color: Colors.teal.shade50,
                        borderRadius: BorderRadius.circular(4.r),
                      ),
                      child: Text(
                        "SERVICE PROVIDER",
                        style: TextStyle(
                          fontSize: 10.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.teal.shade800,
                          letterSpacing: 0.5,
                        ),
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
                  Icon(Iconsax.edit_2,
                      size: 16.sp, color: AppConstants.primaryColor),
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
  // STATS SUMMARY CARD
  // -------------------------------------------------------------
  Widget _buildStatsCard(AsyncValue<List<dynamic>> ticketsAsync) {
    return ticketsAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (tickets) {
        final total = tickets.length;
        final completed = tickets
            .where((t) => t.status == 'resolved' || t.status == 'completed')
            .length;
        final inProgress = tickets
            .where((t) => t.status == 'in_progress' || t.status == 'accepted')
            .length;

        return Container(
          padding: EdgeInsets.symmetric(vertical: 14.h, horizontal: 10.w),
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
          child: Row(
            children: [
              Expanded(
                child: _buildStatItem(
                  count: "$total",
                  label: "Total Orders",
                  color: AppConstants.primaryColor,
                ),
              ),
              Container(width: 1, height: 32.h, color: Colors.grey.shade200),
              Expanded(
                child: _buildStatItem(
                  count: "$completed",
                  label: "Completed",
                  color: Colors.green.shade700,
                ),
              ),
              Container(width: 1, height: 32.h, color: Colors.grey.shade200),
              Expanded(
                child: _buildStatItem(
                  count: "$inProgress",
                  label: "In Progress",
                  color: Colors.purple.shade700,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatItem({
    required String count,
    required String label,
    required Color color,
  }) {
    return Column(
      children: [
        Text(
          count,
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        SizedBox(height: 2.h),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.sp,
            color: Colors.grey.shade600,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // HELPER SECTION CONTAINER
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
