import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';
import 'package:image_picker/image_picker.dart';
import 'package:khujo_app/appconstants/appconstants.dart';
import 'package:khujo_app/models/user_model.dart';
import 'package:khujo_app/provider/complaint_provider.dart';
import 'package:khujo_app/provider/master_provider.dart';
import 'package:khujo_app/provider/user_provider.dart';
import 'package:khujo_app/screens/complaints/customer_tickets_screen.dart';
import 'package:khujo_app/services/notifiction_service.dart';

class RaiseComplaintScreen extends ConsumerStatefulWidget {
  final String? initialProduct;
  final String? initialServiceType;
  const RaiseComplaintScreen({
    super.key,
    this.initialProduct,
    this.initialServiceType,
  });

  @override
  ConsumerState<RaiseComplaintScreen> createState() =>
      _RaiseComplaintScreenState();
}

class _RaiseComplaintScreenState extends ConsumerState<RaiseComplaintScreen> {
  final _formKey = GlobalKey<FormState>();

  String? _selectedProduct;
  String? _selectedBrand;
  late String _selectedServiceType;

  final _modelNoController = TextEditingController();
  final _locationAreaController = TextEditingController();
  final _remarksController = TextEditingController();

  final List<File> _selectedImages = [];
  final ImagePicker _picker = ImagePicker();

  bool _isSubmitting = false;
  String _uploadProgressText = '';

  @override
  void initState() {
    super.initState();
    _selectedProduct = widget.initialProduct;
    _selectedServiceType = widget.initialServiceType ?? 'Repairing';
    // Pre-fill user location if available
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        ref.read(userDataProvider(user.uid).future).then((userData) {
          if (mounted && userData.userAddress.isNotEmpty) {
            _locationAreaController.text = userData.userAddress;
          }
        }).catchError((_) {});
      }
    });
  }

  @override
  void dispose() {
    _modelNoController.dispose();
    _locationAreaController.dispose();
    _remarksController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 70,
        maxWidth: 1280,
      );
      if (picked != null) {
        setState(() {
          _selectedImages.add(File(picked.path));
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error selecting image: $e")),
      );
    }
  }

  void _showImageSourceDialog() {
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 16.h),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                InkWell(
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickImage(ImageSource.camera);
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 28.r,
                        backgroundColor:
                            AppConstants.primaryColor.withOpacity(0.1),
                        child: const Icon(
                          Iconsax.camera,
                          color: AppConstants.primaryColor,
                        ),
                      ),
                      SizedBox(height: 8.h),
                      Text("Camera", style: TextStyle(fontSize: 13.sp)),
                    ],
                  ),
                ),
                InkWell(
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickImage(ImageSource.gallery);
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 28.r,
                        backgroundColor: Colors.blue.withOpacity(0.1),
                        child: const Icon(Iconsax.gallery, color: Colors.blue),
                      ),
                      SizedBox(height: 8.h),
                      Text("Gallery", style: TextStyle(fontSize: 13.sp)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _submitComplaint() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedProduct == null || _selectedProduct!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please select a Product"),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (_selectedBrand == null || _selectedBrand!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please select a Brand"),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please login to submit ticket")),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
      _uploadProgressText = "Preparing submission...";
    });

    try {
      final repo = ref.read(complaintRepositoryProvider);

      // Upload photos
      final List<String> photoUrls = [];
      for (int i = 0; i < _selectedImages.length; i++) {
        setState(() {
          _uploadProgressText =
              "Uploading photo ${i + 1} of ${_selectedImages.length}...";
        });
        final url = await repo.uploadComplaintPhoto(
          imageFile: _selectedImages[i],
          customerId: user.uid,
        );
        photoUrls.add(url);
      }

      setState(() {
        _uploadProgressText = "Saving ticket request...";
      });

      // Get user profile for phone/name
      final userDoc = await ref.read(userDataProvider(user.uid).future);

      final ticketId = await repo.createComplaint(
        customerId: user.uid,
        customerName: userDoc.name.isNotEmpty
            ? userDoc.name
            : (user.displayName ?? 'Customer'),
        customerPhone: userDoc.phoneNumber.isNotEmpty
            ? userDoc.phoneNumber
            : (user.phoneNumber ?? ''),
        customerAddress: userDoc.userAddress,
        locationArea: _locationAreaController.text.trim(),
        productName: _selectedProduct!,
        brandName: _selectedBrand!,
        modelNo: _modelNoController.text.trim(),
        serviceType: _selectedServiceType,
        remarks: _remarksController.text.trim(),
        photoUrls: photoUrls,
      );

      // Send Push Notification to Admin
      await NotificationService.notifyAdminOnNewComplaint(
        complaintId: ticketId,
        customerName: userDoc.name.isNotEmpty
            ? userDoc.name
            : (user.displayName ?? 'Customer'),
        productName: _selectedProduct!,
        serviceType: _selectedServiceType,
        locationArea: _locationAreaController.text.trim(),
      );

      if (!mounted) return;

      // Show success dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16.r),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: EdgeInsets.all(16.w),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Iconsax.tick_circle,
                    size: 50.sp,
                    color: Colors.green,
                  ),
                ),
                SizedBox(height: 16.h),
                Text(
                  "Complaint Raised!",
                  style: TextStyle(
                    fontSize: 20.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8.h),
                Text(
                  "Ticket has been sent to Admin. A verified Service Provider will be assigned shortly.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.sp,
                    color: Colors.grey.shade600,
                  ),
                ),
                SizedBox(height: 20.h),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppConstants.primaryColor,
                    ),
                    onPressed: () {
                      Navigator.pop(ctx); // Close dialog
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CustomerTicketsScreen(),
                        ),
                      );
                    },
                    child: const Text(
                      "View My Tickets",
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Submission failed: $e")),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _uploadProgressText = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(activeProductsMasterProvider);
    final brandsAsync = ref.watch(activeBrandsMasterProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text(
          "Raise Complaint / Service",
          style: TextStyle(
            color: Colors.black,
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20.w),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Book a Repair, Installation or Service",
                  style: TextStyle(
                    fontSize: 14.sp,
                    color: Colors.grey.shade600,
                  ),
                ),
                SizedBox(height: 20.h),

                // 1. BRAND (From Master)
                Text(
                  "Brand *",
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 6.h),
                Builder(
                  builder: (context) {
                    final names = brandsAsync.maybeWhen(
                      data: (list) => list.isNotEmpty
                          ? list.map((b) => b.name).toList()
                          : const [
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
                            ],
                      orElse: () => const [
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
                      ],
                    );

                    return DropdownButtonFormField<String>(
                      value: names.contains(_selectedBrand) ? _selectedBrand : null,
                      isExpanded: true,
                      hint: const Text("Select Brand from Master"),
                      items: names.map((b) {
                        return DropdownMenuItem(value: b, child: Text(b));
                      }).toList(),
                      onChanged: (val) => setState(() => _selectedBrand = val),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(
                          Iconsax.tag,
                          color: AppConstants.primaryColor,
                        ),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                      ),
                    );
                  },
                ),

                SizedBox(height: 16.h),

                // 2. PRODUCT (From Master)
                Text(
                  "Product *",
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 6.h),
                Builder(
                  builder: (context) {
                    final names = productsAsync.maybeWhen(
                      data: (list) => list.isNotEmpty
                          ? list.map((p) => p.name).toList()
                          : const [
                              'Smart Board Panel',
                              'PTZ Camera',
                              'Mic',
                              'Lights',
                              'Projector',
                              'Audio Speaker System',
                            ],
                      orElse: () => const [
                        'Smart Board Panel',
                        'PTZ Camera',
                        'Mic',
                        'Lights',
                        'Projector',
                        'Audio Speaker System',
                      ],
                    );

                    return DropdownButtonFormField<String>(
                      value: names.contains(_selectedProduct) ? _selectedProduct : null,
                      isExpanded: true,
                      hint: const Text("Select Product from Master"),
                      items: names.map((p) {
                        return DropdownMenuItem(value: p, child: Text(p));
                      }).toList(),
                      onChanged: (val) => setState(() => _selectedProduct = val),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(
                          Iconsax.box,
                          color: AppConstants.primaryColor,
                        ),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                      ),
                    );
                  },
                ),

                SizedBox(height: 16.h),

                // 3. MODEL NO
                Text(
                  "Model No (Optional)",
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 6.h),
                TextFormField(
                  controller: _modelNoController,
                  decoration: InputDecoration(
                    hintText: "e.g. 75-Inch 4K, PTZ-20X, etc.",
                    prefixIcon: const Icon(
                      Iconsax.barcode,
                      color: AppConstants.primaryColor,
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                  ),
                ),

                SizedBox(height: 16.h),

                // 4. SERVICE TYPE
                Text(
                  "Service Type *",
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 8.h),
                Row(
                  children: ['Installation', 'Repairing', 'Service'].map((type) {
                    final isSelected = _selectedServiceType == type;
                    return Padding(
                      padding: EdgeInsets.only(right: 8.w),
                      child: ChoiceChip(
                        selected: isSelected,
                        label: Text(type),
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.w600,
                          fontSize: 13.sp,
                        ),
                        selectedColor: AppConstants.primaryColor,
                        backgroundColor: Colors.grey.shade100,
                        onSelected: (_) {
                          setState(() => _selectedServiceType = type);
                        },
                      ),
                    );
                  }).toList(),
                ),

                SizedBox(height: 16.h),

                // 5. LOCATION AREA
                Text(
                  "Location / Operating Area *",
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 6.h),
                TextFormField(
                  controller: _locationAreaController,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? "Please enter your location area"
                      : null,
                  decoration: InputDecoration(
                    hintText: "e.g. Okhla Phase 2, South Delhi",
                    prefixIcon: const Icon(
                      Iconsax.location,
                      color: AppConstants.primaryColor,
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                  ),
                ),

                SizedBox(height: 16.h),

                // 6. REMARKS / ISSUE
                Text(
                  "Remarks / Problem Description *",
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 6.h),
                TextFormField(
                  controller: _remarksController,
                  maxLines: 3,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? "Please describe the problem or requirement"
                      : null,
                  decoration: InputDecoration(
                    hintText: "Explain what is wrong or needs installation...",
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                  ),
                ),

                SizedBox(height: 20.h),

                // 7. PHOTO (CAMERA / GALLERY)
                Text(
                  "Attach Photos (Camera / Gallery)",
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 8.h),

                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      // Add Button
                      InkWell(
                        onTap: _showImageSourceDialog,
                        child: Container(
                          height: 75.h,
                          width: 75.h,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(10.r),
                            border: Border.all(
                              color: Colors.grey.shade300,
                              style: BorderStyle.solid,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Iconsax.camera,
                                color: AppConstants.primaryColor,
                                size: 24.sp,
                              ),
                              SizedBox(height: 4.h),
                              Text(
                                "Add Photo",
                                style: TextStyle(
                                  fontSize: 10.sp,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(width: 10.w),

                      // Image Previews
                      ..._selectedImages.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final imgFile = entry.value;
                        return Stack(
                          children: [
                            Container(
                              height: 75.h,
                              width: 75.h,
                              margin: EdgeInsets.only(right: 10.w),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10.r),
                                image: DecorationImage(
                                  image: FileImage(imgFile),
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            Positioned(
                              top: 2,
                              right: 12.w,
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _selectedImages.removeAt(idx);
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: const BoxDecoration(
                                    color: Colors.red,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.close,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      }),
                    ],
                  ),
                ),

                SizedBox(height: 30.h),

                // Submit Button
                if (_isSubmitting) ...[
                  Center(
                    child: Column(
                      children: [
                        const CircularProgressIndicator(),
                        SizedBox(height: 8.h),
                        Text(
                          _uploadProgressText,
                          style: TextStyle(
                            fontSize: 13.sp,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  SizedBox(
                    width: double.infinity,
                    height: 52.h,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppConstants.primaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                      onPressed: _submitComplaint,
                      child: Text(
                        "Submit Complaint Request",
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

