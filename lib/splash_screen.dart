import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:khujo_app/admin/admin_m_screen.dart';
import 'package:khujo_app/appconstants/appconstants.dart';
import 'package:khujo_app/screens/login/login_screen.dart';
import 'package:khujo_app/screens/login/sp_pending_screen.dart';
import 'package:khujo_app/screens/m_screen.dart';
import 'package:khujo_app/screens/subscription/sp_subscription_mandate_screen.dart';
import 'package:khujo_app/screens/subscription/sp_subscription_screen.dart';
import 'package:khujo_app/service_provider/screens/provider_m_screen.dart';
import 'package:khujo_app/services/notifiction_service.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _checkLogin();
  }

  // To Check that User is logged in or not
  Future<void> _checkLogin() async {
    final user = _auth.currentUser;

    if (user == null) {
      // Show splash briefly for branding, then go to Login screen
      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
      return;
    }

    try {
      debugPrint("Fetching user data for UID: ${user.uid}");

      // Run splash delay and Firestore fetch in parallel
      final results = await Future.wait([
        Future.delayed(const Duration(seconds: 1)),
        _firestore
            .collection('users')
            .doc(user.uid)
            .get()
            .timeout(
              const Duration(seconds: 10),
              onTimeout: () {
                throw Exception("Timeout fetching user data from Firestore");
              },
            ),
      ]);

      final userDoc = results[1] as DocumentSnapshot;

      // Update FCM token in the background (don't block navigation)
      FirebaseMessaging.instance.getToken().then((token) {
        if (token != null) {
          NotificationService.saveFCMToken(token);
        }
      });

      if (!userDoc.exists) {
        debugPrint("User document does not exist in Firestore");
        throw Exception("User document not found");
      }

      final userData = userDoc.data() as Map<String, dynamic>?;
      final userType = userData?['userType'] as String?;

      debugPrint("User data loaded - UserType: $userType");

      if (!mounted) return;

      if (userType == "Admin") {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const AdminMScreen()),
        );
      } else if (userType == "Customer") {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const MScreen()),
        );
        NotificationService.handlePendingNavigation();
      } else if (userType == "Service Provider") {
        final bool isApproved = userData?['isApprovedByAdmin'] ?? false;
        final String approvalStatus = userData?['approvalStatus'] ?? 'pending';

        if (!isApproved || approvalStatus != 'approved') {
          // Gated behind Admin approval
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const SpPendingApprovalScreen()),
          );
          return;
        }

        // Direct access for Service Provider without mandatory subscription plan
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const ProviderMScreen()),
        );
      } else {
        debugPrint("Invalid userType: $userType");
        throw Exception("Invalid user type");
      }
    } catch (e) {
      debugPrint("Error loading user data: $e");
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        height: 1.sh,
        width: 1.sw,
        color: Colors.white,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/images/applogo.png',
              width: 250.w,
              fit: BoxFit.contain,
            ),
            SizedBox(height: 8.h),
            Text(
              "SuperSnS",
              style: TextStyle(
                color: Colors.white,
                fontSize: 35.sp,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
