import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';
import 'package:khujo_app/appconstants/appconstants.dart';
import 'package:khujo_app/models/user_model.dart';
import 'package:khujo_app/provider/user_provider.dart';

class SpVerificationDetailScreen extends ConsumerStatefulWidget {
  final UserModel provider;
  const SpVerificationDetailScreen({super.key, required this.provider});

  @override
  ConsumerState<SpVerificationDetailScreen> createState() =>
      _SpVerificationDetailScreenState();
}

class _SpVerificationDetailScreenState
    extends ConsumerState<SpVerificationDetailScreen> {
  bool _isLoading = false;

  Future<void> _updateStatus({required bool isApproved, required String status}) async {
    setState(() => _isLoading = true);
    try {
      final repo = ref.read(userRepositoryProvider);
      await repo.updateProviderApproval(
        uid: widget.provider.uid,
        isApproved: isApproved,
        status: status,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isApproved
                ? "Provider ${widget.provider.name} approved successfully!"
                : "Provider application rejected.",
          ),
          backgroundColor: isApproved ? Colors.green : Colors.red,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Action failed: $e")),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.provider;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text(
          "Verify Provider",
          style: TextStyle(
            color: Colors.black,
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Provider Header Card
            Container(
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14.r),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 32.r,
                    backgroundColor: AppConstants.primaryColor.withOpacity(0.1),
                    child: Text(
                      p.name.isNotEmpty ? p.name[0].toUpperCase() : 'P',
                      style: TextStyle(
                        fontSize: 24.sp,
                        fontWeight: FontWeight.bold,
                        color: AppConstants.primaryColor,
                      ),
                    ),
                  ),
                  SizedBox(width: 16.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.name,
                          style: TextStyle(
                            fontSize: 18.sp,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          p.email.isNotEmpty ? p.email : "No email",
                          style: TextStyle(
                            fontSize: 13.sp,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          p.phoneNumber,
                          style: TextStyle(
                            fontSize: 13.sp,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(height: 16.h),

            // Details Card
            Container(
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14.r),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Business Verification Details",
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const Divider(height: 24),

                  _buildDetailRow(
                    icon: Iconsax.receipt_2,
                    label: "GST Number",
                    value: p.gstNumber.isNotEmpty ? p.gstNumber : "Not Provided",
                    isHighlight: true,
                  ),
                  SizedBox(height: 14.h),

                  _buildDetailRow(
                    icon: Iconsax.routing,
                    label: "Service Area / Coverage",
                    value: p.serviceArea.isNotEmpty
                        ? p.serviceArea
                        : "Not specified",
                  ),
                  SizedBox(height: 14.h),

                  _buildDetailRow(
                    icon: Iconsax.location,
                    label: "Business Address",
                    value: p.userAddress.isNotEmpty
                        ? p.userAddress
                        : "Not provided",
                  ),
                  SizedBox(height: 14.h),

                  _buildDetailRow(
                    icon: Iconsax.status,
                    label: "Current Status",
                    value: p.approvalStatus.toUpperCase(),
                    badgeColor: p.approvalStatus == 'approved'
                        ? Colors.green
                        : (p.approvalStatus == 'rejected'
                            ? Colors.red
                            : Colors.orange),
                  ),
                  SizedBox(height: 16.h),

                  Text(
                    "Services Offered:",
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade700,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Wrap(
                    spacing: 8.w,
                    children: (p.serviceTypes.isNotEmpty
                            ? p.serviceTypes
                            : ["General Service"])
                        .map((type) => Chip(
                              backgroundColor:
                                  AppConstants.primaryColor.withOpacity(0.08),
                              label: Text(
                                type,
                                style: TextStyle(
                                  color: AppConstants.primaryColor,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12.sp,
                                ),
                              ),
                              side: BorderSide.none,
                            ))
                        .toList(),
                  ),
                ],
              ),
            ),

            SizedBox(height: 32.h),

            // Action Buttons
            if (_isLoading)
              const Center(child: CircularProgressIndicator())
            else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                        padding: EdgeInsets.symmetric(vertical: 14.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                      onPressed: () => _updateStatus(
                        isApproved: false,
                        status: 'rejected',
                      ),
                      icon: const Icon(Iconsax.close_circle),
                      label: Text(
                        "Reject",
                        style: TextStyle(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 14.w),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        padding: EdgeInsets.symmetric(vertical: 14.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                      onPressed: () => _updateStatus(
                        isApproved: true,
                        status: 'approved',
                      ),
                      icon: const Icon(Iconsax.tick_circle, color: Colors.white),
                      label: Text(
                        "Approve",
                        style: TextStyle(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
    bool isHighlight = false,
    Color? badgeColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20.sp, color: AppConstants.primaryColor),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.sp,
                  color: Colors.grey.shade600,
                ),
              ),
              SizedBox(height: 2.h),
              if (badgeColor != null)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                  decoration: BoxDecoration(
                    color: badgeColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(6.r),
                  ),
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.bold,
                      color: badgeColor,
                    ),
                  ),
                )
              else
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight:
                        isHighlight ? FontWeight.bold : FontWeight.w500,
                    color: isHighlight
                        ? AppConstants.primaryColor
                        : Colors.black87,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

