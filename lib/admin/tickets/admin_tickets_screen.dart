import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';
import 'package:intl/intl.dart';
import 'package:khujo_app/admin/tickets/admin_ticket_detail_screen.dart';
import 'package:khujo_app/appconstants/appconstants.dart';
import 'package:khujo_app/models/complaint_model.dart';
import 'package:khujo_app/provider/complaint_provider.dart';

class AdminTicketsScreen extends ConsumerStatefulWidget {
  const AdminTicketsScreen({super.key});

  @override
  ConsumerState<AdminTicketsScreen> createState() => _AdminTicketsScreenState();
}

class _AdminTicketsScreenState extends ConsumerState<AdminTicketsScreen> {
  String _selectedStatus = 'all';

  final List<Map<String, String>> _statusFilters = [
    {'label': 'All Tickets', 'value': 'all'},
    {'label': 'Pending Assignment', 'value': 'pending_assignment'},
    {'label': 'Assigned', 'value': 'assigned'},
    {'label': 'In Progress', 'value': 'in_progress'},
    {'label': 'Resolved', 'value': 'resolved'},
    {'label': 'Cancelled', 'value': 'cancelled'},
  ];

  @override
  Widget build(BuildContext context) {
    final ticketsAsync = ref.watch(adminComplaintsProvider(_selectedStatus));

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        title: Text(
          "Customer Tickets & Complaints",
          style: TextStyle(
            color: Colors.black,
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Column(
        children: [
          // Filter Chips Horizontal List
          Container(
            color: Colors.white,
            padding: EdgeInsets.symmetric(vertical: 8.h),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Row(
                children: _statusFilters.map((item) {
                  final isSelected = _selectedStatus == item['value'];
                  return Padding(
                    padding: EdgeInsets.only(right: 8.w),
                    child: FilterChip(
                      selected: isSelected,
                      label: Text(item['label']!),
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : Colors.black87,
                        fontWeight: FontWeight.w500,
                        fontSize: 12.sp,
                      ),
                      selectedColor: AppConstants.primaryColor,
                      backgroundColor: Colors.grey.shade100,
                      checkmarkColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20.r),
                        side: BorderSide.none,
                      ),
                      onSelected: (_) {
                        setState(() => _selectedStatus = item['value']!);
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // Tickets List
          Expanded(
            child: ticketsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text("Error: $err")),
              data: (tickets) {
                if (tickets.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Iconsax.ticket_expired,
                            size: 48.sp, color: Colors.grey),
                        SizedBox(height: 12.h),
                        Text(
                          "No tickets found.",
                          style: TextStyle(
                            fontSize: 14.sp,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: EdgeInsets.all(16.w),
                  itemCount: tickets.length,
                  itemBuilder: (ctx, index) {
                    final t = tickets[index];
                    return _buildTicketListItem(context, t);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTicketListItem(BuildContext context, ComplaintModel t) {
    Color statusColor;
    String statusTitle;

    switch (t.status) {
      case 'assigned':
        statusColor = Colors.blue;
        statusTitle = "ASSIGNED";
        break;
      case 'in_progress':
        statusColor = Colors.purple;
        statusTitle = "IN PROGRESS";
        break;
      case 'resolved':
        statusColor = Colors.green;
        statusTitle = "RESOLVED";
        break;
      case 'cancelled':
        statusColor = Colors.red;
        statusTitle = "CANCELLED";
        break;
      case 'pending_assignment':
      default:
        statusColor = Colors.orange;
        statusTitle = "UNASSIGNED";
        break;
    }

    final dateStr =
        DateFormat("dd MMM, hh:mm a").format(t.createdAt);

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AdminTicketDetailScreen(ticket: t),
          ),
        );
      },
      child: Container(
        margin: EdgeInsets.only(bottom: 12.h),
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    "${t.productName} • ${t.brandName}",
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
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
            SizedBox(height: 4.h),
            Text(
              "Type: ${t.serviceType}${t.modelNo.isNotEmpty ? ' | Model: ${t.modelNo}' : ''}",
              style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade600),
            ),
            SizedBox(height: 8.h),
            Text(
              t.remarks,
              style: TextStyle(fontSize: 13.sp, color: Colors.black87),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const Divider(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Iconsax.user, size: 14.sp, color: Colors.grey.shade600),
                    SizedBox(width: 4.w),
                    Text(
                      t.customerName,
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade800,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Icon(Iconsax.location,
                        size: 14.sp, color: Colors.grey.shade600),
                    SizedBox(width: 4.w),
                    Text(
                      t.locationArea,
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: Colors.grey.shade800,
                      ),
                    ),
                  ],
                ),
                Text(
                  dateStr,
                  style: TextStyle(
                    fontSize: 11.sp,
                    color: Colors.grey.shade500,
                  ),
                ),
              ],
            ),
            if (t.assignedProviderId.isNotEmpty) ...[
              SizedBox(height: 8.h),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(6.r),
                ),
                child: Row(
                  children: [
                    Icon(Iconsax.user_tag,
                        size: 13.sp, color: Colors.blue.shade800),
                    SizedBox(width: 6.w),
                    Expanded(
                      child: Text(
                        "Assigned to: ${t.assignedProviderName} (${t.assignedProviderPhone})",
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: Colors.blue.shade900,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

