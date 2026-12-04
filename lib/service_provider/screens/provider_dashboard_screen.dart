import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';
import 'package:intl/intl.dart';
import 'package:khujo_app/appconstants/appconstants.dart';
import 'package:khujo_app/models/complaint_model.dart';
import 'package:khujo_app/provider/complaint_provider.dart';
import 'package:khujo_app/provider/user_provider.dart';
import 'package:url_launcher/url_launcher.dart';

class ProviderDashboardScreen extends ConsumerWidget {
  final Function(int tabIndex, [String? filter])? onNavigate;
  const ProviderDashboardScreen({super.key, this.onNavigate});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null) {
      return const Scaffold(body: Center(child: Text("Please sign in")));
    }

    final userDataAsync = ref.watch(userDataProvider(currentUserId));
    final ticketsAsync =
        ref.watch(providerAssignedComplaintsProvider(currentUserId));

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(userDataProvider(currentUserId));
            ref.invalidate(providerAssignedComplaintsProvider(currentUserId));
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 14.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── 1. Top Header: Profile & Status ──
                _buildHeader(context, userDataAsync),
                SizedBox(height: 18.h),

                // ── 2. Live KPI Metric Cards ──
                ticketsAsync.when(
                  loading: () => Container(
                    height: 180.h,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16.r),
                    ),
                    child: const Center(child: CircularProgressIndicator()),
                  ),
                  error: (e, _) => Text("Error: $e"),
                  data: (tickets) => _buildKpiGrid(context, tickets),
                ),
                SizedBox(height: 20.h),

                // ── 3. Active Job Spotlight Banner (If any) ──
                ticketsAsync.when(
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (tickets) {
                    final activeJobs = tickets
                        .where((t) =>
                            t.status == 'in_progress' || t.status == 'accepted')
                        .toList();
                    if (activeJobs.isEmpty) return const SizedBox.shrink();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildActiveJobCard(context, activeJobs.first),
                        SizedBox(height: 20.h),
                      ],
                    );
                  },
                ),

                // ── 4. Recent Assigned Work Orders ──
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Recent Work Orders",
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        if (onNavigate != null) {
                          onNavigate!(1, "All");
                        }
                      },
                      child: Text(
                        "View All",
                        style: TextStyle(
                          color: AppConstants.primaryColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 13.sp,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8.h),

                ticketsAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Text("Error: $e"),
                  data: (tickets) {
                    if (tickets.isEmpty) {
                      return Container(
                        padding: EdgeInsets.all(24.w),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14.r),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(Iconsax.clipboard_text,
                                  size: 40.sp, color: Colors.grey.shade400),
                              SizedBox(height: 8.h),
                              Text(
                                "No work orders assigned yet",
                                style: TextStyle(
                                  fontSize: 13.sp,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    final recentList = tickets.take(3).toList();
                    return Column(
                      children: recentList.map((t) {
                        return _buildRecentTicketItem(context, t);
                      }).toList(),
                    );
                  },
                ),
                SizedBox(height: 20.h),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Header ──────────────────────────────────────────────────────────────────
  Widget _buildHeader(BuildContext context, AsyncValue<dynamic> userDataAsync) {
    return userDataAsync.when(
      loading: () => const SizedBox(height: 60),
      error: (_, __) => const SizedBox.shrink(),
      data: (user) {
        final isApproved = user.isApprovedByAdmin == true;

        return Row(
          children: [
            CircleAvatar(
              radius: 26.r,
              backgroundColor: AppConstants.primaryColor.withOpacity(0.12),
              backgroundImage: user.userImage.isNotEmpty
                  ? NetworkImage(user.userImage)
                  : null,
              child: user.userImage.isEmpty
                  ? Text(
                      user.name.isNotEmpty ? user.name[0].toUpperCase() : 'P',
                      style: TextStyle(
                        fontSize: 20.sp,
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
                    "Welcome back,",
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  Text(
                    user.name.isNotEmpty ? user.name : "Service Partner",
                    style: TextStyle(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
              decoration: BoxDecoration(
                color: isApproved
                    ? Colors.green.withOpacity(0.12)
                    : Colors.amber.withOpacity(0.12),
                borderRadius: BorderRadius.circular(20.r),
                border: Border.all(
                  color: isApproved
                      ? Colors.green.withOpacity(0.3)
                      : Colors.amber.withOpacity(0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isApproved ? Icons.verified : Icons.access_time_rounded,
                    size: 13.sp,
                    color: isApproved ? Colors.green : Colors.amber.shade900,
                  ),
                  SizedBox(width: 4.w),
                  Text(
                    isApproved ? "Verified Partner" : "Under Review",
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.bold,
                      color: isApproved ? Colors.green : Colors.amber.shade900,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  // ── KPI Grid ────────────────────────────────────────────────────────────────
  Widget _buildKpiGrid(BuildContext context, List<ComplaintModel> tickets) {
    final pendingCount =
        tickets.where((t) => t.status == 'assigned').length;
    final inProgressCount = tickets
        .where((t) => t.status == 'accepted' || t.status == 'in_progress')
        .length;
    final completedCount = tickets
        .where((t) => t.status == 'resolved' || t.status == 'completed')
        .length;
    final totalCount = tickets.length;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildKpiCard(
                title: "Pending Orders",
                subtitle: "Awaiting action",
                count: pendingCount,
                color: const Color(0xFFE65100),
                icon: Iconsax.clock,
                onTap: () {
                  if (onNavigate != null) onNavigate!(1, "Pending");
                },
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: _buildKpiCard(
                title: "In Progress",
                subtitle: "Active jobs",
                count: inProgressCount,
                color: const Color(0xFF8E24AA),
                icon: Icons.build_rounded,
                onTap: () {
                  if (onNavigate != null) onNavigate!(1, "In Progress");
                },
              ),
            ),
          ],
        ),
        SizedBox(height: 12.h),
        Row(
          children: [
            Expanded(
              child: _buildKpiCard(
                title: "Completed Jobs",
                subtitle: "Resolved orders",
                count: completedCount,
                color: const Color(0xFF2E7D32),
                icon: Iconsax.verify,
                onTap: () {
                  if (onNavigate != null) onNavigate!(1, "Completed");
                },
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: _buildKpiCard(
                title: "Total Orders",
                subtitle: "All assignments",
                count: totalCount,
                color: AppConstants.primaryColor,
                icon: Iconsax.clipboard_text,
                onTap: () {
                  if (onNavigate != null) onNavigate!(1, "All");
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildKpiCard({
    required String title,
    required String subtitle,
    required int count,
    required Color color,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: Colors.grey.shade200, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16.r),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(14.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: EdgeInsets.all(8.w),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Icon(icon, color: color, size: 20.sp),
                    ),
                    Text(
                      "$count",
                      style: TextStyle(
                        fontSize: 22.sp,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12.h),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11.sp,
                    color: Colors.grey.shade500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Active Job Spotlight ─────────────────────────────────────────────────────
  Widget _buildActiveJobCard(BuildContext context, ComplaintModel ticket) {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppConstants.primaryColor,
            AppConstants.primaryColor.withOpacity(0.85),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: AppConstants.primaryColor.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(6.r),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.flash_on,
                        color: Colors.amberAccent, size: 14),
                    SizedBox(width: 4.w),
                    Text(
                      "ACTIVE JOB IN PROGRESS",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 10.sp,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (ticket.customerPhone.isNotEmpty)
                IconButton(
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white,
                    padding: EdgeInsets.all(6.w),
                  ),
                  icon: const Icon(Icons.phone, color: Colors.green, size: 16),
                  onPressed: () {
                    launchUrl(Uri.parse("tel:${ticket.customerPhone}"));
                  },
                ),
            ],
          ),
          SizedBox(height: 10.h),
          Text(
            "${ticket.productName} • ${ticket.brandName}",
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            "Customer: ${ticket.customerName} • 📍 ${ticket.locationArea.isNotEmpty ? ticket.locationArea : 'On site'}",
            style: TextStyle(
              fontSize: 12.sp,
              color: Colors.white.withOpacity(0.9),
            ),
          ),
          SizedBox(height: 12.h),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppConstants.primaryColor,
                padding: EdgeInsets.symmetric(vertical: 10.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.r),
                ),
              ),
              onPressed: () {
                if (onNavigate != null) {
                  onNavigate!(1, "In Progress");
                }
              },
              child: Text(
                "Go to Active Job",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13.sp,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Recent Ticket Item ───────────────────────────────────────────────────────
  Widget _buildRecentTicketItem(BuildContext context, ComplaintModel ticket) {
    Color statusColor;
    String statusTitle;

    switch (ticket.status) {
      case 'assigned':
        statusColor = const Color(0xFFE65100);
        statusTitle = "PENDING";
        break;
      case 'accepted':
      case 'in_progress':
        statusColor = const Color(0xFF8E24AA);
        statusTitle = "IN PROGRESS";
        break;
      case 'resolved':
      case 'completed':
        statusColor = const Color(0xFF2E7D32);
        statusTitle = "COMPLETED";
        break;
      default:
        statusColor = Colors.grey.shade700;
        statusTitle = ticket.status.toUpperCase();
        break;
    }

    final dateStr = DateFormat("dd MMM, hh:mm a").format(ticket.createdAt);

    return Container(
      margin: EdgeInsets.only(bottom: 10.h),
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            width: 40.w,
            height: 40.h,
            decoration: BoxDecoration(
              color: AppConstants.primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: Icon(Icons.handyman_rounded,
                color: AppConstants.primaryColor, size: 20.sp),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "${ticket.productName} • ${ticket.brandName}",
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: 2.h),
                Text(
                  "Customer: ${ticket.customerName} • $dateStr",
                  style: TextStyle(
                    fontSize: 11.sp,
                    color: Colors.grey.shade600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          SizedBox(width: 6.w),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(6.r),
            ),
            child: Text(
              statusTitle,
              style: TextStyle(
                fontSize: 10.sp,
                fontWeight: FontWeight.bold,
                color: statusColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

