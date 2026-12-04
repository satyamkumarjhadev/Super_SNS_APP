import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';
import 'package:intl/intl.dart';
import 'package:khujo_app/appconstants/appconstants.dart';
import 'package:khujo_app/models/complaint_model.dart';
import 'package:khujo_app/provider/complaint_provider.dart';
import 'package:khujo_app/services/notifiction_service.dart';
import 'package:url_launcher/url_launcher.dart';

class SpAssignedTicketsScreen extends ConsumerStatefulWidget {
  final String? initialTab;
  const SpAssignedTicketsScreen({super.key, this.initialTab});

  @override
  ConsumerState<SpAssignedTicketsScreen> createState() =>
      _SpAssignedTicketsScreenState();
}

class _SpAssignedTicketsScreenState
    extends ConsumerState<SpAssignedTicketsScreen> {
  final List<String> _tabs = [
    "All",
    "Pending",
    "In Progress",
    "Completed",
    "Cancelled",
  ];

  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    if (widget.initialTab != null) {
      final idx = _tabs.indexOf(widget.initialTab!);
      if (idx != -1) {
        _selectedIndex = idx;
      }
    }
  }

  // Filter complaints based on tab
  List<ComplaintModel> _filterTickets(
    String tab,
    List<ComplaintModel> allTickets,
  ) {
    switch (tab) {
      case "Pending":
        // Assigned by Admin, waiting for provider to accept or decline
        return allTickets.where((t) => t.status == 'assigned').toList();
      case "In Progress":
        // Accepted or working on-site
        return allTickets
            .where((t) => t.status == 'in_progress' || t.status == 'accepted')
            .toList();
      case "Completed":
        // Successfully resolved / completed
        return allTickets
            .where((t) => t.status == 'resolved' || t.status == 'completed')
            .toList();
      case "Cancelled":
        // Cancelled or declined
        return allTickets
            .where(
              (t) =>
                  t.status == 'cancelled' ||
                  t.status == 'canceled' ||
                  t.status == 'rejected',
            )
            .toList();
      case "All":
      default:
        return allTickets;
    }
  }

  int _getCount(String tab, List<ComplaintModel> allTickets) {
    return _filterTickets(tab, allTickets).length;
  }

  // Decline Dialog
  void _showDeclineDialog(ComplaintModel ticket) {
    final reasonController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14.r),
          ),
          title: Text(
            "Decline Assignment?",
            style: TextStyle(fontSize: 17.sp, fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "This ticket will be sent back to Admin so it can be reassigned to another technician.",
                style: TextStyle(fontSize: 13.sp, color: Colors.grey.shade700),
              ),
              SizedBox(height: 12.h),
              TextField(
                controller: reasonController,
                maxLines: 2,
                decoration: InputDecoration(
                  hintText: "Reason for declining (optional)...",
                  hintStyle: TextStyle(fontSize: 12.sp),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () async {
                Navigator.pop(ctx);
                try {
                  await ref
                      .read(complaintRepositoryProvider)
                      .rejectComplaint(
                        complaintId: ticket.complaintId,
                        reason: reasonController.text.trim(),
                      );
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Ticket declined. Returned to Admin."),
                      backgroundColor: Colors.orange,
                    ),
                  );
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text("Action failed: $e")));
                }
              },
              child: const Text(
                "Confirm Decline",
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }

  // Mark Resolved Dialog
  void _showMarkResolvedDialog(ComplaintModel ticket) {
    final notesController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14.r),
          ),
          title: Text(
            "Complete Service Order",
            style: TextStyle(fontSize: 17.sp, fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Please describe the service / repair work done:",
                style: TextStyle(fontSize: 13.sp, color: Colors.grey.shade700),
              ),
              SizedBox(height: 10.h),
              TextField(
                controller: notesController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: "e.g. Compressor gas refilled, cooling tested OK.",
                  hintStyle: TextStyle(fontSize: 12.sp),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              onPressed: () async {
                Navigator.pop(ctx);
                try {
                  await ref
                      .read(complaintRepositoryProvider)
                      .updateComplaintStatus(
                        complaintId: ticket.complaintId,
                        status: 'resolved',
                        completionNotes: notesController.text.trim(),
                      );

                  // Send Push Notification to Customer
                  await NotificationService.notifyCustomerOnServiceCompleted(
                    customerId: ticket.customerId,
                    complaintId: ticket.complaintId,
                    productName: ticket.productName,
                    providerName: ticket.assignedProviderName.isNotEmpty
                        ? ticket.assignedProviderName
                        : 'Service Technician',
                  );

                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        "Work order marked as Resolved! Customer notified.",
                      ),
                      backgroundColor: Colors.green,
                    ),
                  );
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Error completing ticket: $e")),
                  );
                }
              },
              child: const Text(
                "Mark Resolved",
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text("Work Orders")),
        body: const Center(child: Text("Please sign in to view work orders")),
      );
    }

    final ticketsAsync = ref.watch(
      providerAssignedComplaintsProvider(user.uid),
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        centerTitle: true,
        title: Text(
          "My Work Orders",
          style: TextStyle(
            color: Colors.black87,
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: ticketsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: EdgeInsets.all(24.w),
            child: Text(
              "Error loading work orders: $err",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.red, fontSize: 14.sp),
            ),
          ),
        ),
        data: (allTickets) {
          final selectedTab = _tabs[_selectedIndex];
          final filteredList = _filterTickets(selectedTab, allTickets);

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
                    final count = _getCount(tabName, allTickets);

                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedIndex = index;
                        });
                      },
                      child: Container(
                        margin: EdgeInsets.only(right: 8.w),
                        padding: EdgeInsets.symmetric(
                          horizontal: 14.w,
                          vertical: 8.h,
                        ),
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
                                horizontal: 6.w,
                                vertical: 2.h,
                              ),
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

              // Work Orders List
              Expanded(
                child: filteredList.isEmpty
                    ? _buildEmptyState(selectedTab)
                    : RefreshIndicator(
                        onRefresh: () async {
                          ref.invalidate(
                            providerAssignedComplaintsProvider(user.uid),
                          );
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
                            final ticket = filteredList[index];
                            return _buildProviderTicketCard(ticket);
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
    String message;
    IconData icon;

    switch (tab) {
      case "Pending":
        message = "No new work orders waiting for your acceptance.";
        icon = Iconsax.clock;
        break;
      case "In Progress":
        message = "No service jobs currently active or in progress.";
        icon = Icons.build_rounded;
        break;
      case "Completed":
        message = "You have not completed any work orders yet.";
        icon = Iconsax.verify;
        break;
      case "Cancelled":
        message = "No cancelled or declined orders.";
        icon = Iconsax.close_circle;
        break;
      case "All":
      default:
        message =
            "No work orders assigned to you yet.\nAdmin assignments will appear here automatically.";
        icon = Iconsax.briefcase;
        break;
    }

    return Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(28.w),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 90.w,
                height: 90.h,
                decoration: BoxDecoration(
                  color: AppConstants.primaryColor.withOpacity(0.08),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 44.sp,
                  color: AppConstants.primaryColor,
                ),
              ),
              SizedBox(height: 18.h),
              Text(
                "No $tab Work Orders",
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              SizedBox(height: 8.h),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.sp,
                  color: Colors.grey.shade600,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // TICKET CARD
  // -------------------------------------------------------------
  Widget _buildProviderTicketCard(ComplaintModel t) {
    Color statusColor;
    String statusTitle;
    IconData statusIcon;

    switch (t.status) {
      case 'assigned':
        statusColor = const Color(0xFFE65100);
        statusTitle = "NEW ASSIGNMENT";
        statusIcon = Icons.schedule_rounded;
        break;
      case 'accepted':
        statusColor = const Color(0xFF1E88E5);
        statusTitle = "ACCEPTED";
        statusIcon = Icons.check_circle_outline_rounded;
        break;
      case 'in_progress':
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
      case 'rejected':
      case 'cancelled':
      case 'canceled':
      default:
        statusColor = Colors.grey.shade700;
        statusTitle = t.status.replaceAll('_', ' ').toUpperCase();
        statusIcon = Icons.cancel_outlined;
        break;
    }

    final ticketCode = t.complaintId.length > 6
        ? t.complaintId.substring(0, 6).toUpperCase()
        : t.complaintId.toUpperCase();
    final formattedDate = DateFormat(
      "dd MMM yyyy, hh:mm a",
    ).format(t.createdAt);

    return Container(
      margin: EdgeInsets.only(bottom: 14.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: Colors.grey.shade200, width: 1),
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
          onTap: () => _showTicketDetailsBottomSheet(t),
          child: Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top: Code & Status Badge
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 4.h,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(6.r),
                      ),
                      child: Text(
                        "#$ticketCode",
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
                        horizontal: 10.w,
                        vertical: 4.h,
                      ),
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
                            "${t.productName} • ${t.brandName}",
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
                                  horizontal: 6.w,
                                  vertical: 2.h,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.blue.shade50,
                                  borderRadius: BorderRadius.circular(4.r),
                                ),
                                child: Text(
                                  t.serviceType,
                                  style: TextStyle(
                                    fontSize: 11.sp,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.blue.shade800,
                                  ),
                                ),
                              ),
                              if (t.modelNo.isNotEmpty) ...[
                                SizedBox(width: 6.w),
                                Expanded(
                                  child: Text(
                                    "Model: ${t.modelNo}",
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

                // Customer Info Card with 1-tap call
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 10.h,
                  ),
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
                        child: Icon(
                          Iconsax.user,
                          size: 18.sp,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.customerName,
                              style: TextStyle(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            SizedBox(height: 2.h),
                            Text(
                              t.locationArea.isNotEmpty
                                  ? "📍 ${t.locationArea}"
                                  : (t.customerAddress.isNotEmpty
                                        ? t.customerAddress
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
                      if (t.customerPhone.isNotEmpty)
                        IconButton(
                          icon: Container(
                            padding: EdgeInsets.all(8.w),
                            decoration: const BoxDecoration(
                              color: Colors.green,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.phone,
                              size: 14.sp,
                              color: Colors.white,
                            ),
                          ),
                          onPressed: () {
                            launchUrl(Uri.parse("tel:${t.customerPhone}"));
                          },
                        ),
                    ],
                  ),
                ),

                if (t.customerAddress.isNotEmpty) ...[
                  SizedBox(height: 6.h),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4.w),
                    child: Text(
                      "Address: ${t.customerAddress}",
                      style: TextStyle(
                        fontSize: 11.sp,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ),
                ],

                // Customer Issue Remarks
                if (t.remarks.isNotEmpty) ...[
                  SizedBox(height: 10.h),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 8.h,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(8.r),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Text(
                      "Issue: ${t.remarks}",
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: Colors.grey.shade800,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],

                // Photos Thumbnails
                if (t.photoUrls.isNotEmpty) ...[
                  SizedBox(height: 10.h),
                  SizedBox(
                    height: 52.h,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: t.photoUrls.length,
                      itemBuilder: (ctx, i) {
                        final url = t.photoUrls[i];
                        return GestureDetector(
                          onTap: () => _showFullImage(url),
                          child: Container(
                            width: 52.h,
                            margin: EdgeInsets.only(right: 8.w),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8.r),
                              border: Border.all(color: Colors.grey.shade300),
                              image: DecorationImage(
                                image: NetworkImage(url),
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],

                // Completion notes if resolved
                if ((t.status == 'resolved' || t.status == 'completed') &&
                    t.completionNotes.isNotEmpty) ...[
                  SizedBox(height: 10.h),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 8.h,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(8.r),
                      border: Border.all(color: Colors.green.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.check_circle,
                              size: 14.sp,
                              color: Colors.green.shade700,
                            ),
                            SizedBox(width: 6.w),
                            Text(
                              "Completion Summary",
                              style: TextStyle(
                                fontSize: 11.sp,
                                fontWeight: FontWeight.bold,
                                color: Colors.green.shade900,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          t.completionNotes,
                          style: TextStyle(
                            fontSize: 11.sp,
                            color: Colors.green.shade800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const Divider(height: 20),

                // Lifecycle Action Buttons
                _buildActionButtons(t),

                SizedBox(height: 4.h),

                // Footer Timestamp
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      formattedDate,
                      style: TextStyle(
                        fontSize: 11.sp,
                        color: Colors.grey.shade500,
                      ),
                    ),
                    Text(
                      "Details ➔",
                      style: TextStyle(
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w600,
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

  // -------------------------------------------------------------
  // ACTION BUTTONS PER STATUS
  // -------------------------------------------------------------
  Widget _buildActionButtons(ComplaintModel t) {
    if (t.status == 'assigned') {
      // Step 1: New assignment -> Accept or Decline
      return Column(
        children: [
          Container(
            padding: EdgeInsets.all(8.w),
            margin: EdgeInsets.only(bottom: 10.h),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              borderRadius: BorderRadius.circular(8.r),
              border: Border.all(color: Colors.amber.shade200),
            ),
            child: Row(
              children: [
                Icon(
                  Iconsax.info_circle,
                  color: Colors.amber.shade900,
                  size: 16.sp,
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    "New ticket assigned by Admin. Please accept to proceed.",
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w600,
                      color: Colors.amber.shade900,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                    padding: EdgeInsets.symmetric(vertical: 11.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                  ),
                  onPressed: () => _showDeclineDialog(t),
                  child: const Text("Decline"),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: EdgeInsets.symmetric(vertical: 11.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                  ),
                  onPressed: () async {
                    await ref
                        .read(complaintRepositoryProvider)
                        .acceptComplaint(complaintId: t.complaintId);
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          "Assignment accepted! Moved to In Progress.",
                        ),
                        backgroundColor: Colors.green,
                      ),
                    );
                  },
                  child: const Text(
                    "Accept Job",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
        ],
      );
    } else if (t.status == 'accepted') {
      // Step 2: Accepted -> Start Job or Mark Resolved
      return Column(
        children: [
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppConstants.primaryColor,
                    padding: EdgeInsets.symmetric(vertical: 11.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                  ),
                  onPressed: () async {
                    await ref
                        .read(complaintRepositoryProvider)
                        .updateComplaintStatus(
                          complaintId: t.complaintId,
                          status: 'in_progress',
                        );
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("Service started! Status: In Progress"),
                        backgroundColor: AppConstants.primaryColor,
                      ),
                    );
                  },
                  icon: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                  ),
                  label: const Text(
                    "Start Work",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: EdgeInsets.symmetric(vertical: 11.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                  ),
                  onPressed: () => _showMarkResolvedDialog(t),
                  icon: const Icon(
                    Icons.check_circle_outline,
                    color: Colors.white,
                  ),
                  label: const Text(
                    "Mark Done",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
        ],
      );
    } else if (t.status == 'in_progress') {
      // Step 3: In Progress -> Mark Resolved
      return Column(
        children: [
          Container(
            padding: EdgeInsets.all(8.w),
            margin: EdgeInsets.only(bottom: 10.h),
            decoration: BoxDecoration(
              color: Colors.purple.shade50,
              borderRadius: BorderRadius.circular(8.r),
              border: Border.all(color: Colors.purple.shade200),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.build_rounded,
                  color: Colors.purple.shade900,
                  size: 16.sp,
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    "Service currently in progress. Complete work & submit notes.",
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w600,
                      color: Colors.purple.shade900,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                padding: EdgeInsets.symmetric(vertical: 12.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.r),
                ),
              ),
              onPressed: () => _showMarkResolvedDialog(t),
              icon: const Icon(Icons.check_circle_rounded, color: Colors.white),
              label: const Text(
                "Complete Service (Mark Resolved)",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ),
          SizedBox(height: 10.h),
        ],
      );
    }

    return const SizedBox.shrink();
  }

  // -------------------------------------------------------------
  // FULL IMAGE DIALOG
  // -------------------------------------------------------------
  void _showFullImage(String imageUrl) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.all(12.w),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12.r),
              child: InteractiveViewer(
                child: Image.network(imageUrl, fit: BoxFit.contain),
              ),
            ),
            IconButton(
              icon: const CircleAvatar(
                backgroundColor: Colors.black54,
                child: Icon(Icons.close, color: Colors.white),
              ),
              onPressed: () => Navigator.pop(ctx),
            ),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // TICKET DETAILS BOTTOM SHEET
  // -------------------------------------------------------------
  void _showTicketDetailsBottomSheet(ComplaintModel ticket) {
    final ticketCode = ticket.complaintId.length > 6
        ? ticket.complaintId.substring(0, 6).toUpperCase()
        : ticket.complaintId.toUpperCase();
    final createdDate = DateFormat(
      "dd MMM yyyy, hh:mm a",
    ).format(ticket.createdAt);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.8,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (_, scrollController) {
            return SingleChildScrollView(
              controller: scrollController,
              padding: EdgeInsets.all(20.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40.w,
                      height: 4.h,
                      margin: EdgeInsets.only(bottom: 16.h),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(4.r),
                      ),
                    ),
                  ),

                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Work Order #$ticketCode",
                        style: TextStyle(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 4.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppConstants.primaryColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Text(
                          ticket.status.replaceAll('_', ' ').toUpperCase(),
                          style: TextStyle(
                            fontSize: 11.sp,
                            fontWeight: FontWeight.bold,
                            color: AppConstants.primaryColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 16.h),

                  // Customer details
                  Container(
                    padding: EdgeInsets.all(12.w),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F7FF),
                      borderRadius: BorderRadius.circular(10.r),
                      border: Border.all(color: const Color(0xFFD0E4FA)),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 20.r,
                          backgroundColor: AppConstants.primaryColor,
                          child: Icon(
                            Icons.person,
                            color: Colors.white,
                            size: 20.sp,
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ticket.customerName,
                                style: TextStyle(
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue.shade900,
                                ),
                              ),
                              if (ticket.customerPhone.isNotEmpty)
                                Text(
                                  ticket.customerPhone,
                                  style: TextStyle(
                                    fontSize: 12.sp,
                                    color: Colors.blue.shade800,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (ticket.customerPhone.isNotEmpty)
                          IconButton(
                            icon: const CircleAvatar(
                              backgroundColor: Colors.green,
                              child: Icon(
                                Icons.phone,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                            onPressed: () {
                              launchUrl(
                                Uri.parse("tel:${ticket.customerPhone}"),
                              );
                            },
                          ),
                      ],
                    ),
                  ),

                  SizedBox(height: 16.h),

                  _buildDetailRow(Iconsax.box, "Product", ticket.productName),
                  _buildDetailRow(Iconsax.tag, "Brand", ticket.brandName),
                  if (ticket.modelNo.isNotEmpty)
                    _buildDetailRow(Iconsax.code, "Model No", ticket.modelNo),
                  _buildDetailRow(
                    Icons.build_rounded,
                    "Service Type",
                    ticket.serviceType,
                  ),
                  _buildDetailRow(
                    Iconsax.calendar_1,
                    "Assigned Date",
                    createdDate,
                  ),
                  if (ticket.locationArea.isNotEmpty)
                    _buildDetailRow(
                      Iconsax.location,
                      "Location Area",
                      ticket.locationArea,
                    ),
                  if (ticket.customerAddress.isNotEmpty)
                    _buildDetailRow(
                      Icons.home_outlined,
                      "Address",
                      ticket.customerAddress,
                    ),

                  SizedBox(height: 14.h),
                  const Divider(),
                  SizedBox(height: 10.h),

                  // Remarks
                  Text(
                    "Customer Issue / Remarks",
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(12.w),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Text(
                      ticket.remarks.isNotEmpty
                          ? ticket.remarks
                          : "No remarks provided.",
                      style: TextStyle(fontSize: 13.sp, color: Colors.black87),
                    ),
                  ),

                  // Completion notes if available
                  if (ticket.completionNotes.isNotEmpty) ...[
                    SizedBox(height: 16.h),
                    Text(
                      "Resolution Summary",
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.bold,
                        color: Colors.green.shade900,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(12.w),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(10.r),
                        border: Border.all(color: Colors.green.shade200),
                      ),
                      child: Text(
                        ticket.completionNotes,
                        style: TextStyle(
                          fontSize: 13.sp,
                          color: Colors.green.shade900,
                        ),
                      ),
                    ),
                  ],

                  // Attached Photos
                  if (ticket.photoUrls.isNotEmpty) ...[
                    SizedBox(height: 16.h),
                    Text(
                      "Attached Photos (${ticket.photoUrls.length})",
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    SizedBox(
                      height: 80.h,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: ticket.photoUrls.length,
                        itemBuilder: (context, i) {
                          final photo = ticket.photoUrls[i];
                          return GestureDetector(
                            onTap: () => _showFullImage(photo),
                            child: Container(
                              width: 80.h,
                              margin: EdgeInsets.only(right: 10.w),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8.r),
                                border: Border.all(color: Colors.grey.shade300),
                                image: DecorationImage(
                                  image: NetworkImage(photo),
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],

                  SizedBox(height: 30.h),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16.sp, color: Colors.grey.shade600),
          SizedBox(width: 8.w),
          SizedBox(
            width: 100.w,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13.sp,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13.sp,
                color: Colors.black87,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
