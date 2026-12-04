import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';
import 'package:khujo_app/admin/admin_all_bookings_screen.dart';
import 'package:khujo_app/admin/admin_dashboard_screen.dart';
import 'package:khujo_app/admin/admin_users_list_screen.dart';
import 'package:khujo_app/admin/masters/admin_masters_screen.dart';
import 'package:khujo_app/admin/sp_verification_screen.dart';
import 'package:khujo_app/appconstants/appconstants.dart';
import 'package:khujo_app/models/user_model.dart';
import 'package:khujo_app/provider/complaint_provider.dart';
import 'package:khujo_app/provider/user_provider.dart';
import 'package:khujo_app/screens/login/login_screen.dart';
import 'package:khujo_app/screens/profile/profile_screen.dart';

class AdminMScreen extends ConsumerStatefulWidget {
  const AdminMScreen({super.key});

  @override
  ConsumerState<AdminMScreen> createState() => _AdminMScreenState();
}

class _AdminMScreenState extends ConsumerState<AdminMScreen> {
  int _currentIndex = 0;
  String _activeBookingsFilter = 'All';
  Key _bookingsKey = UniqueKey();

  void _onNavigateFromDashboard(int tabIndex, [String? filter]) {
    setState(() {
      _currentIndex = tabIndex;
      if (filter != null) {
        _activeBookingsFilter = filter;
        _bookingsKey = UniqueKey();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final pendingProviders = ref.watch(pendingServiceProvidersProvider);
    final pendingTicketsAsync = ref.watch(
      adminComplaintsProvider('pending_assignment'),
    );

    int pendingSPCount = 0;
    pendingProviders.whenData((list) {
      pendingSPCount = list.where((p) => p.approvalStatus == 'pending').length;
    });

    int unassignedTicketsCount = 0;
    pendingTicketsAsync.whenData((list) {
      unassignedTicketsCount = list.length;
    });

    final screens = [
      AdminDashboardScreen(onNavigate: _onNavigateFromDashboard),
      AdminAllBookingsScreen(
        key: _bookingsKey,
        initialFilter: _activeBookingsFilter,
      ),
      const AdminApprovalsTab(),
      const AdminMastersScreen(),
      const AdminUsersListScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppConstants.primaryColor,
        unselectedItemColor: Colors.grey.shade500,
        selectedLabelStyle: TextStyle(
          fontSize: 10.sp,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: TextStyle(fontSize: 9.sp),
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Iconsax.home_2),
            activeIcon: Icon(Iconsax.home_25),
            label: "Dashboard",
          ),
          BottomNavigationBarItem(
            icon: Badge(
              isLabelVisible: unassignedTicketsCount > 0,
              label: Text("$unassignedTicketsCount"),
              child: const Icon(Iconsax.calendar_tick),
            ),
            activeIcon: Badge(
              isLabelVisible: unassignedTicketsCount > 0,
              label: Text("$unassignedTicketsCount"),
              child: const Icon(Iconsax.calendar_tick),
            ),
            label: "Bookings",
          ),
          BottomNavigationBarItem(
            icon: Badge(
              isLabelVisible: pendingSPCount > 0,
              label: Text("$pendingSPCount"),
              child: const Icon(Iconsax.shield_tick),
            ),
            activeIcon: Badge(
              isLabelVisible: pendingSPCount > 0,
              label: Text("$pendingSPCount"),
              child: const Icon(Iconsax.shield_tick),
            ),
            label: "Approvals",
          ),
          const BottomNavigationBarItem(
            icon: Icon(Iconsax.layer),
            label: "Masters",
          ),
          const BottomNavigationBarItem(
            icon: Icon(Iconsax.people),
            label: "Users",
          ),
          const BottomNavigationBarItem(
            icon: Icon(Iconsax.setting_2),
            label: "Profile",
          ),
        ],
      ),
    );
  }
}

// -------------------------------------------------------------
// TAB: PENDING SERVICE PROVIDER APPROVALS
// -------------------------------------------------------------
class AdminApprovalsTab extends ConsumerWidget {
  const AdminApprovalsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pendingAsync = ref.watch(pendingServiceProvidersProvider);

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        title: Text(
          "Admin Portal: SP Approvals",
          style: TextStyle(
            color: Colors.black,
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: pendingAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text("Error: $err")),
        data: (providers) {
          final pendingList = providers
              .where((p) => p.approvalStatus == 'pending')
              .toList();

          if (pendingList.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Iconsax.verify,
                    size: 64.sp,
                    color: Colors.green.shade400,
                  ),
                  SizedBox(height: 14.h),
                  Text(
                    "All caught up!",
                    style: TextStyle(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    "There are no pending Service Provider applications.",
                    style: TextStyle(
                      fontSize: 13.sp,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: EdgeInsets.all(16.w),
            itemCount: pendingList.length,
            itemBuilder: (ctx, index) {
              final p = pendingList[index];
              return _buildProviderCard(context, ref, p);
            },
          );
        },
      ),
    );
  }

  Widget _buildProviderCard(
    BuildContext context,
    WidgetRef ref,
    UserModel provider,
  ) {
    return Container(
      margin: EdgeInsets.only(bottom: 14.h),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24.r,
                backgroundColor: AppConstants.primaryColor.withOpacity(0.12),
                backgroundImage: provider.userImage.isNotEmpty
                    ? NetworkImage(provider.userImage)
                    : null,
                child: provider.userImage.isEmpty
                    ? Text(
                        provider.name.isNotEmpty
                            ? provider.name[0].toUpperCase()
                            : 'P',
                        style: TextStyle(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.bold,
                          color: AppConstants.primaryColor,
                        ),
                      )
                    : null,
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      provider.name,
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      provider.phoneNumber,
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(6.r),
                ),
                child: Text(
                  "PENDING",
                  style: TextStyle(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange.shade800,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 20),
          _buildInfoRow(
            Iconsax.location,
            "Service Area",
            provider.serviceArea.isNotEmpty
                ? provider.serviceArea
                : "Not specified",
          ),
          SizedBox(height: 6.h),
          _buildInfoRow(
            Iconsax.category,
            "Service Types",
            provider.serviceTypes.isNotEmpty
                ? provider.serviceTypes.join(", ")
                : "None selected",
          ),
          SizedBox(height: 6.h),
          _buildInfoRow(
            Iconsax.document_text,
            "GST Number",
            provider.gstNumber.isNotEmpty ? provider.gstNumber : "Unregistered",
          ),
          SizedBox(height: 14.h),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                  ),
                  onPressed: () => _confirmAction(
                    context,
                    ref,
                    provider: provider,
                    isApprove: false,
                  ),
                  child: const Text("Reject"),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                  ),
                  onPressed: () => _confirmAction(
                    context,
                    ref,
                    provider: provider,
                    isApprove: true,
                  ),
                  child: const Text(
                    "Approve",
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 14.sp, color: Colors.grey.shade600),
        SizedBox(width: 6.w),
        Text(
          "$label: ",
          style: TextStyle(
            fontSize: 12.sp,
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade700,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(fontSize: 12.sp, color: Colors.black87),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  void _confirmAction(
    BuildContext context,
    WidgetRef ref, {
    required UserModel provider,
    required bool isApprove,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isApprove ? "Approve Service Provider?" : "Reject Service Provider?",
        ),
        content: Text(
          isApprove
              ? "Are you sure you want to approve ${provider.name}? They will be able to receive booking assignments."
              : "Are you sure you want to reject ${provider.name}?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: isApprove ? Colors.green : Colors.red,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                final userRepo = ref.read(userRepositoryProvider);
                await userRepo.updateProviderApprovalStatus(
                  userId: provider.uid,
                  status: isApprove ? 'approved' : 'rejected',
                );

                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      isApprove
                          ? "${provider.name} has been approved!"
                          : "${provider.name} was rejected.",
                    ),
                    backgroundColor: isApprove ? Colors.green : Colors.red,
                  ),
                );
              } catch (e) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text("Error: $e")));
              }
            },
            child: Text(
              isApprove ? "Confirm Approve" : "Confirm Reject",
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
