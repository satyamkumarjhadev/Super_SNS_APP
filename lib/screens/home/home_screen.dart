import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';
import 'package:khujo_app/appconstants/appconstants.dart';
import 'package:khujo_app/models/complaint_model.dart';
import 'package:khujo_app/models/master_model.dart';
import 'package:khujo_app/models/user_model.dart';
import 'package:khujo_app/provider/complaint_provider.dart';
import 'package:khujo_app/provider/master_provider.dart';
import 'package:khujo_app/provider/user_provider.dart';
import 'package:khujo_app/repository/location_repository.dart';
import 'package:khujo_app/screens/complaints/customer_tickets_screen.dart';
import 'package:khujo_app/screens/complaints/raise_complaint_screen.dart';
import 'package:khujo_app/screens/home/location_search_screen.dart';
import 'package:khujo_app/screens/home/widget/notification_widget.dart';
import 'package:khujo_app/screens/profile/profile_screen.dart';

class Homecreen extends ConsumerStatefulWidget {
  const Homecreen({super.key});

  @override
  ConsumerState<Homecreen> createState() => _HomeMScreenState();
}

class _HomeMScreenState extends ConsumerState<Homecreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _isAutoFetchingLocation = false;
  bool _hasAttemptedAutoLocation = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatLocationForDisplay(String address) {
    final clean = address.trim();
    if (clean.isEmpty) return "Select Location";
    final parts = clean
        .split(RegExp(r'[,–\-]'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.isEmpty) return "Select Location";
    if (parts.length >= 2) {
      return "${parts[0]}, ${parts[1]}";
    }
    return parts[0];
  }

  Future<void> _fetchAndSetLocation({bool showMessage = false}) async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    if (mounted) {
      setState(() {
        _isAutoFetchingLocation = true;
      });
    }

    try {
      final address = await LocationRepository().saveUserAddress(userId);
      if (showMessage && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Location updated: $address"),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      debugPrint("Error fetching location: $e");
      if (showMessage && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Could not get location: $e")),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isAutoFetchingLocation = false;
        });
      }
    }
  }

  void _showLocationOptionsSheet(BuildContext context, UserModel? user) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                ),
              ),
              SizedBox(height: 16.h),
              Text(
                "Select Service Location",
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                "Choose where technician should visit for service",
                style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade600),
              ),
              SizedBox(height: 16.h),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: EdgeInsets.all(10.w),
                  decoration: BoxDecoration(
                    color: AppConstants.primaryColor.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.my_location,
                      color: AppConstants.primaryColor, size: 20.sp),
                ),
                title: Text(
                  "Use Current Location (GPS)",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14.sp,
                    color: AppConstants.primaryColor,
                  ),
                ),
                subtitle: Text(
                  "Auto-detect using GPS for instant doorstep booking",
                  style:
                      TextStyle(fontSize: 11.sp, color: Colors.grey.shade600),
                ),
                trailing: _isAutoFetchingLocation
                    ? SizedBox(
                        width: 18.w,
                        height: 18.w,
                        child: const CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pop(ctx);
                  _fetchAndSetLocation(showMessage: true);
                },
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: EdgeInsets.all(10.w),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Iconsax.search_normal,
                      color: Colors.grey.shade800, size: 20.sp),
                ),
                title: Text(
                  "Search Location / City",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14.sp,
                    color: Colors.black87,
                  ),
                ),
                subtitle: Text(
                  "Search address with Google Maps",
                  style:
                      TextStyle(fontSize: 11.sp, color: Colors.grey.shade600),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const LocationSearchScreen()),
                  );
                },
              ),
              if (user != null && user.userAddress.isNotEmpty) ...[
                const Divider(),
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.h),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle,
                          color: Colors.green, size: 16.sp),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: Text(
                          "Current: ${user.userAddress}",
                          style: TextStyle(
                            fontSize: 11.sp,
                            color: Colors.grey.shade700,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              SizedBox(height: 12.h),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final currentUserData = currentUserId != null
        ? ref.watch(userDataProvider(currentUserId))
        : null;

    final user = currentUserData?.value;
    if (user != null && !_hasAttemptedAutoLocation) {
      _hasAttemptedAutoLocation = true;
      if (user.userAddress.trim().isEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _fetchAndSetLocation(showMessage: false);
        });
      }
    }

    final activeProductsAsync = ref.watch(activeProductsMasterProvider);
    final activeBrandsAsync = ref.watch(activeBrandsMasterProvider);
    final customerTicketsAsync = currentUserId != null
        ? ref.watch(customerComplaintsProvider(currentUserId))
        : null;

    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? "Good Morning,"
        : hour < 17
        ? "Good Afternoon,"
        : "Good Evening,";

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 12.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── 1. Top Bar: Location & Profile ──
              _buildTopBar(currentUserData),
              SizedBox(height: 16.h),

              // ── 2. Greeting Header ──
              _buildGreetingHeader(greeting, currentUserData),
              SizedBox(height: 16.h),

              // ── 3. Active Ticket Banner (If any in progress) ──
              if (customerTicketsAsync != null)
                customerTicketsAsync.when(
                  data: (tickets) {
                    final activeTickets = tickets
                        .where(
                          (t) =>
                              t.status != 'completed' &&
                              t.status != 'cancelled',
                        )
                        .toList();
                    if (activeTickets.isEmpty) return const SizedBox.shrink();
                    return Padding(
                      padding: EdgeInsets.only(bottom: 16.h),
                      child: _buildActiveTicketCard(activeTickets.first),
                    );
                  },
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                ),

              // ── 4. Hero Banner: Raise Complaint / Service ──
              _buildHeroBanner(),
              SizedBox(height: 22.h),

              // ── 5. Our Core Services (Installation / Repairing / Service) ──
              _buildSectionTitle(
                title: "Our Services",
                subtitle: "Select service type to book certified technician",
              ),
              SizedBox(height: 12.h),
              _buildCoreServicesGrid(),
              SizedBox(height: 24.h),

              // ── 6. Supported Products / Equipment ──
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: _buildSectionTitle(
                      title: "Equipments We Service",
                      subtitle: "Tap any product to raise instant ticket",
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const RaiseComplaintScreen(),
                        ),
                      );
                    },
                    icon: Icon(
                      Iconsax.add_circle,
                      size: 16.sp,
                      color: AppConstants.primaryColor,
                    ),
                    label: Text(
                      "Book Now",
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.bold,
                        color: AppConstants.primaryColor,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12.h),
              _buildProductsSection(activeProductsAsync),
              SizedBox(height: 24.h),

              // ── 7. Brands Supported ──
              _buildSectionTitle(
                title: "Supported Brands",
                subtitle: "Authorized service & original parts support",
              ),
              SizedBox(height: 12.h),
              _buildBrandsSection(activeBrandsAsync),
              SizedBox(height: 24.h),

              // ── 8. Why SuperSnS / Quality Assurance ──
              _buildQualityAssuranceCard(),
              SizedBox(height: 24.h),
            ],
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // 1. TOP BAR
  // -------------------------------------------------------------
  Widget _buildTopBar(AsyncValue<UserModel>? currentUserData) {
    final user = currentUserData?.value;

    String displayText;
    if (_isAutoFetchingLocation) {
      displayText = "Detecting location...";
    } else if (user != null && user.userAddress.trim().isNotEmpty) {
      displayText = _formatLocationForDisplay(user.userAddress);
    } else if (currentUserData?.isLoading == true) {
      displayText = "Loading location...";
    } else {
      displayText = "Set Location";
    }

    return Row(
      children: [
        // Location Selector
        Expanded(
          child: GestureDetector(
            onTap: () => _showLocationOptionsSheet(context, user),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10.r),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  if (_isAutoFetchingLocation)
                    SizedBox(
                      width: 16.sp,
                      height: 16.sp,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppConstants.primaryColor,
                      ),
                    )
                  else
                    Icon(
                      Iconsax.location5,
                      color: AppConstants.primaryColor,
                      size: 18.sp,
                    ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      displayText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.sp,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 18.sp,
                    color: Colors.grey.shade600,
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(width: 10.w),

        // Notifications
        GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => NotificationWidget()),
            );
          },
          child: Container(
            padding: EdgeInsets.all(9.w),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              Iconsax.notification,
              size: 20.sp,
              color: Colors.black87,
            ),
          ),
        ),
        SizedBox(width: 8.w),

        // Profile Avatar
        GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfileScreen()),
            );
          },
          child: currentUserData != null
              ? currentUserData.when(
                  data: (user) => CircleAvatar(
                    radius: 18.r,
                    backgroundColor: AppConstants.primaryColor.withOpacity(
                      0.12,
                    ),
                    backgroundImage: user.userImage.isNotEmpty
                        ? NetworkImage(user.userImage)
                        : null,
                    child: user.userImage.isEmpty
                        ? Text(
                            user.name.isNotEmpty
                                ? user.name[0].toUpperCase()
                                : 'U',
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.bold,
                              color: AppConstants.primaryColor,
                            ),
                          )
                        : null,
                  ),
                  loading: () => CircleAvatar(
                    radius: 18.r,
                    backgroundColor: Colors.grey.shade200,
                  ),
                  error: (_, __) => CircleAvatar(
                    radius: 18.r,
                    backgroundColor: AppConstants.primaryColor,
                    child: const Icon(
                      Iconsax.user,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                )
              : CircleAvatar(
                  radius: 18.r,
                  backgroundColor: AppConstants.primaryColor,
                  child: const Icon(
                    Iconsax.user,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // 2. GREETING HEADER
  // -------------------------------------------------------------
  Widget _buildGreetingHeader(
    String greeting,
    AsyncValue<UserModel>? currentUserData,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                greeting,
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey.shade600,
                ),
              ),
              currentUserData != null
                  ? currentUserData.when(
                      data: (user) => Text(
                        "${user.name} 👋",
                        style: TextStyle(
                          fontSize: 20.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      loading: () =>
                          Text("...", style: TextStyle(fontSize: 20.sp)),
                      error: (_, __) => Text(
                        "SuperSnS Customer",
                        style: TextStyle(
                          fontSize: 20.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    )
                  : Text(
                      "Welcome Back 👋",
                      style: TextStyle(
                        fontSize: 20.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
              SizedBox(height: 2.h),
              Text(
                "Smart Classroom & AV Equipment Service Solutions",
                style: TextStyle(
                  fontSize: 12.sp,
                  color: AppConstants.primaryColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: EdgeInsets.all(8.w),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12.r),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6),
            ],
          ),
          child: Image.asset(
            'assets/images/applogo.png',
            height: 40.h,
            width: 40.h,
            errorBuilder: (_, __, ___) => Icon(
              Iconsax.shield_tick,
              size: 32.sp,
              color: AppConstants.primaryColor,
            ),
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // 3. ACTIVE TICKET CARD
  // -------------------------------------------------------------
  Widget _buildActiveTicketCard(ComplaintModel ticket) {
    Color statusColor;
    String statusTitle;

    switch (ticket.status) {
      case 'assigned':
        statusColor = Colors.orange.shade700;
        statusTitle = "Technician Assigned";
        break;
      case 'accepted':
      case 'in_progress':
        statusColor = Colors.blue.shade700;
        statusTitle = "Service In Progress";
        break;
      default:
        statusColor = Colors.purple.shade700;
        statusTitle = "Pending Admin Review";
    }

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CustomerTicketsScreen()),
        );
      },
      child: Container(
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: statusColor.withOpacity(0.3), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: statusColor.withOpacity(0.08),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(10.w),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(Iconsax.ticket, color: statusColor, size: 22.sp),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 2.h,
                        ),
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
                      const Spacer(),
                      Text(
                        "#${ticket.complaintId.length > 6 ? ticket.complaintId.substring(0, 6).toUpperCase() : ticket.complaintId}",
                        style: TextStyle(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    "${ticket.productName} • ${ticket.brandName}",
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  Text(
                    "Service Type: ${ticket.serviceType}",
                    style: TextStyle(
                      fontSize: 11.sp,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: Colors.grey.shade400, size: 20.sp),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // 4. HERO BANNER
  // -------------------------------------------------------------
  Widget _buildHeroBanner() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppConstants.primaryColor, Color(0xFF6B21A8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18.r),
        boxShadow: [
          BoxShadow(
            color: AppConstants.primaryColor.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 3.h,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(6.r),
                      ),
                      child: Text(
                        "DOORSTEP TECHNICIAN",
                        style: TextStyle(
                          fontSize: 10.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      "Need Installation or Repair?",
                      style: TextStyle(
                        fontSize: 18.sp,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        height: 1.25,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    Text(
                      "Certified experts for Smart Boards, PTZ Cameras, Audio Systems & Projectors.",
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: Colors.white.withOpacity(0.88),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 10.w),
              Icon(
                Iconsax.setting_5,
                size: 52.sp,
                color: Colors.white.withOpacity(0.22),
              ),
            ],
          ),
          SizedBox(height: 16.h),
          Row(
            children: [
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppConstants.primaryColor,
                  elevation: 2,
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 10.h,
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
                icon: const Icon(Iconsax.add_circle, size: 16),
                label: Text(
                  "Raise Ticket",
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white70, width: 1.2),
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 10.h,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const CustomerTicketsScreen(),
                    ),
                  );
                },
                icon: const Icon(Iconsax.receipt_2, size: 16),
                label: Text(
                  "My Tickets",
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // 5. CORE SERVICES (Installation, Repairing, Service)
  // -------------------------------------------------------------
  Widget _buildCoreServicesGrid() {
    final services = [
      {
        'title': 'Installation',
        'subtitle': 'Wall mounting, wiring & complete classroom/room setup',
        'icon': Iconsax.layer,
        'color': const Color(0xFF2563EB),
        'badge': 'Setup',
      },
      {
        'title': 'Repairing',
        'subtitle': 'Touch screen, power fault, audio noise & camera fixing',
        'icon': Icons.build_rounded,
        'color': const Color(0xFFEA580C),
        'badge': 'Hardware Fix',
      },
      {
        'title': 'Service',
        'subtitle': 'Preventive maintenance, sensor cleaning & calibration',
        'icon': Iconsax.refresh_2,
        'color': const Color(0xFF059669),
        'badge': 'Maintenance',
      },
    ];

    return Row(
      children: services.map((s) {
        final color = s['color'] as Color;
        final title = s['title'] as String;

        return Expanded(
          child: GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      RaiseComplaintScreen(initialServiceType: title),
                ),
              );
            },
            child: Container(
              margin: EdgeInsets.symmetric(horizontal: 4.w),
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.03),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: EdgeInsets.all(8.w),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      s['icon'] as IconData,
                      color: color,
                      size: 20.sp,
                    ),
                  ),
                  SizedBox(height: 10.h),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  SizedBox(height: 3.h),
                  Text(
                    s['badge'] as String,
                    style: TextStyle(
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    s['subtitle'] as String,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.sp,
                      color: Colors.grey.shade500,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // -------------------------------------------------------------
  // 6. PRODUCTS SECTION
  // -------------------------------------------------------------
  Widget _buildProductsSection(
    AsyncValue<List<ProductMasterModel>> activeProductsAsync,
  ) {
    return activeProductsAsync.when(
      data: (products) {
        // Fallback default products list if empty
        final list = products.isNotEmpty
            ? products
            : [
                ProductMasterModel(
                  id: '1',
                  name: 'Smart Board Panel',
                  description: 'Interactive flat panel display (IFPD)',
                  iconUrl: '',
                  isActive: true,
                ),
                ProductMasterModel(
                  id: '2',
                  name: 'PTZ Camera',
                  description: 'Conferencing & live broadcast camera',
                  iconUrl: '',
                  isActive: true,
                ),
                ProductMasterModel(
                  id: '3',
                  name: 'Mic',
                  description: 'Wireless collar, podium & array mic',
                  iconUrl: '',
                  isActive: true,
                ),
                ProductMasterModel(
                  id: '4',
                  name: 'Lights',
                  description: 'Studio & conference ambient lights',
                  iconUrl: '',
                  isActive: true,
                ),
                ProductMasterModel(
                  id: '5',
                  name: 'Projector',
                  description: 'Digital presentation & classroom projector',
                  iconUrl: '',
                  isActive: true,
                ),
                ProductMasterModel(
                  id: '6',
                  name: 'Audio Speaker System',
                  description: 'Wall mount, soundbar & PA speakers',
                  iconUrl: '',
                  isActive: true,
                ),
              ];

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: list.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 1.35,
            crossAxisSpacing: 10.w,
            mainAxisSpacing: 10.h,
          ),
          itemBuilder: (ctx, index) {
            final product = list[index];
            final iconData = _getProductIcon(product.name);

            return GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        RaiseComplaintScreen(initialProduct: product.name),
                  ),
                );
              },
              child: Container(
                padding: EdgeInsets.all(12.w),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(color: Colors.grey.shade200),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.03),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(7.w),
                          decoration: BoxDecoration(
                            color: AppConstants.primaryColor.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(8.r),
                          ),
                          child: Icon(
                            iconData,
                            size: 20.sp,
                            color: AppConstants.primaryColor,
                          ),
                        ),
                        const Spacer(),
                        Icon(
                          Iconsax.arrow_right_3,
                          size: 14.sp,
                          color: Colors.grey.shade400,
                        ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      product.description.isNotEmpty
                          ? product.description
                          : "Book Repair & Service",
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.sp,
                        color: Colors.grey.shade500,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  IconData _getProductIcon(String productName) {
    final lower = productName.toLowerCase();
    if (lower.contains('smart') ||
        lower.contains('board') ||
        lower.contains('panel')) {
      return Iconsax.monitor;
    } else if (lower.contains('camera') || lower.contains('ptz')) {
      return Iconsax.video_circle;
    } else if (lower.contains('mic')) {
      return Iconsax.microphone_2;
    } else if (lower.contains('light')) {
      return Iconsax.lamp_on;
    } else if (lower.contains('projector')) {
      return Iconsax.screenmirroring;
    } else if (lower.contains('audio') || lower.contains('speaker')) {
      return Iconsax.volume_high;
    }
    return Iconsax.box;
  }

  // -------------------------------------------------------------
  // 7. BRANDS SECTION
  // -------------------------------------------------------------
  Widget _buildBrandsSection(
    AsyncValue<List<BrandMasterModel>> activeBrandsAsync,
  ) {
    return activeBrandsAsync.when(
      data: (brands) {
        final list = brands.isNotEmpty
            ? brands.map((b) => b.name).toList()
            : [
                'PencilAi',
                'Teachmintx',
                'Maxhub',
                'Evota',
                'LG',
                'Samsung',
                'ViewSonic',
                'BenQ',
                'Logitech',
                'Aver',
              ];

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: list.map((brandName) {
              return Container(
                margin: EdgeInsets.only(right: 8.w),
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Iconsax.verify5,
                      size: 14.sp,
                      color: AppConstants.primaryColor,
                    ),
                    SizedBox(width: 6.w),
                    Text(
                      brandName,
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  // -------------------------------------------------------------
  // 8. QUALITY ASSURANCE CARD
  // -------------------------------------------------------------
  Widget _buildQualityAssuranceCard() {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Iconsax.shield_security,
                color: AppConstants.primaryColor,
                size: 20.sp,
              ),
              SizedBox(width: 8.w),
              Text(
                "SuperSnS Service Guarantee",
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          _buildGuaranteeItem(
            icon: Iconsax.user_tick,
            title: "Verified Technicians",
            desc: "Every engineer is verified and background checked.",
          ),
          SizedBox(height: 8.h),
          _buildGuaranteeItem(
            icon: Iconsax.timer_1,
            title: "On-Time Doorstep Service",
            desc: "Prompt technician visit at your school or office.",
          ),
          SizedBox(height: 8.h),
          _buildGuaranteeItem(
            icon: Iconsax.tag_2,
            title: "Genuine Parts & Transparent Pricing",
            desc: "100% genuine spares with transparent service warranty.",
          ),
        ],
      ),
    );
  }

  Widget _buildGuaranteeItem({
    required IconData icon,
    required String title,
    required String desc,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Colors.green.shade600, size: 16.sp),
        SizedBox(width: 8.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              Text(
                desc,
                style: TextStyle(fontSize: 11.sp, color: Colors.grey.shade500),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // REUSABLE SECTION TITLE
  // -------------------------------------------------------------
  Widget _buildSectionTitle({required String title, required String subtitle}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 16.sp,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        SizedBox(height: 2.h),
        Text(
          subtitle,
          style: TextStyle(fontSize: 11.sp, color: Colors.grey.shade500),
        ),
      ],
    );
  }
}
