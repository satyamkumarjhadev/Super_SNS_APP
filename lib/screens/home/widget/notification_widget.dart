import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:khujo_app/appconstants/appconstants.dart';

class NotificationWidget extends StatelessWidget {
  const NotificationWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Notification", style: TextStyle(color: Colors.white)),
        backgroundColor: AppConstants.primaryColor,
        iconTheme: IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: SizedBox(
          height: 300.h,
          child: Image.asset('assets/images/notification.png'),
        ),
      ),
    );
  }
}
