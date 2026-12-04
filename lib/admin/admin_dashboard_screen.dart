import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';
import 'package:intl/intl.dart';
import 'package:khujo_app/admin/tickets/admin_ticket_detail_screen.dart';
import 'package:khujo_app/appconstants/appconstants.dart';
import 'package:khujo_app/models/complaint_model.dart';
import 'package:khujo_app/models/user_model.dart';
import 'package:khujo_app/provider/complaint_provider.dart';
import 'package:khujo_app/provider/master_provider.dart';
import 'package:khujo_app/provider/user_provider.dart';

class AdminDashboardScreen extends ConsumerWidget {
  final Function(int tabIndex, [String? filter]) onNavigate;
  const AdminDashboardScreen({super.key, required this.onNavigate});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = FirebaseAuth.instance.currentUser;
    final allComplaintsAsync = ref.watch(adminComplaintsProvider('all'));
    final allProvidersAsync = ref.watch(allServiceProvidersProvider);
    final allUsersAsync = ref.watch(allUsersProvider(null));
    final activeProductsAsync = ref.watch(activeProductsMasterProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(adminComplaintsProvider('all'));
            ref.invalidate(allServiceProvidersProvider);
            ref.invalidate(allUsersProvider(null));
            ref.invalidate(activeProductsMasterProvider);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 14.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── 1. Top Header: Admin Command Center ──
                _buildHeader(user?.email ?? "admin@supersns.com"),
                SizedBox(height: 18.h),

                // ── 2. Urgent Action Banners ──
                allComplaintsAsync.when(
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (complaints) {
                    final unassigned = complaints
                        .where(
                          (c) =>
                              c.status == 'pending_assignment' ||
                              c.assignedProviderId.isEmpty,
                        )
                        .toList();

                    if (unassigned.isEmpty) return const SizedBox.shrink();

                    return Column(
                      children: [
                        _buildUrgentBanner(
                          icon: Iconsax.warning_2,
                          color: const Color(0xFFF57C00),
                          title:
                              "${unassigned.length} Booking(s) Need Technician Assignment",
                          subtitle:
                              "Customers have raised service requests waiting for technician allocation.",
                          actionLabel: "Assign Now",
                          onTap: () => onNavigate(1, "Pending Assignment"),
                        ),
                        SizedBox(height: 14.h),
                      ],
                    );
                  },
                ),

                allProvidersAsync.when(
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (providers) {
                    final pending = providers
                        .where((p) => p.approvalStatus == 'pending')
                        .toList();

                    if (pending.isEmpty) return const SizedBox.shrink();

                    return Column(
                      children: [
                        _buildUrgentBanner(
                          icon: Iconsax.shield_tick,
                          color: const Color(0xFF1E88E5),
                          title:
                              "${pending.length} Service Provider Application(s) Pending",
                          subtitle:
                              "Verify business details, GSTIN and approve technicians.",
                          actionLabel: "Review & Approve",
                          onTap: () => onNavigate(2),
                        ),
                        SizedBox(height: 14.h),
                      ],
                    );
                  },
                ),

                // ── 3. Live KPI Metric Cards Grid ──
                _buildKpiMetrics(
                  allComplaintsAsync,
                  allProvidersAsync,
                  allUsersAsync,
                  activeProductsAsync,
                ),
                SizedBox(height: 22.h),

                // ── 4. Quick Navigation Tools ──
                Text(
                  "Management Tools",
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                SizedBox(height: 10.h),
                _buildToolsGrid(),
                SizedBox(height: 22.h),

                // ── 5. Recent Service Bookings Feed ──
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Recent Service Bookings",
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    TextButton(
                      onPressed: () => onNavigate(1, "All"),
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

                allComplaintsAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Text("Error: $e"),
                  data: (complaints) {
                    if (complaints.isEmpty) {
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
                              Icon(
                                Iconsax.calendar_remove,
                                size: 40.sp,
                                color: Colors.grey.shade400,
                              ),
                              SizedBox(height: 8.h),
                              Text(
                                "No customer service bookings yet",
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

                    final recentList = complaints.take(4).toList();
                    return Column(
                      children: recentList.map((ticket) {
                        return _buildRecentBookingItem(context, ticket);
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
  Widget _buildHeader(String adminEmail) {
    return Row(
      children: [
        CircleAvatar(
          radius: 26.r,
          backgroundColor: AppConstants.primaryColor,
          child: const Icon(
            Icons.admin_panel_settings,
            color: Colors.white,
            size: 28,
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "SuperSnS Admin Center",
                style: TextStyle(
                  fontSize: 12.sp,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                "Admin Dashboard",
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
          decoration: BoxDecoration(
            color: Colors.purple.shade50,
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(color: Colors.purple.shade200),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Iconsax.shield_tick,
                size: 14.sp,
                color: Colors.purple.shade700,
              ),
              SizedBox(width: 4.w),
              Text(
                "SUPER ADMIN",
                style: TextStyle(
                  fontSize: 10.sp,
                  fontWeight: FontWeight.bold,
                  color: Colors.purple.shade800,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Urgent Action Banner ─────────────────────────────────────────────────────
  Widget _buildUrgentBanner({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required String actionLabel,
    required VoidCallback onTap,
  }) {
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: color.withOpacity(0.3), width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(8.w),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 22.sp),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                    color: Colors.grey.shade700,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: color,
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
              visualDensity: VisualDensity.compact,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8.r),
              ),
            ),
            onPressed: onTap,
            child: Text(
              actionLabel,
              style: TextStyle(
                color: Colors.white,
                fontSize: 11.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── KPI Metrics Grid ─────────────────────────────────────────────────────────
  Widget _buildKpiMetrics(
    AsyncValue<List<ComplaintModel>> complaintsAsync,
    AsyncValue<List<UserModel>> providersAsync,
    AsyncValue<List<UserModel>> usersAsync,
    AsyncValue<dynamic> productsAsync,
  ) {
    int totalBookings = 0;
    int unassignedCount = 0;
    int inProgressCount = 0;
    int completedCount = 0;

    complaintsAsync.whenData((list) {
      totalBookings = list.length;
      unassignedCount = list
          .where(
            (t) =>
                t.status == 'pending_assignment' ||
                t.assignedProviderId.isEmpty,
          )
          .length;
      inProgressCount = list
          .where((t) => t.status == 'in_progress' || t.status == 'accepted')
          .length;
      completedCount = list
          .where((t) => t.status == 'resolved' || t.status == 'completed')
          .length;
    });

    int providersCount = 0;
    providersAsync.whenData((list) {
      providersCount = list.length;
    });

    int customersCount = 0;
    usersAsync.whenData((list) {
      customersCount = list.where((u) => u.userType != 'Admin').length;
    });

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildMetricCard(
                title: "Total Bookings",
                count: "$totalBookings",
                color: AppConstants.primaryColor,
                icon: Iconsax.calendar_tick,
                onTap: () => onNavigate(1, "All"),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: _buildMetricCard(
                title: "Unassigned",
                count: "$unassignedCount",
                color: const Color(0xFFF57C00),
                icon: Iconsax.clock,
                highlight: unassignedCount > 0,
                onTap: () => onNavigate(1, "Pending Assignment"),
              ),
            ),
          ],
        ),
        SizedBox(height: 12.h),
        Row(
          children: [
            Expanded(
              child: _buildMetricCard(
                title: "In Progress",
                count: "$inProgressCount",
                color: const Color(0xFF8E24AA),
                icon: Icons.build_rounded,
                onTap: () => onNavigate(1, "In Progress"),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: _buildMetricCard(
                title: "Completed",
                count: "$completedCount",
                color: const Color(0xFF2E7D32),
                icon: Iconsax.verify,
                onTap: () => onNavigate(1, "Completed"),
              ),
            ),
          ],
        ),
        SizedBox(height: 12.h),
        Row(
          children: [
            Expanded(
              child: _buildMetricCard(
                title: "Service Providers",
                count: "$providersCount",
                color: Colors.blue.shade700,
                icon: Iconsax.user_tag,
                onTap: () => onNavigate(2),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: _buildMetricCard(
                title: "Total Customers",
                count: "$customersCount",
                color: Colors.teal.shade700,
                icon: Iconsax.people,
                onTap: () => onNavigate(4),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String count,
    required Color color,
    required IconData icon,
    bool highlight = false,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(
          color: highlight ? color.withOpacity(0.5) : Colors.grey.shade200,
          width: highlight ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14.r),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(14.w),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(8.w),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Icon(icon, color: color, size: 20.sp),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        count,
                        style: TextStyle(
                          fontSize: 20.sp,
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Tools Grid ───────────────────────────────────────────────────────────────
  Widget _buildToolsGrid() {
    final tools = [
      {
        "title": "All Bookings",
        "icon": Iconsax.calendar_tick,
        "color": AppConstants.primaryColor,
        "tab": 1,
      },
      {
        "title": "SP Approvals",
        "icon": Iconsax.shield_tick,
        "color": const Color(0xFF1E88E5),
        "tab": 2,
      },
      {
        "title": "Masters",
        "icon": Iconsax.layer,
        "color": const Color(0xFF8E24AA),
        "tab": 3,
      },
      {
        "title": "User Directory",
        "icon": Iconsax.people,
        "color": Colors.teal.shade700,
        "tab": 4,
      },
    ];

    return Row(
      children: tools.map((tool) {
        final color = tool["color"] as Color;
        return Expanded(
          child: GestureDetector(
            onTap: () => onNavigate(tool["tab"] as int),
            child: Container(
              margin: EdgeInsets.only(right: 8.w),
              padding: EdgeInsets.symmetric(vertical: 14.h),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                children: [
                  Container(
                    padding: EdgeInsets.all(8.w),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      tool["icon"] as IconData,
                      color: color,
                      size: 20.sp,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    tool["title"] as String,
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // ── Recent Booking Item ─────────────────────────────────────────────────────
  Widget _buildRecentBookingItem(BuildContext context, ComplaintModel ticket) {
    Color statusColor;
    String statusTitle;

    switch (ticket.status) {
      case 'assigned':
        statusColor = const Color(0xFF1E88E5);
        statusTitle = "ASSIGNED";
        break;
      case 'in_progress':
      case 'accepted':
        statusColor = const Color(0xFF8E24AA);
        statusTitle = "IN PROGRESS";
        break;
      case 'resolved':
      case 'completed':
        statusColor = const Color(0xFF2E7D32);
        statusTitle = "COMPLETED";
        break;
      case 'cancelled':
      case 'canceled':
      case 'rejected':
        statusColor = Colors.grey.shade700;
        statusTitle = "CANCELLED";
        break;
      case 'pending_assignment':
      default:
        statusColor = const Color(0xFFF57C00);
        statusTitle = "UNASSIGNED";
        break;
    }

    final code = ticket.complaintId.length > 6
        ? ticket.complaintId.substring(0, 6).toUpperCase()
        : ticket.complaintId.toUpperCase();
    final dateStr = DateFormat("dd MMM, hh:mm a").format(ticket.createdAt);

    return Container(
      margin: EdgeInsets.only(bottom: 10.h),
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AdminTicketDetailScreen(ticket: ticket),
              ),
            );
          },
          child: Row(
            children: [
              Container(
                width: 40.w,
                height: 40.h,
                decoration: BoxDecoration(
                  color: AppConstants.primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Icon(
                  Icons.handyman_rounded,
                  color: AppConstants.primaryColor,
                  size: 20.sp,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "#$code • ${ticket.productName} • ${ticket.brandName}",
                      style: TextStyle(
                        fontSize: 13.sp,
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
        ),
      ),
    );
  }
}
