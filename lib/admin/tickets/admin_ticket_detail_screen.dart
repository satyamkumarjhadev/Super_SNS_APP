import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';
import 'package:intl/intl.dart';
import 'package:khujo_app/appconstants/appconstants.dart';
import 'package:khujo_app/models/complaint_model.dart';
import 'package:khujo_app/models/user_model.dart';
import 'package:khujo_app/provider/complaint_provider.dart';
import 'package:khujo_app/provider/user_provider.dart';
import 'package:khujo_app/services/notifiction_service.dart';
import 'package:url_launcher/url_launcher.dart';

class AdminTicketDetailScreen extends ConsumerStatefulWidget {
  final ComplaintModel ticket;
  const AdminTicketDetailScreen({super.key, required this.ticket});

  @override
  ConsumerState<AdminTicketDetailScreen> createState() =>
      _AdminTicketDetailScreenState();
}

class _AdminTicketDetailScreenState
    extends ConsumerState<AdminTicketDetailScreen> {
  late ComplaintModel _ticket;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _ticket = widget.ticket;
  }

  // Open Assign Provider Bottom Sheet
  void _openAssignProviderSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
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
                  padding: EdgeInsets.symmetric(
                    horizontal: 20.w,
                    vertical: 8.h,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Iconsax.user_add,
                        color: AppConstants.primaryColor,
                        size: 22.sp,
                      ),
                      SizedBox(width: 10.w),
                      Text(
                        "Assign Service Provider",
                        style: TextStyle(
                          fontSize: 17.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20.w),
                  child: Text(
                    "Ticket location: ${_ticket.locationArea}",
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ),
                const Divider(),
                Expanded(
                  child: Consumer(
                    builder: (sheetContext, sheetRef, _) {
                      final providersAsync = sheetRef.watch(
                        allServiceProvidersProvider,
                      );

                      return providersAsync.when(
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (e, _) => Center(child: Text("Error: $e")),
                        data: (providers) {
                          if (providers.isEmpty) {
                            return Center(
                              child: Padding(
                                padding: EdgeInsets.all(20.w),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Iconsax.user_remove,
                                      size: 44.sp,
                                      color: Colors.grey,
                                    ),
                                    SizedBox(height: 10.h),
                                    Text(
                                      "No Service Providers Registered Yet",
                                      style: TextStyle(
                                        fontSize: 15.sp,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(height: 6.h),
                                    Text(
                                      "Once a Service Provider registers in the app, they will appear here to be assigned.",
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 12.sp,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }

                          return ListView.builder(
                            controller: scrollController,
                            itemCount: providers.length,
                            itemBuilder: (context, i) {
                              final sp = providers[i];
                              final isSelected =
                                  _ticket.assignedProviderId == sp.uid;
                              final isApproved =
                                  sp.isApprovedByAdmin ||
                                  sp.approvalStatus == 'approved';

                              return Container(
                                margin: EdgeInsets.symmetric(
                                  horizontal: 16.w,
                                  vertical: 6.h,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppConstants.primaryColor.withOpacity(
                                          0.06,
                                        )
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(12.r),
                                  border: Border.all(
                                    color: isSelected
                                        ? AppConstants.primaryColor
                                        : Colors.grey.shade200,
                                  ),
                                ),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: AppConstants.primaryColor
                                        .withOpacity(0.1),
                                    child: Text(
                                      sp.name.isNotEmpty
                                          ? sp.name[0].toUpperCase()
                                          : 'P',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: AppConstants.primaryColor,
                                      ),
                                    ),
                                  ),
                                  title: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          sp.name,
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14.sp,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 6.w,
                                          vertical: 2.h,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isApproved
                                              ? Colors.green.shade50
                                              : Colors.orange.shade50,
                                          borderRadius: BorderRadius.circular(
                                            4.r,
                                          ),
                                        ),
                                        child: Text(
                                          isApproved ? "Approved" : "Pending",
                                          style: TextStyle(
                                            fontSize: 9.sp,
                                            fontWeight: FontWeight.bold,
                                            color: isApproved
                                                ? Colors.green.shade800
                                                : Colors.orange.shade800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (sp.phoneNumber.isNotEmpty)
                                        Text(
                                          sp.phoneNumber,
                                          style: TextStyle(fontSize: 12.sp),
                                        ),
                                      if (sp.serviceArea.isNotEmpty)
                                        Text(
                                          "Area: ${sp.serviceArea}",
                                          style: TextStyle(
                                            fontSize: 11.sp,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                      if (sp.serviceTypes.isNotEmpty)
                                        Text(
                                          "Services: ${sp.serviceTypes.join(', ')}",
                                          style: TextStyle(
                                            fontSize: 10.sp,
                                            color: Colors.grey.shade500,
                                          ),
                                        ),
                                    ],
                                  ),
                                  trailing: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: isSelected
                                          ? Colors.grey
                                          : AppConstants.primaryColor,
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 12.w,
                                        vertical: 6.h,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                          8.r,
                                        ),
                                      ),
                                    ),
                                    onPressed: isSelected
                                        ? null
                                        : () => _assignProvider(sp),
                                    child: Text(
                                      isSelected ? "Assigned" : "Assign",
                                      style: TextStyle(
                                        fontSize: 12.sp,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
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

  Future<void> _assignProvider(UserModel sp) async {
    Navigator.pop(context); // Close bottom sheet
    setState(() => _isLoading = true);

    try {
      final repo = ref.read(complaintRepositoryProvider);
      await repo.assignComplaintToProvider(
        complaintId: _ticket.complaintId,
        providerId: sp.uid,
        providerName: sp.name,
        providerPhone: sp.phoneNumber,
      );

      // Send Push Notification to assigned Service Provider
      await NotificationService.notifyProviderOnAssignment(
        providerId: sp.uid,
        complaintId: _ticket.complaintId,
        productName: _ticket.productName,
        serviceType: _ticket.serviceType,
        locationArea: _ticket.locationArea,
      );

      setState(() {
        _ticket = ComplaintModel(
          complaintId: _ticket.complaintId,
          customerId: _ticket.customerId,
          customerName: _ticket.customerName,
          customerPhone: _ticket.customerPhone,
          customerAddress: _ticket.customerAddress,
          locationArea: _ticket.locationArea,
          productName: _ticket.productName,
          brandName: _ticket.brandName,
          modelNo: _ticket.modelNo,
          serviceType: _ticket.serviceType,
          remarks: _ticket.remarks,
          photoUrls: _ticket.photoUrls,
          status: 'assigned',
          assignedProviderId: sp.uid,
          assignedProviderName: sp.name,
          assignedProviderPhone: sp.phoneNumber,
          assignedAt: DateTime.now(),
          completionNotes: _ticket.completionNotes,
          completedAt: _ticket.completedAt,
          createdAt: _ticket.createdAt,
          updatedAt: DateTime.now(),
        );
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Ticket assigned to ${sp.name}!"),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Assignment failed: $e")));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Update Status Dialog
  void _showStatusDialog() {
    showDialog(
      context: context,
      builder: (ctx) {
        return SimpleDialog(
          title: const Text("Change Ticket Status"),
          children:
              [
                'pending_assignment',
                'assigned',
                'in_progress',
                'resolved',
                'cancelled',
              ].map((st) {
                return SimpleDialogOption(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    setState(() => _isLoading = true);
                    try {
                      await ref
                          .read(complaintRepositoryProvider)
                          .updateComplaintStatus(
                            complaintId: _ticket.complaintId,
                            status: st,
                          );
                      if (st == 'resolved') {
                        NotificationService.notifyCustomerOnServiceCompleted(
                          customerId: _ticket.customerId,
                          complaintId: _ticket.complaintId,
                          productName: _ticket.productName,
                          providerName: _ticket.assignedProviderName.isNotEmpty
                              ? _ticket.assignedProviderName
                              : 'SuperSnS Service Team',
                        ).catchError((_) {});
                      }

                      setState(() {
                        _ticket = ComplaintModel(
                          complaintId: _ticket.complaintId,
                          customerId: _ticket.customerId,
                          customerName: _ticket.customerName,
                          customerPhone: _ticket.customerPhone,
                          customerAddress: _ticket.customerAddress,
                          locationArea: _ticket.locationArea,
                          productName: _ticket.productName,
                          brandName: _ticket.brandName,
                          modelNo: _ticket.modelNo,
                          serviceType: _ticket.serviceType,
                          remarks: _ticket.remarks,
                          photoUrls: _ticket.photoUrls,
                          status: st,
                          assignedProviderId: _ticket.assignedProviderId,
                          assignedProviderName: _ticket.assignedProviderName,
                          assignedProviderPhone: _ticket.assignedProviderPhone,
                          assignedAt: _ticket.assignedAt,
                          completionNotes: _ticket.completionNotes,
                          completedAt: st == 'resolved' ? DateTime.now() : null,
                          createdAt: _ticket.createdAt,
                          updatedAt: DateTime.now(),
                        );
                      });
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text("Failed: $e")));
                      }
                    } finally {
                      if (mounted) setState(() => _isLoading = false);
                    }
                  },
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 6.h),
                    child: Text(
                      st.replaceAll('_', ' ').toUpperCase(),
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: _ticket.status == st
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: _ticket.status == st
                            ? AppConstants.primaryColor
                            : Colors.black87,
                      ),
                    ),
                  ),
                );
              }).toList(),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = _ticket;
    final dateStr = DateFormat("dd MMM yyyy, hh:mm a").format(t.createdAt);

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        title: Text(
          "Ticket #${t.complaintId.length > 8 ? t.complaintId.substring(0, 8) : t.complaintId}",
          style: TextStyle(
            color: Colors.black,
            fontSize: 17.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.black),
        actions: [
          IconButton(
            onPressed: _showStatusDialog,
            icon: const Icon(Iconsax.edit),
            tooltip: "Change Status",
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(16.w),
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppConstants.primaryColor,
              padding: EdgeInsets.symmetric(vertical: 14.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.r),
              ),
            ),
            onPressed: _isLoading ? null : _openAssignProviderSheet,
            icon: const Icon(Iconsax.user_add, color: Colors.white),
            label: Text(
              t.assignedProviderId.isEmpty
                  ? "Assign Service Provider"
                  : "Reassign Service Provider",
              style: TextStyle(
                fontSize: 15.sp,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Card
            Container(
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
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Current Status",
                        style: TextStyle(
                          fontSize: 13.sp,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 4.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppConstants.primaryColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6.r),
                        ),
                        child: Text(
                          t.status.replaceAll('_', ' ').toUpperCase(),
                          style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.bold,
                            color: AppConstants.primaryColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  _infoRow("Created Date:", dateStr),
                  SizedBox(height: 6.h),
                  _infoRow("Service Type:", t.serviceType),
                  SizedBox(height: 6.h),
                  _infoRow("Location Area:", t.locationArea),
                ],
              ),
            ),

            SizedBox(height: 14.h),

            // Product & Issue Details
            Container(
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
                  Text(
                    "Equipment & Problem",
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Divider(height: 20),
                  _infoRow("Product:", t.productName),
                  SizedBox(height: 6.h),
                  _infoRow("Brand:", t.brandName),
                  SizedBox(height: 6.h),
                  _infoRow(
                    "Model No:",
                    t.modelNo.isNotEmpty ? t.modelNo : "Not provided",
                  ),
                  SizedBox(height: 12.h),
                  Text(
                    "Customer Remarks:",
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade700,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(12.w),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(8.r),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Text(
                      t.remarks,
                      style: TextStyle(fontSize: 13.sp, color: Colors.black87),
                    ),
                  ),

                  // Attached Photos
                  if (t.photoUrls.isNotEmpty) ...[
                    SizedBox(height: 16.h),
                    Text(
                      "Attached Photos (${t.photoUrls.length}):",
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    SizedBox(
                      height: 90.h,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: t.photoUrls.length,
                        itemBuilder: (ctx, idx) {
                          return Container(
                            width: 90.h,
                            margin: EdgeInsets.only(right: 10.w),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8.r),
                              image: DecorationImage(
                                image: NetworkImage(t.photoUrls[idx]),
                                fit: BoxFit.cover,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),

            SizedBox(height: 14.h),

            // Customer Info Card
            Container(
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
                  Text(
                    "Customer Details",
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.customerName,
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            t.customerPhone,
                            style: TextStyle(
                              fontSize: 13.sp,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                      if (t.customerPhone.isNotEmpty)
                        IconButton(
                          icon: const Icon(Iconsax.call, color: Colors.green),
                          onPressed: () =>
                              launchUrl(Uri.parse("tel:${t.customerPhone}")),
                        ),
                    ],
                  ),
                  if (t.customerAddress.isNotEmpty) ...[
                    SizedBox(height: 8.h),
                    Text(
                      "Address: ${t.customerAddress}",
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            SizedBox(height: 14.h),

            // Assigned Provider Card
            Container(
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
                  Text(
                    "Assigned Service Provider",
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Divider(height: 20),
                  if (t.assignedProviderId.isEmpty) ...[
                    Row(
                      children: [
                        Icon(
                          Iconsax.info_circle,
                          color: Colors.orange.shade800,
                          size: 20.sp,
                        ),
                        SizedBox(width: 8.w),
                        Text(
                          "No Service Provider assigned yet.",
                          style: TextStyle(
                            fontSize: 13.sp,
                            color: Colors.orange.shade900,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.assignedProviderName,
                              style: TextStyle(
                                fontSize: 14.sp,
                                fontWeight: FontWeight.bold,
                                color: Colors.blue.shade900,
                              ),
                            ),
                            Text(
                              t.assignedProviderPhone,
                              style: TextStyle(
                                fontSize: 13.sp,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                        if (t.assignedProviderPhone.isNotEmpty)
                          IconButton(
                            icon: const Icon(Iconsax.call, color: Colors.blue),
                            onPressed: () => launchUrl(
                              Uri.parse("tel:${t.assignedProviderPhone}"),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(height: 30.h),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13.sp,
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade700,
          ),
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: Text(
            value,
            style: TextStyle(fontSize: 13.sp, color: Colors.black87),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
