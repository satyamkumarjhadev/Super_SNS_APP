import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:khujo_app/admin/tickets/admin_tickets_screen.dart';
import 'package:khujo_app/main.dart';
import 'package:khujo_app/screens/complaints/customer_tickets_screen.dart';
import 'package:khujo_app/service_provider/screens/complaints/sp_assigned_tickets_screen.dart';
import 'package:khujo_app/service_provider/screens/provider_booking_detail_screen.dart';

class NotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static Map<String, dynamic>? _pendingRouteData; // Store pending navigation

  // Initialize Notification Service
  static Future<void> initialize() async {
    // Request Permission
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    // Initialize local notification settings
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const settings = InitializationSettings(android: androidSettings);

    await _localNotifications.initialize(
      settings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    // Initial token fetch & save
    await refreshAndSaveToken();

    // Listen for FCM token refreshes
    FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
      saveFCMToken(newToken);
    });

    // Listen to foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint("Foreground message received: ${message.notification?.title}");
      _showLocalNotification(message);
    });

    // Handle notification tap when app is in background/minimized
    FirebaseMessaging.onMessageOpenedApp.listen(
      _handleBackgroundNotificationTap,
    );

    // Check if app was opened from terminated state by a notification
    RemoteMessage? initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      _handleBackgroundNotificationTap(initialMessage);
    }
  }

  // Refresh and save current FCM token
  static Future<void> refreshAndSaveToken() async {
    try {
      final token = await _messaging.getToken();
      if (token != null && token.isNotEmpty) {
        debugPrint("FCM Token: $token");
        await saveFCMToken(token);
      }
    } catch (e) {
      debugPrint("Error fetching FCM token: $e");
    }
  }

  // Save FCM token to user document
  static Future<void> saveFCMToken(String token) async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId != null && token.isNotEmpty) {
        await FirebaseFirestore.instance.collection('users').doc(userId).set(
          {'fcmToken': token},
          SetOptions(merge: true),
        );
        debugPrint("✅ Token saved in Firestore for user: $userId");
      }
    } catch (e) {
      debugPrint("❌ Error saving FCM token: $e");
    }
  }

  // Handle local notification tap
  static void _onNotificationTap(NotificationResponse response) {
    if (response.payload != null && response.payload!.isNotEmpty) {
      final parts = response.payload!.split('|');
      final type = parts.isNotEmpty ? parts[0] : '';
      final complaintId = parts.length > 1 ? parts[1] : '';
      final bookingId = parts.length > 2 ? parts[2] : '';

      _routeNotification({
        'type': type,
        'complaintId': complaintId,
        'bookingId': bookingId,
      });
    }
  }

  // Handle background / terminated app notification tap
  static void _handleBackgroundNotificationTap(RemoteMessage message) {
    _routeNotification(message.data);
  }

  // Route user to appropriate screen based on notification type
  static void _routeNotification(Map<String, dynamic> data) {
    final type = data['type']?.toString() ?? '';
    final bookingId = data['bookingId']?.toString() ?? '';

    final context = navigatorKey.currentContext;
    if (context != null && navigatorKey.currentState != null) {
      Widget destination;
      if (type == 'complaint_raised') {
        destination = const AdminTicketsScreen();
      } else if (type == 'complaint_assigned') {
        destination = const SpAssignedTicketsScreen();
      } else if (type == 'complaint_completed') {
        destination = const CustomerTicketsScreen();
      } else if (bookingId.isNotEmpty) {
        destination = ProviderBookingDetailScreen(bookingId: bookingId);
      } else {
        return;
      }

      navigatorKey.currentState!.push(
        MaterialPageRoute(builder: (_) => destination),
      );
    } else {
      _pendingRouteData = data;
    }
  }

  // Call after splash / auth initialization completes
  static void handlePendingNavigation() {
    if (_pendingRouteData != null && navigatorKey.currentState != null) {
      final data = _pendingRouteData!;
      _pendingRouteData = null;

      Future.delayed(const Duration(milliseconds: 600), () {
        _routeNotification(data);
      });
    }
  }

  // Show local notifications when app is in foreground
  static Future<void> _showLocalNotification(RemoteMessage message) async {
    const androidDetails = AndroidNotificationDetails(
      'supersns_notifications',
      'SuperSnS Service Notifications',
      channelDescription: 'Notifications for complaints, service requests and assignments',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
    );

    const details = NotificationDetails(android: androidDetails);

    final type = message.data['type'] ?? '';
    final complaintId = message.data['complaintId'] ?? '';
    final bookingId = message.data['bookingId'] ?? '';
    final payload = "$type|$complaintId|$bookingId";

    await _localNotifications.show(
      message.hashCode,
      message.notification?.title ?? "SuperSnS Alert",
      message.notification?.body ?? "",
      details,
      payload: payload,
    );
  }

  // -------------------------------------------------------------
  // PUSH NOTIFICATION TRIGGER METHODS
  // -------------------------------------------------------------

  // 1. Customer raises service request -> Notify Admin
  static Future<void> notifyAdminOnNewComplaint({
    required String complaintId,
    required String customerName,
    required String productName,
    required String serviceType,
    required String locationArea,
  }) async {
    try {
      await FirebaseFirestore.instance.collection('notifications').add({
        'recipientId': 'admin',
        'type': 'complaint_raised',
        'title': 'New Service Request Raised! 🛠️',
        'body': '$customerName requested $serviceType for $productName in $locationArea',
        'complaintId': complaintId,
        'createdAt': Timestamp.now(),
        'read': false,
      });
      debugPrint("✅ Complaint notification created for Admin: $complaintId");
    } catch (e) {
      debugPrint("❌ Error sending complaint notification to Admin: $e");
    }
  }

  // 2. Admin assigns Service Provider -> Notify Provider
  static Future<void> notifyProviderOnAssignment({
    required String providerId,
    required String complaintId,
    required String productName,
    required String serviceType,
    required String locationArea,
  }) async {
    try {
      await FirebaseFirestore.instance.collection('notifications').add({
        'recipientId': providerId,
        'type': 'complaint_assigned',
        'title': 'New Service Job Assigned! 🚀',
        'body': 'You have been assigned ticket for $productName ($serviceType) in $locationArea',
        'complaintId': complaintId,
        'createdAt': Timestamp.now(),
        'read': false,
      });
      debugPrint("✅ Assignment notification created for Provider: $providerId");
    } catch (e) {
      debugPrint("❌ Error sending assignment notification: $e");
    }
  }

  // 3. Service Provider marks job done / resolved -> Notify Customer
  static Future<void> notifyCustomerOnServiceCompleted({
    required String customerId,
    required String complaintId,
    required String productName,
    required String providerName,
  }) async {
    try {
      await FirebaseFirestore.instance.collection('notifications').add({
        'recipientId': customerId,
        'type': 'complaint_completed',
        'title': 'Service Completed! ✅',
        'body': 'Your service request for $productName has been marked completed by $providerName.',
        'complaintId': complaintId,
        'createdAt': Timestamp.now(),
        'read': false,
      });
      debugPrint("✅ Service completed notification created for Customer: $customerId");
    } catch (e) {
      debugPrint("❌ Error sending completion notification to customer: $e");
    }
  }

  // Legacy booking notification support
  static Future<void> sendBookingNotification({
    required String serviceProviderId,
    required String bookingId,
    required String serviceName,
    required String userName,
  }) async {
    try {
      await FirebaseFirestore.instance.collection('notifications').add({
        'recipientId': serviceProviderId,
        'type': 'new_booking',
        'title': 'New Booking Request!',
        'body': '$userName booked $serviceName',
        'bookingId': bookingId,
        'createdAt': Timestamp.now(),
        'read': false,
      });
      debugPrint("✅ Booking notification saved to Firestore for provider: $serviceProviderId");
    } catch (e) {
      debugPrint("❌ Error sending booking notification: $e");
    }
  }
}
