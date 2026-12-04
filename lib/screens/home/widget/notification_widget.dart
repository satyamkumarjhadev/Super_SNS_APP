import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';
import 'package:khujo_app/admin/tickets/admin_tickets_screen.dart';
import 'package:khujo_app/appconstants/appconstants.dart';
import 'package:khujo_app/screens/complaints/customer_tickets_screen.dart';
import 'package:khujo_app/service_provider/screens/complaints/sp_assigned_tickets_screen.dart';
import 'package:timeago/timeago.dart' as timeago;

class NotificationWidget extends StatelessWidget {
  const NotificationWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

    if (currentUserId == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text("Notifications"),
          backgroundColor: Colors.white,
          elevation: 0.5,
        ),
        body: const Center(child: Text("Please sign in to view notifications")),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Text(
          "Notifications",
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 18.sp,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: Colors.black87),
        centerTitle: true,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(currentUserId)
            .snapshots(),
        builder: (context, userSnapshot) {
          final userData =
              userSnapshot.data?.data() as Map<String, dynamic>? ?? {};
          final userType = userData['userType']?.toString() ?? 'Customer';
          final isAdmin = userType.toLowerCase() == 'admin';

          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('notifications')
                .where(
                  'recipientId',
                  whereIn: isAdmin
                      ? ['admin', currentUserId]
                      : [currentUserId],
                )
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Text("Error loading notifications: ${snapshot.error}"),
                );
              }

              final docs = snapshot.data?.docs ?? [];
              if (docs.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: EdgeInsets.all(20.w),
                        decoration: BoxDecoration(
                          color: AppConstants.primaryColor.withOpacity(0.08),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Iconsax.notification_bing,
                          size: 48.sp,
                          color: AppConstants.primaryColor,
                        ),
                      ),
                      SizedBox(height: 16.h),
                      Text(
                        "No Notifications Yet",
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      SizedBox(height: 6.h),
                      Text(
                        "You'll see service updates and ticket alerts here.",
                        style: TextStyle(
                          fontSize: 13.sp,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                );
              }

              // Sort notifications by createdAt descending in-memory
              final sortedDocs = List<QueryDocumentSnapshot>.from(docs);
              sortedDocs.sort((a, b) {
                final aTime =
                    (a.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
                final bTime =
                    (b.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
                if (aTime == null || bTime == null) return 0;
                return bTime.compareTo(aTime);
              });

              return ListView.separated(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
                itemCount: sortedDocs.length,
                separatorBuilder: (_, __) => SizedBox(height: 10.h),
                itemBuilder: (context, index) {
                  final doc = sortedDocs[index];
                  final data = doc.data() as Map<String, dynamic>;
                  final title = data['title'] ?? 'Notification';
                  final body = data['body'] ?? '';
                  final type = data['type'] ?? '';
                  final isRead = data['read'] ?? false;
                  final createdAt =
                      (data['createdAt'] as Timestamp?)?.toDate();

                  return _buildNotificationCard(
                    context: context,
                    docId: doc.id,
                    title: title,
                    body: body,
                    type: type,
                    isRead: isRead,
                    createdAt: createdAt,
                    data: data,
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildNotificationCard({
    required BuildContext context,
    required String docId,
    required String title,
    required String body,
    required String type,
    required bool isRead,
    required DateTime? createdAt,
    required Map<String, dynamic> data,
  }) {
    IconData icon;
    Color iconColor;
    Color iconBg;

    if (type == 'complaint_raised') {
      icon = Iconsax.warning_2;
      iconColor = Colors.purple.shade700;
      iconBg = Colors.purple.shade50;
    } else if (type == 'complaint_assigned') {
      icon = Iconsax.briefcase;
      iconColor = Colors.blue.shade700;
      iconBg = Colors.blue.shade50;
    } else if (type == 'complaint_completed') {
      icon = Iconsax.tick_circle;
      iconColor = Colors.green.shade700;
      iconBg = Colors.green.shade50;
    } else {
      icon = Iconsax.notification;
      iconColor = AppConstants.primaryColor;
      iconBg = AppConstants.primaryColor.withOpacity(0.1);
    }

    return GestureDetector(
      onTap: () async {
        // Mark as read
        if (!isRead) {
          FirebaseFirestore.instance
              .collection('notifications')
              .doc(docId)
              .update({'read': true}).catchError((_) {});
        }

        // Deep-link navigate
        if (type == 'complaint_raised') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AdminTicketsScreen()),
          );
        } else if (type == 'complaint_assigned') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SpAssignedTicketsScreen()),
          );
        } else if (type == 'complaint_completed') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CustomerTicketsScreen()),
          );
        }
      },
      child: Container(
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: isRead ? Colors.white : const Color(0xFFF5F3FF),
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: isRead ? Colors.grey.shade200 : AppConstants.primaryColor.withOpacity(0.3),
            width: isRead ? 1 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: EdgeInsets.all(10.w),
              decoration: BoxDecoration(
                color: iconBg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 20.sp),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: isRead ? FontWeight.w600 : FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                      if (!isRead)
                        Container(
                          width: 8.w,
                          height: 8.w,
                          decoration: const BoxDecoration(
                            color: AppConstants.primaryColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    body,
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: Colors.grey.shade700,
                      height: 1.35,
                    ),
                  ),
                  if (createdAt != null) ...[
                    SizedBox(height: 6.h),
                    Text(
                      timeago.format(createdAt),
                      style: TextStyle(
                        fontSize: 10.sp,
                        color: Colors.grey.shade400,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
