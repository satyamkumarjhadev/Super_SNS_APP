import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:khujo_app/screens/helper_widgets/appbar_widget.dart';
import 'package:khujo_app/screens/home/booking_service/booking_service_widget.dart';

class CategoriesFullList extends StatelessWidget {
  final String serviceType;
  const CategoriesFullList({super.key, required this.serviceType});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: customAppBar(serviceType),
      backgroundColor: const Color(0xFFF7F6F6),
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: 15.w, vertical: 10.h),
        child: BookingServiceWidget(serviceCategoryName: serviceType),
      ),
    );
  }
}
