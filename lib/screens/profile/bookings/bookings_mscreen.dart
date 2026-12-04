import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';
import 'package:intl/intl.dart';
import 'package:khujo_app/appconstants/appconstants.dart';
import 'package:khujo_app/models/complaint_model.dart';
import 'package:khujo_app/models/user_model.dart';
import 'package:khujo_app/provider/complaint_provider.dart';
import 'package:khujo_app/screens/complaints/raise_complaint_screen.dart';
import 'package:url_launcher/url_launcher.dart';

class BookingsMscreen extends ConsumerStatefulWidget {
  final UserModel userData;
  const BookingsMscreen({super.key, required this.userData});

  @override
  ConsumerState<BookingsMscreen> createState() => _BookingsMscreenState();
}

class _BookingsMscreenState extends ConsumerState<BookingsMscreen> {
  // Status Filter Tabs
  final List<String> _tabs = [
    "All",
    "Pending",
    "Upcoming",
    "Ongoing",
    "Completed",
    "Rejected",
    "Cancelled",
  ];

  int _selectedIndex = 0;

  // Filter complaints based on tab
  List<ComplaintModel> _filterTickets(
    String tab,
    List<ComplaintModel> allTickets,
  ) {
    switch (tab) {
      case "Pending":
        return allTickets
            .where(
              (t) => t.status == 'pending_assignment' || t.status == 'pending',
            )
            .toList();
      case "Upcoming":
        return allTickets.where((t) => t.status == 'assigned').toList();
      case "Ongoing":
        return allTickets
            .where((t) => t.status == 'in_progress' || t.status == 'accepted')
            .toList();
      case "Completed":
        return allTickets
            .where((t) => t.status == 'resolved' || t.status == 'completed')
            .toList();
      case "Rejected":
        return allTickets.where((t) => t.status == 'rejected').toList();
      case "Cancelled":
        return allTickets
            .where((t) => t.status == 'cancelled' || t.status == 'canceled')
            .toList();
      case "All":
      default:
        return allTickets;
    }
  }

  // Count helper
  int _getCount(String tab, List<ComplaintModel> allTickets) {
    return _filterTickets(tab, allTickets).length;
  }

  @override
  Widget build(BuildContext context) {
    final userId =
        FirebaseAuth.instance.currentUser?.uid ?? widget.userData.uid;
    final complaintsAsync = ref.watch(customerComplaintsProvider(userId));

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        centerTitle: true,
        title: Text(
          "My Service Bookings",
          style: TextStyle(
            color: Colors.black87,
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            tooltip: "Raise Request",
            icon: Icon(
              Iconsax.add_circle,
              color: AppConstants.primaryColor,
              size: 24.sp,
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RaiseComplaintScreen()),
              );
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppConstants.primaryColor,
        elevation: 4,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const RaiseComplaintScreen()),
          );
        },
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text(
          "Raise Service Request",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 13.sp,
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

              // Complaints / Bookings List
              Expanded(
                child: filteredList.isEmpty
                    ? _buildEmptyState(selectedTab)
                    : RefreshIndicator(
                        onRefresh: () async {
                          ref.invalidate(customerComplaintsProvider(userId));
                        },
                        child: ListView.builder(
                          padding: EdgeInsets.only(
                            left: 16.w,
                            right: 16.w,
                            top: 4.h,
                            bottom: 80.h, // Bottom space for FAB
                          ),
                          itemCount: filteredList.length,
                          itemBuilder: (context, index) {
                            final ticket = filteredList[index];
                            return _buildComplaintCard(ticket);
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
        message = "No pending service requests awaiting assignment.";
        icon = Iconsax.clock;
        break;
      case "Upcoming":
        message = "No upcoming service visits scheduled.";
        icon = Iconsax.calendar_1;
        break;
      case "Ongoing":
        message = "No technician jobs currently in progress.";
        icon = Icons.build_rounded;
        break;
      case "Completed":
        message = "You have no completed service bookings yet.";
        icon = Iconsax.verify;
        break;
      case "Rejected":
        message = "No rejected bookings found.";
        icon = Iconsax.close_circle;
        break;
      case "Cancelled":
        message = "No cancelled service requests.";
        icon = Iconsax.slash;
        break;
      case "All":
      default:
        message =
            "You haven't booked any service yet.\nRaise a service ticket whenever you need installation, repair or servicing!";
        icon = Iconsax.ticket_expired;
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
                "No $tab Bookings",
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
              SizedBox(height: 22.h),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppConstants.primaryColor,
                  padding: EdgeInsets.symmetric(
                    horizontal: 20.w,
                    vertical: 12.h,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const RaiseComplaintScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.add, color: Colors.white),
                label: Text(
                  "Raise Service Request",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14.sp,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // COMPLAINT / BOOKING CARD
  // -------------------------------------------------------------
  Widget _buildComplaintCard(ComplaintModel ticket) {
    Color statusColor;
    String statusTitle;
    IconData statusIcon;

    switch (ticket.status) {
      case 'assigned':
        statusColor = const Color(0xFF1E88E5);
        statusTitle = "UPCOMING / ASSIGNED";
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
      case 'rejected':
        statusColor = const Color(0xFFC62828);
        statusTitle = "REJECTED";
        statusIcon = Icons.cancel_rounded;
        break;
      case 'cancelled':
      case 'canceled':
        statusColor = Colors.grey.shade700;
        statusTitle = "CANCELLED";
        statusIcon = Icons.highlight_off_rounded;
        break;
      case 'pending_assignment':
      default:
        statusColor = const Color(0xFFF57C00);
        statusTitle = "UNDER REVIEW";
        statusIcon = Icons.schedule_rounded;
        break;
    }

    final ticketCode = ticket.complaintId.length > 6
        ? ticket.complaintId.substring(0, 6).toUpperCase()
        : ticket.complaintId.toUpperCase();
    final formattedDate = DateFormat(
      "dd MMM yyyy, hh:mm a",
    ).format(ticket.createdAt);

    return Container(
      margin: EdgeInsets.only(bottom: 14.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: Colors.grey.shade200, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14.r),
          onTap: () => _showTicketDetailsBottomSheet(ticket),
          child: Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top row: Ticket code + Status badge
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

                // Product & Service Info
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
                            "${ticket.productName} • ${ticket.brandName}",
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
                                  ticket.serviceType,
                                  style: TextStyle(
                                    fontSize: 11.sp,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.blue.shade800,
                                  ),
                                ),
                              ),
                              if (ticket.modelNo.isNotEmpty) ...[
                                SizedBox(width: 6.w),
                                Expanded(
                                  child: Text(
                                    "Model: ${ticket.modelNo}",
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

                SizedBox(height: 10.h),

                // Issue remarks
                if (ticket.remarks.isNotEmpty) ...[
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
                      ticket.remarks,
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: Colors.grey.shade800,
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  SizedBox(height: 10.h),
                ],

                // Photos Thumbnails
                if (ticket.photoUrls.isNotEmpty) ...[
                  SizedBox(
                    height: 52.h,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: ticket.photoUrls.length,
                      itemBuilder: (ctx, i) {
                        final url = ticket.photoUrls[i];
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
                  SizedBox(height: 10.h),
                ],

                // Assigned Technician Card (if assigned)
                if (ticket.assignedProviderId.isNotEmpty) ...[
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 10.h,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F7FF),
                      borderRadius: BorderRadius.circular(10.r),
                      border: Border.all(color: const Color(0xFFD0E4FA)),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18.r,
                          backgroundColor: AppConstants.primaryColor,
                          child: Icon(
                            Icons.person,
                            size: 18.sp,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Technician: ${ticket.assignedProviderName}",
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue.shade900,
                                ),
                              ),
                              if (ticket.assignedProviderPhone.isNotEmpty)
                                Text(
                                  ticket.assignedProviderPhone,
                                  style: TextStyle(
                                    fontSize: 11.sp,
                                    color: Colors.blue.shade800,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (ticket.assignedProviderPhone.isNotEmpty)
                          IconButton(
                            icon: Container(
                              padding: EdgeInsets.all(6.w),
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
                              launchUrl(
                                Uri.parse(
                                  "tel:${ticket.assignedProviderPhone}",
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                  SizedBox(height: 10.h),
                ],

                // Completion Info if resolved
                if ((ticket.status == 'resolved' ||
                        ticket.status == 'completed') &&
                    ticket.completionNotes.isNotEmpty) ...[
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
                              "Resolution Notes",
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
                          ticket.completionNotes,
                          style: TextStyle(
                            fontSize: 11.sp,
                            color: Colors.green.shade800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 10.h),
                ],

                const Divider(height: 16),

                // Footer: Date & Area + Action
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.access_time_rounded,
                          size: 13.sp,
                          color: Colors.grey.shade500,
                        ),
                        SizedBox(width: 4.w),
                        Text(
                          formattedDate,
                          style: TextStyle(
                            fontSize: 11.sp,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                    if (ticket.status == 'pending_assignment')
                      TextButton(
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 2.h,
                          ),
                          visualDensity: VisualDensity.compact,
                          foregroundColor: Colors.red.shade700,
                        ),
                        onPressed: () => _confirmCancelTicket(ticket),
                        child: Text(
                          "Cancel Request",
                          style: TextStyle(
                            fontSize: 11.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      )
                    else
                      Text(
                        ticket.locationArea.isNotEmpty
                            ? "📍 ${ticket.locationArea}"
                            : "Details ➔",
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
  // CANCEL TICKET DIALOG
  // -------------------------------------------------------------
  void _confirmCancelTicket(ComplaintModel ticket) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14.r),
        ),
        title: const Text("Cancel Service Request?"),
        content: const Text(
          "Are you sure you want to cancel this complaint request? This action cannot be undone.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("No, Keep"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await ref
                    .read(complaintRepositoryProvider)
                    .updateComplaintStatus(
                      complaintId: ticket.complaintId,
                      status: 'cancelled',
                    );
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Service request cancelled"),
                    backgroundColor: Colors.red,
                  ),
                );
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text("Failed to cancel: $e")));
              }
            },
            child: const Text(
              "Yes, Cancel",
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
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
          initialChildSize: 0.75,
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
                        "Ticket #$ticketCode",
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

                  // Product info section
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
                    "Created At",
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
                    "Issue Description / Remarks",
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

                  // Technician info if assigned
                  if (ticket.assignedProviderName.isNotEmpty) ...[
                    SizedBox(height: 16.h),
                    Text(
                      "Assigned Service Technician",
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Container(
                      padding: EdgeInsets.all(12.w),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(10.r),
                        border: Border.all(color: Colors.blue.shade200),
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
                                  ticket.assignedProviderName,
                                  style: TextStyle(
                                    fontSize: 14.sp,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue.shade900,
                                  ),
                                ),
                                if (ticket.assignedProviderPhone.isNotEmpty)
                                  Text(
                                    ticket.assignedProviderPhone,
                                    style: TextStyle(
                                      fontSize: 12.sp,
                                      color: Colors.blue.shade800,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (ticket.assignedProviderPhone.isNotEmpty)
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
                                  Uri.parse(
                                    "tel:${ticket.assignedProviderPhone}",
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                  ],

                  // Completion notes if available
                  if (ticket.completionNotes.isNotEmpty) ...[
                    SizedBox(height: 16.h),
                    Text(
                      "Technician Completion Notes",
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
