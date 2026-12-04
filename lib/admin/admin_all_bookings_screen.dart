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
import 'package:khujo_app/provider/user_provider.dart';
import 'package:khujo_app/services/notifiction_service.dart';
import 'package:url_launcher/url_launcher.dart';

class AdminAllBookingsScreen extends ConsumerStatefulWidget {
  final String? initialFilter;
  const AdminAllBookingsScreen({super.key, this.initialFilter});

  @override
  ConsumerState<AdminAllBookingsScreen> createState() =>
      _AdminAllBookingsScreenState();
}

class _AdminAllBookingsScreenState
    extends ConsumerState<AdminAllBookingsScreen> {
  final List<String> _tabs = [
    "All",
    "Pending Assignment",
    "Assigned",
    "In Progress",
    "Completed",
    "Cancelled",
  ];

  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    if (widget.initialFilter != null) {
      final idx = _tabs.indexOf(widget.initialFilter!);
      if (idx != -1) {
        _selectedIndex = idx;
      }
    }
  }

  // Filter helper
  List<ComplaintModel> _filterBookings(
      String tab, List<ComplaintModel> all) {
    switch (tab) {
      case "Pending Assignment":
        return all
            .where((t) =>
                t.status == 'pending_assignment' || t.status == 'pending')
            .toList();
      case "Assigned":
        return all.where((t) => t.status == 'assigned').toList();
      case "In Progress":
        return all
            .where((t) =>
                t.status == 'in_progress' || t.status == 'accepted')
            .toList();
      case "Completed":
        return all
            .where((t) =>
                t.status == 'resolved' || t.status == 'completed')
            .toList();
      case "Cancelled":
        return all
            .where((t) =>
                t.status == 'cancelled' ||
                t.status == 'canceled' ||
                t.status == 'rejected')
            .toList();
      case "All":
      default:
        return all;
    }
  }

  int _getCount(String tab, List<ComplaintModel> all) {
    return _filterBookings(tab, all).length;
  }

  // Quick Assign Provider Sheet
  void _openQuickAssignSheet(ComplaintModel ticket) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.65,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          expand: false,
          builder: (_, scrollController) {
            final providersAsync = ref.watch(allServiceProvidersProvider);

            return Column(
              children: [
                Container(
                  margin: EdgeInsets.symmetric(vertical: 10.h),
                  width: 40.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                ),
                Padding(
                  padding:
                      EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                  child: Row(
                    children: [
                      Icon(Iconsax.user_tag, color: AppConstants.primaryColor),
                      SizedBox(width: 8.w),
                      Text(
                        "Assign Service Provider",
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.w),
                  child: Text(
                    "Select an approved technician for Ticket #${ticket.complaintId.length > 6 ? ticket.complaintId.substring(0, 6).toUpperCase() : ticket.complaintId}",
                    style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade600),
                  ),
                ),
                const Divider(),
                Expanded(
                  child: providersAsync.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (err, _) => Center(child: Text("Error: $err")),
                    data: (providers) {
                      final approvedList = providers
                          .where((p) => p.isApprovedByAdmin == true)
                          .toList();

                      if (approvedList.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: EdgeInsets.all(20.w),
                            child: Text(
                              "No approved Service Providers available.\nPlease approve technicians in the Approvals tab.",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13.sp,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ),
                        );
                      }

                      return ListView.separated(
                        controller: scrollController,
                        itemCount: approvedList.length,
                        separatorBuilder: (_, __) =>
                            const Divider(height: 1),
                        itemBuilder: (context, idx) {
                          final sp = approvedList[idx];
                          final isCurrent =
                              sp.uid == ticket.assignedProviderId;

                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: AppConstants.primaryColor
                                  .withOpacity(0.12),
                              backgroundImage: sp.userImage.isNotEmpty
                                  ? NetworkImage(sp.userImage)
                                  : null,
                              child: sp.userImage.isEmpty
                                  ? Text(
                                      sp.name.isNotEmpty
                                          ? sp.name[0].toUpperCase()
                                          : 'P',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: AppConstants.primaryColor,
                                      ),
                                    )
                                  : null,
                            ),
                            title: Text(
                              sp.name,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14.sp,
                              ),
                            ),
                            subtitle: Text(
                              "Area: ${sp.serviceArea.isNotEmpty ? sp.serviceArea : 'All Radius'} • ${sp.phoneNumber}",
                              style: TextStyle(fontSize: 12.sp),
                            ),
                            trailing: isCurrent
                                ? const Chip(
                                    label: Text("Assigned",
                                        style: TextStyle(color: Colors.white)),
                                    backgroundColor: Colors.green,
                                  )
                                : ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppConstants.primaryColor,
                                      visualDensity: VisualDensity.compact,
                                      padding: EdgeInsets.symmetric(
                                          horizontal: 12.w),
                                    ),
                                    onPressed: () async {
                                      Navigator.pop(ctx);
                                      try {
                                        await ref
                                            .read(complaintRepositoryProvider)
                                            .assignComplaintToProvider(
                                              complaintId: ticket.complaintId,
                                              providerId: sp.uid,
                                              providerName: sp.name,
                                              providerPhone: sp.phoneNumber,
                                            );

                                        // Push notification to SP
                                        await NotificationService
                                            .notifyProviderOnAssignment(
                                          providerId: sp.uid,
                                          complaintId: ticket.complaintId,
                                          productName: ticket.productName,
                                          serviceType: ticket.serviceType,
                                          locationArea: ticket.locationArea,
                                        );

                                        if (!mounted) return;
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                                "Ticket assigned to ${sp.name}"),
                                            backgroundColor: Colors.green,
                                          ),
                                        );
                                      } catch (e) {
                                        if (!mounted) return;
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                              content:
                                                  Text("Failed to assign: $e")),
                                        );
                                      }
                                    },
                                    child: const Text("Assign",
                                        style: TextStyle(color: Colors.white)),
                                  ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final complaintsAsync = ref.watch(adminComplaintsProvider('all'));

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        centerTitle: true,
        title: Text(
          "All System Bookings",
          style: TextStyle(
            color: Colors.black87,
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: complaintsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: EdgeInsets.all(24.w),
            child: Text(
              "Error loading bookings: $err",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.red, fontSize: 14.sp),
            ),
          ),
        ),
        data: (allBookings) {
          final selectedTab = _tabs[_selectedIndex];
          final filteredList = _filterBookings(selectedTab, allBookings);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 12.h),

              // Filter Tabs (Horizontal Scrollable)
              SizedBox(
                height: 44.h,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(horizontal: 14.w),
                  itemCount: _tabs.length,
                  itemBuilder: (context, index) {
                    final tabName = _tabs[index];
                    final isSelected = _selectedIndex == index;
                    final count = _getCount(tabName, allBookings);

                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedIndex = index;
                        });
                      },
                      child: Container(
                        margin: EdgeInsets.only(right: 8.w),
                        padding: EdgeInsets.symmetric(
                            horizontal: 14.w, vertical: 8.h),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppConstants.primaryColor
                              : Colors.white,
                          borderRadius: BorderRadius.circular(22.r),
                          border: Border.all(
                            color: isSelected
                                ? AppConstants.primaryColor
                                : Colors.grey.shade300,
                            width: 1,
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: AppConstants.primaryColor
                                        .withOpacity(0.3),
                                    blurRadius: 6,
                                    offset: const Offset(0, 3),
                                  ),
                                ]
                              : [],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              tabName,
                              style: TextStyle(
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                                fontSize: 13.sp,
                                color: isSelected
                                    ? Colors.white
                                    : Colors.grey.shade800,
                              ),
                            ),
                            SizedBox(width: 6.w),
                            Container(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 6.w, vertical: 2.h),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? Colors.white.withOpacity(0.25)
                                    : Colors.grey.shade200,
                                borderRadius: BorderRadius.circular(10.r),
                              ),
                              child: Text(
                                "$count",
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.bold,
                                  color: isSelected
                                      ? Colors.white
                                      : Colors.grey.shade700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              SizedBox(height: 12.h),

              // Bookings List
              Expanded(
                child: filteredList.isEmpty
                    ? _buildEmptyState(selectedTab)
                    : RefreshIndicator(
                        onRefresh: () async {
                          ref.invalidate(adminComplaintsProvider('all'));
                        },
                        child: ListView.builder(
                          padding: EdgeInsets.only(
                            left: 16.w,
                            right: 16.w,
                            top: 4.h,
                            bottom: 24.h,
                          ),
                          itemCount: filteredList.length,
                          itemBuilder: (context, index) {
                            final booking = filteredList[index];
                            return _buildBookingCard(booking);
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  // -------------------------------------------------------------
  // EMPTY STATE
  // -------------------------------------------------------------
  Widget _buildEmptyState(String tab) {
    return Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(28.w),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 80.w,
                height: 80.h,
                decoration: BoxDecoration(
                  color: AppConstants.primaryColor.withOpacity(0.08),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Iconsax.calendar_remove,
                  size: 40.sp,
                  color: AppConstants.primaryColor,
                ),
              ),
              SizedBox(height: 16.h),
              Text(
                "No $tab Bookings",
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              SizedBox(height: 8.h),
              Text(
                "There are currently no customer service bookings in this category.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.sp,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // BOOKING CARD
  // -------------------------------------------------------------
  Widget _buildBookingCard(ComplaintModel b) {
    Color statusColor;
    String statusTitle;
    IconData statusIcon;

    switch (b.status) {
      case 'assigned':
        statusColor = const Color(0xFF1E88E5);
        statusTitle = "ASSIGNED";
        statusIcon = Icons.person_pin_circle_rounded;
        break;
      case 'in_progress':
      case 'accepted':
        statusColor = const Color(0xFF8E24AA);
        statusTitle = "IN PROGRESS";
        statusIcon = Icons.build_rounded;
        break;
      case 'resolved':
      case 'completed':
        statusColor = const Color(0xFF2E7D32);
        statusTitle = "COMPLETED";
        statusIcon = Icons.check_circle_rounded;
        break;
      case 'cancelled':
      case 'canceled':
      case 'rejected':
        statusColor = Colors.grey.shade700;
        statusTitle = "CANCELLED";
        statusIcon = Icons.cancel_outlined;
        break;
      case 'pending_assignment':
      default:
        statusColor = const Color(0xFFF57C00);
        statusTitle = "PENDING ASSIGNMENT";
        statusIcon = Icons.schedule_rounded;
        break;
    }

    final code = b.complaintId.length > 6
        ? b.complaintId.substring(0, 6).toUpperCase()
        : b.complaintId.toUpperCase();
    final dateStr =
        DateFormat("dd MMM yyyy, hh:mm a").format(b.createdAt);
    final isUnassigned =
        b.status == 'pending_assignment' || b.assignedProviderId.isEmpty;

    return Container(
      margin: EdgeInsets.only(bottom: 14.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(
          color: isUnassigned
              ? Colors.amber.shade300
              : Colors.grey.shade200,
          width: isUnassigned ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14.r),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AdminTicketDetailScreen(ticket: b),
              ),
            );
          },
          child: Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top: ID & Status
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 8.w, vertical: 4.h),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(6.r),
                      ),
                      child: Text(
                        "#$code",
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 10.w, vertical: 4.h),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(8.r),
                        border: Border.all(
                          color: statusColor.withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(statusIcon, size: 12.sp, color: statusColor),
                          SizedBox(width: 4.w),
                          Text(
                            statusTitle,
                            style: TextStyle(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.bold,
                              color: statusColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                SizedBox(height: 12.h),

                // Product & Service Type
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44.w,
                      height: 44.h,
                      decoration: BoxDecoration(
                        color: AppConstants.primaryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Icon(
                        Icons.handyman_rounded,
                        color: AppConstants.primaryColor,
                        size: 22.sp,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "${b.productName} • ${b.brandName}",
                            style: TextStyle(
                              fontSize: 15.sp,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: 4.h),
                          Row(
                            children: [
                              Container(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 6.w, vertical: 2.h),
                                decoration: BoxDecoration(
                                  color: Colors.blue.shade50,
                                  borderRadius: BorderRadius.circular(4.r),
                                ),
                                child: Text(
                                  b.serviceType,
                                  style: TextStyle(
                                    fontSize: 11.sp,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.blue.shade800,
                                  ),
                                ),
                              ),
                              if (b.modelNo.isNotEmpty) ...[
                                SizedBox(width: 6.w),
                                Expanded(
                                  child: Text(
                                    "Model: ${b.modelNo}",
                                    style: TextStyle(
                                      fontSize: 11.sp,
                                      color: Colors.grey.shade600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                SizedBox(height: 12.h),

                // Customer Info Card with direct call
                Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF7F8FA),
                    borderRadius: BorderRadius.circular(10.r),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 18.r,
                        backgroundColor: Colors.grey.shade200,
                        child: Icon(Iconsax.user,
                            size: 18.sp, color: Colors.grey.shade700),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              b.customerName,
                              style: TextStyle(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            SizedBox(height: 2.h),
                            Text(
                              b.locationArea.isNotEmpty
                                  ? "📍 ${b.locationArea}"
                                  : (b.customerAddress.isNotEmpty
                                      ? b.customerAddress
                                      : "Location not provided"),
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
                      if (b.customerPhone.isNotEmpty)
                        IconButton(
                          icon: Container(
                            padding: EdgeInsets.all(7.w),
                            decoration: const BoxDecoration(
                              color: Colors.green,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.phone,
                                size: 14.sp, color: Colors.white),
                          ),
                          onPressed: () {
                            launchUrl(Uri.parse("tel:${b.customerPhone}"));
                          },
                        ),
                    ],
                  ),
                ),

                SizedBox(height: 10.h),

                // Technician Assignment Bar
                if (b.assignedProviderId.isNotEmpty)
                  Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: 12.w, vertical: 8.h),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F7FF),
                      borderRadius: BorderRadius.circular(8.r),
                      border: Border.all(color: const Color(0xFFD0E4FA)),
                    ),
                    child: Row(
                      children: [
                        Icon(Iconsax.user_tag,
                            color: Colors.blue.shade900, size: 16.sp),
                        SizedBox(width: 8.w),
                        Expanded(
                          child: Text(
                            "Technician: ${b.assignedProviderName}",
                            style: TextStyle(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue.shade900,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (b.assignedProviderPhone.isNotEmpty)
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.phone,
                                color: Colors.blue, size: 16),
                            onPressed: () {
                              launchUrl(
                                  Uri.parse("tel:${b.assignedProviderPhone}"));
                            },
                          ),
                      ],
                    ),
                  )
                else
                  Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: 12.w, vertical: 8.h),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade50,
                      borderRadius: BorderRadius.circular(8.r),
                      border: Border.all(color: Colors.amber.shade200),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(Iconsax.info_circle,
                                color: Colors.amber.shade900, size: 16.sp),
                            SizedBox(width: 6.w),
                            Text(
                              "Technician Not Assigned",
                              style: TextStyle(
                                fontSize: 12.sp,
                                fontWeight: FontWeight.bold,
                                color: Colors.amber.shade900,
                              ),
                            ),
                          ],
                        ),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppConstants.primaryColor,
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.symmetric(
                                horizontal: 10.w, vertical: 6.h),
                          ),
                          onPressed: () => _openQuickAssignSheet(b),
                          icon: const Icon(Icons.person_add,
                              size: 14, color: Colors.white),
                          label: const Text(
                            "Assign Now",
                            style: TextStyle(
                                color: Colors.white, fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Issue remarks
                if (b.remarks.isNotEmpty) ...[
                  SizedBox(height: 10.h),
                  Container(
                    width: double.infinity,
                    padding:
                        EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(8.r),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Text(
                      "Issue: ${b.remarks}",
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: Colors.grey.shade800,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],

                const Divider(height: 20),

                // Footer: Date & Manage Details
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      dateStr,
                      style: TextStyle(
                        fontSize: 11.sp,
                        color: Colors.grey.shade500,
                      ),
                    ),
                    Text(
                      "Manage Order ➔",
                      style: TextStyle(
                        fontSize: 11.sp,
                        fontWeight: FontWeight.bold,
                        color: AppConstants.primaryColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
