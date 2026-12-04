import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';
import 'package:intl/intl.dart';
import 'package:khujo_app/appconstants/appconstants.dart';
import 'package:khujo_app/models/complaint_model.dart';
import 'package:khujo_app/provider/complaint_provider.dart';
import 'package:khujo_app/screens/complaints/raise_complaint_screen.dart';
import 'package:url_launcher/url_launcher.dart';

class CustomerTicketsScreen extends ConsumerWidget {
  const CustomerTicketsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text("My Service Tickets")),
        body: const Center(child: Text("Please sign in to view your tickets")),
      );
    }

    final complaintsAsync = ref.watch(customerComplaintsProvider(user.uid));

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        title: Text(
          "My Service Tickets",
          style: TextStyle(
            color: Colors.black,
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppConstants.primaryColor,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const RaiseComplaintScreen()),
          );
        },
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          "Raise Ticket",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: complaintsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text("Error: $e")),
        data: (tickets) {
          if (tickets.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Iconsax.ticket_expired,
                      size: 64.sp, color: Colors.grey),
                  SizedBox(height: 16.h),
                  Text(
                    "No Tickets Raised Yet",
                    style: TextStyle(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    "Need installation, service or repair?\nTap below to raise a complaint.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.sp,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  SizedBox(height: 20.h),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppConstants.primaryColor,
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
                    icon: const Icon(Iconsax.add_circle, color: Colors.white),
                    label: const Text(
                      "Raise Complaint Now",
                      style: TextStyle(color: Colors.white),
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
              return _buildTicketCard(context, t);
            },
          );
        },
      ),
    );
  }

  Widget _buildTicketCard(BuildContext context, ComplaintModel t) {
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
        statusTitle = "UNDER REVIEW";
        break;
    }

    final formattedDate = DateFormat("dd MMM yyyy, hh:mm a").format(t.createdAt);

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
          // Header: Product & Status
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  "${t.productName} • ${t.brandName}",
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(6.r),
                ),
                child: Text(
                  statusTitle,
                  style: TextStyle(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.bold,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 4.h),
          Text(
            "Service: ${t.serviceType}${t.modelNo.isNotEmpty ? ' • Model: ${t.modelNo}' : ''}",
            style: TextStyle(fontSize: 13.sp, color: Colors.grey.shade600),
          ),
          SizedBox(height: 8.h),

          // Remarks
          Text(
            t.remarks,
            style: TextStyle(fontSize: 13.sp, color: Colors.black87),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: 12.h),

          // Attached Photos preview
          if (t.photoUrls.isNotEmpty) ...[
            SizedBox(
              height: 50.h,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: t.photoUrls.length,
                itemBuilder: (ctx, i) {
                  return Container(
                    width: 50.h,
                    margin: EdgeInsets.only(right: 8.w),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6.r),
                      image: DecorationImage(
                        image: NetworkImage(t.photoUrls[i]),
                        fit: BoxFit.cover,
                      ),
                    ),
                  );
                },
              ),
            ),
            SizedBox(height: 10.h),
          ],

          const Divider(height: 16),

          // Assigned Provider details (if assigned)
          if (t.assignedProviderId.isNotEmpty) ...[
            Container(
              padding: EdgeInsets.all(10.w),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Row(
                children: [
                  Icon(Iconsax.user_tag, color: Colors.blue.shade900, size: 20.sp),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Assigned Provider: ${t.assignedProviderName}",
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue.shade900,
                          ),
                        ),
                        if (t.assignedProviderPhone.isNotEmpty)
                          Text(
                            t.assignedProviderPhone,
                            style: TextStyle(
                              fontSize: 12.sp,
                              color: Colors.blue.shade800,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (t.assignedProviderPhone.isNotEmpty)
                    IconButton(
                      icon: const Icon(Iconsax.call, color: Colors.blue),
                      onPressed: () {
                        launchUrl(Uri.parse("tel:${t.assignedProviderPhone}"));
                      },
                    ),
                ],
              ),
            ),
            SizedBox(height: 8.h),
          ],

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
                "Area: ${t.locationArea}",
                style: TextStyle(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey.shade700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

