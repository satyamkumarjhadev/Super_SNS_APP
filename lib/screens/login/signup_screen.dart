import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import 'package:iconsax/iconsax.dart';
import 'package:khujo_app/appconstants/appconstants.dart';
import 'package:khujo_app/provider/user_provider.dart';
import 'package:khujo_app/screens/login/login_screen.dart';
import 'package:khujo_app/screens/login/sp_pending_screen.dart';
import 'package:khujo_app/screens/m_screen.dart';
import 'package:khujo_app/services/notifiction_service.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  final String initialRole;
  const SignUpScreen({super.key, this.initialRole = 'Customer'});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  late String _selectedRole; // 'Customer' or 'Service Provider'
  final _customerFormKey = GlobalKey<FormState>();
  final _providerFormKey = GlobalKey<FormState>();

  // Customer Controllers
  final _custNameController = TextEditingController();
  final _custEmailController = TextEditingController();
  final _custPhoneController = TextEditingController();
  final _custPasswordController = TextEditingController();

  // Provider Controllers
  final _spNameController = TextEditingController();
  final _spEmailController = TextEditingController();
  final _spPhoneController = TextEditingController();
  final _spPasswordController = TextEditingController();
  final _spAddressController = TextEditingController();
  final _spServiceAreaController = TextEditingController();
  final _spGstController = TextEditingController();

  // Selected Service Types for Provider
  final List<String> _availableServiceTypes = [
    'Installation',
    'Service',
    'Repair',
  ];
  final Set<String> _selectedServiceTypes = {'Service'};

  // Profile Images
  File? _customerImage;
  File? _providerImage;
  final ImagePicker _picker = ImagePicker();

  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.initialRole;
  }

  @override
  void dispose() {
    _custNameController.dispose();
    _custEmailController.dispose();
    _custPhoneController.dispose();
    _custPasswordController.dispose();

    _spNameController.dispose();
    _spEmailController.dispose();
    _spPhoneController.dispose();
    _spPasswordController.dispose();
    _spAddressController.dispose();
    _spServiceAreaController.dispose();
    _spGstController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(bool isCustomer, ImageSource source) async {
    try {
      final pickedFile = await _picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1000,
        maxHeight: 1000,
      );
      if (pickedFile != null) {
        setState(() {
          if (isCustomer) {
            _customerImage = File(pickedFile.path);
          } else {
            _providerImage = File(pickedFile.path);
          }
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Failed to select image: $e"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showImagePickerModal(bool isCustomer) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (ctx) {
        final hasImage = isCustomer ? _customerImage != null : _providerImage != null;
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40.w,
                  height: 4.h,
                  margin: EdgeInsets.only(bottom: 16.h),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
                Text(
                  isCustomer ? "Profile Photo" : "Provider / Business Logo",
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                SizedBox(height: 18.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildPickerOption(
                      icon: Iconsax.camera,
                      label: "Camera",
                      color: AppConstants.primaryColor,
                      onTap: () {
                        Navigator.pop(ctx);
                        _pickImage(isCustomer, ImageSource.camera);
                      },
                    ),
                    _buildPickerOption(
                      icon: Iconsax.gallery,
                      label: "Gallery",
                      color: Colors.deepPurple,
                      onTap: () {
                        Navigator.pop(ctx);
                        _pickImage(isCustomer, ImageSource.gallery);
                      },
                    ),
                    if (hasImage)
                      _buildPickerOption(
                        icon: Iconsax.trash,
                        label: "Remove",
                        color: Colors.red,
                        onTap: () {
                          Navigator.pop(ctx);
                          setState(() {
                            if (isCustomer) {
                              _customerImage = null;
                            } else {
                              _providerImage = null;
                            }
                          });
                        },
                      ),
                  ],
                ),
                SizedBox(height: 12.h),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPickerOption({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: EdgeInsets.all(14.w),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 26.sp),
          ),
          SizedBox(height: 8.h),
          Text(
            label,
            style: TextStyle(
              fontSize: 13.sp,
              fontWeight: FontWeight.w500,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleCustomerSignUp() async {
    if (!_customerFormKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final authRepo = ref.read(authRepositoryProvider);
      await authRepo.signUpCustomer(
        name: _custNameController.text.trim(),
        email: _custEmailController.text.trim(),
        phoneNumber: _custPhoneController.text.trim(),
        password: _custPasswordController.text,
        profileImage: _customerImage,
      );

      // Save FCM token for notifications
      NotificationService.refreshAndSaveToken().catchError((_) {});

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Account created successfully!"),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const MScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll("Exception: ", "")),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleProviderSignUp() async {
    if (!_providerFormKey.currentState!.validate()) return;

    if (_selectedServiceTypes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please select at least one Service Type"),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final authRepo = ref.read(authRepositoryProvider);
      await authRepo.signUpServiceProvider(
        name: _spNameController.text.trim(),
        email: _spEmailController.text.trim(),
        phoneNumber: _spPhoneController.text.trim(),
        password: _spPasswordController.text,
        address: _spAddressController.text.trim(),
        serviceTypes: _selectedServiceTypes.toList(),
        serviceArea: _spServiceAreaController.text.trim(),
        gstNumber: _spGstController.text.trim(),
        profileImage: _providerImage,
      );

      // Save FCM token for notifications
      NotificationService.refreshAndSaveToken().catchError((_) {});

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Service Provider registered! Under Admin review."),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const SpPendingApprovalScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll("Exception: ", "")),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text(
          "Create Account",
          style: TextStyle(
            fontSize: 20.sp,
            fontWeight: FontWeight.w600,
            color: Colors.black,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 12.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Join SuperSnS",
                style: TextStyle(
                  fontSize: 26.sp,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                "Sign up as a Customer or Service Provider",
                style: TextStyle(
                  fontSize: 14.sp,
                  color: Colors.grey.shade600,
                ),
              ),
              SizedBox(height: 20.h),

              // Role Toggle Selector
              Container(
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                padding: EdgeInsets.all(4.w),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedRole = 'Customer'),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: EdgeInsets.symmetric(vertical: 12.h),
                          decoration: BoxDecoration(
                            color: _selectedRole == 'Customer'
                                ? AppConstants.primaryColor
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10.r),
                            boxShadow: _selectedRole == 'Customer'
                                ? [
                                    BoxConstraints().isNormalized
                                        ? BoxShadow(
                                            color: AppConstants.primaryColor
                                                .withOpacity(0.3),
                                            blurRadius: 4,
                                            offset: const Offset(0, 2),
                                          )
                                        : const BoxShadow(),
                                  ]
                                : [],
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            "Customer",
                            style: TextStyle(
                              fontSize: 15.sp,
                              fontWeight: FontWeight.w600,
                              color: _selectedRole == 'Customer'
                                  ? Colors.white
                                  : Colors.grey.shade700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () =>
                            setState(() => _selectedRole = 'Service Provider'),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: EdgeInsets.symmetric(vertical: 12.h),
                          decoration: BoxDecoration(
                            color: _selectedRole == 'Service Provider'
                                ? AppConstants.primaryColor
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10.r),
                            boxShadow: _selectedRole == 'Service Provider'
                                ? [
                                    BoxConstraints().isNormalized
                                        ? BoxShadow(
                                            color: AppConstants.primaryColor
                                                .withOpacity(0.3),
                                            blurRadius: 4,
                                            offset: const Offset(0, 2),
                                          )
                                        : const BoxShadow(),
                                  ]
                                : [],
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            "Service Provider",
                            style: TextStyle(
                              fontSize: 15.sp,
                              fontWeight: FontWeight.w600,
                              color: _selectedRole == 'Service Provider'
                                  ? Colors.white
                                  : Colors.grey.shade700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 24.h),

              // Render corresponding form
              if (_selectedRole == 'Customer')
                _buildCustomerForm()
              else
                _buildServiceProviderForm(),

              SizedBox(height: 24.h),

              // Bottom Already Have Account link
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "Already have an account? ",
                    style: TextStyle(
                      fontSize: 14.sp,
                      color: Colors.grey.shade700,
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                      );
                    },
                    child: Text(
                      "Sign In",
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.bold,
                        color: AppConstants.primaryColor,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 20.h),
            ],
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // CUSTOMER SIGNUP FORM
  // -------------------------------------------------------------
  Widget _buildCustomerForm() {
    return Form(
      key: _customerFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildAvatarPicker(
            imageFile: _customerImage,
            onTap: () => _showImagePickerModal(true),
            label: "Add Profile Photo (Optional)",
            placeholderIcon: Iconsax.user,
          ),
          _buildTextField(
            controller: _custNameController,
            label: "Full Name",
            hint: "Enter your full name",
            icon: Iconsax.user,
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? "Please enter your name" : null,
          ),
          SizedBox(height: 16.h),
          _buildTextField(
            controller: _custEmailController,
            label: "Email Address",
            hint: "Enter your email",
            icon: Iconsax.sms,
            keyboardType: TextInputType.emailAddress,
            validator: (v) {
              if (v == null || v.trim().isEmpty) return "Please enter your email";
              if (!RegExp(r"^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$").hasMatch(v.trim())) {
                return "Enter a valid email address";
              }
              return null;
            },
          ),
          SizedBox(height: 16.h),
          _buildTextField(
            controller: _custPhoneController,
            label: "Mobile Number",
            hint: "Enter 10-digit phone number",
            icon: Iconsax.call,
            keyboardType: TextInputType.phone,
            validator: (v) {
              if (v == null || v.trim().isEmpty) return "Please enter phone number";
              if (v.trim().length < 10) return "Enter valid 10-digit number";
              return null;
            },
          ),
          SizedBox(height: 16.h),
          _buildTextField(
            controller: _custPasswordController,
            label: "Password",
            hint: "At least 6 characters",
            icon: Iconsax.lock,
            isPassword: true,
            validator: (v) {
              if (v == null || v.length < 6) {
                return "Password must be at least 6 characters";
              }
              return null;
            },
          ),
          SizedBox(height: 24.h),
          _buildSubmitButton(
            title: "Sign Up as Customer",
            onPressed: _handleCustomerSignUp,
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // SERVICE PROVIDER SIGNUP FORM
  // -------------------------------------------------------------
  Widget _buildServiceProviderForm() {
    return Form(
      key: _providerFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildAvatarPicker(
            imageFile: _providerImage,
            onTap: () => _showImagePickerModal(false),
            label: "Add Logo / Profile Photo (Optional)",
            placeholderIcon: Iconsax.shop,
          ),
          _buildTextField(
            controller: _spNameController,
            label: "Provider / Business Name",
            hint: "Enter provider or business name",
            icon: Iconsax.user,
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? "Please enter name" : null,
          ),
          SizedBox(height: 16.h),
          _buildTextField(
            controller: _spEmailController,
            label: "Email Address",
            hint: "Enter business email",
            icon: Iconsax.sms,
            keyboardType: TextInputType.emailAddress,
            validator: (v) {
              if (v == null || v.trim().isEmpty) return "Please enter email";
              if (!RegExp(r"^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$").hasMatch(v.trim())) {
                return "Enter a valid email address";
              }
              return null;
            },
          ),
          SizedBox(height: 16.h),
          _buildTextField(
            controller: _spPhoneController,
            label: "Mobile Number",
            hint: "Enter 10-digit phone number",
            icon: Iconsax.call,
            keyboardType: TextInputType.phone,
            validator: (v) {
              if (v == null || v.trim().isEmpty) return "Please enter phone number";
              if (v.trim().length < 10) return "Enter valid 10-digit number";
              return null;
            },
          ),
          SizedBox(height: 16.h),
          _buildTextField(
            controller: _spPasswordController,
            label: "Password",
            hint: "At least 6 characters",
            icon: Iconsax.lock,
            isPassword: true,
            validator: (v) {
              if (v == null || v.length < 6) {
                return "Password must be at least 6 characters";
              }
              return null;
            },
          ),
          SizedBox(height: 16.h),
          _buildTextField(
            controller: _spAddressController,
            label: "Business / Workshop Address",
            hint: "Complete street address, city, pincode",
            icon: Iconsax.location,
            maxLines: 2,
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? "Please enter address" : null,
          ),
          SizedBox(height: 16.h),

          // Service Type Chips
          Text(
            "Service Type Offered",
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          SizedBox(height: 8.h),
          Wrap(
            spacing: 8.w,
            children: _availableServiceTypes.map((type) {
              final isSelected = _selectedServiceTypes.contains(type);
              return FilterChip(
                selected: isSelected,
                label: Text(type),
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.w500,
                  fontSize: 13.sp,
                ),
                selectedColor: AppConstants.primaryColor,
                backgroundColor: Colors.grey.shade100,
                checkmarkColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.r),
                  side: BorderSide(
                    color: isSelected
                        ? AppConstants.primaryColor
                        : Colors.grey.shade300,
                  ),
                ),
                onSelected: (selected) {
                  setState(() {
                    if (selected) {
                      _selectedServiceTypes.add(type);
                    } else {
                      _selectedServiceTypes.remove(type);
                    }
                  });
                },
              );
            }).toList(),
          ),
          SizedBox(height: 16.h),

          _buildTextField(
            controller: _spServiceAreaController,
            label: "Service Area (City / Radius)",
            hint: "e.g. South Delhi, 15 km radius",
            icon: Iconsax.routing,
            validator: (v) => (v == null || v.trim().isEmpty)
                ? "Please enter your service area"
                : null,
          ),
          SizedBox(height: 16.h),
          _buildTextField(
            controller: _spGstController,
            label: "GST Number",
            hint: "Enter 15-character GSTIN (or NA)",
            icon: Iconsax.receipt_2,
            validator: (v) => (v == null || v.trim().isEmpty)
                ? "Please enter GST number or NA"
                : null,
          ),
          SizedBox(height: 24.h),
          _buildSubmitButton(
            title: "Register as Service Provider",
            onPressed: _handleProviderSignUp,
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // REUSABLE UI HELPERS
  // -------------------------------------------------------------
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    bool isPassword = false,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        SizedBox(height: 6.h),
        TextFormField(
          controller: controller,
          obscureText: isPassword ? _obscurePassword : false,
          keyboardType: keyboardType,
          maxLines: maxLines,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(fontSize: 14.sp, color: Colors.grey.shade400),
            prefixIcon: Icon(icon, color: AppConstants.primaryColor, size: 20.sp),
            suffixIcon: isPassword
                ? IconButton(
                    icon: Icon(
                      _obscurePassword ? Iconsax.eye_slash : Iconsax.eye,
                      size: 20.sp,
                      color: Colors.grey,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  )
                : null,
            filled: true,
            fillColor: Colors.grey.shade50,
            contentPadding:
                EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide:
                  const BorderSide(color: AppConstants.primaryColor, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAvatarPicker({
    required File? imageFile,
    required VoidCallback onTap,
    required String label,
    IconData placeholderIcon = Iconsax.user,
  }) {
    return Center(
      child: Padding(
        padding: EdgeInsets.only(bottom: 16.h),
        child: Column(
          children: [
            GestureDetector(
              onTap: onTap,
              child: Stack(
                children: [
                  Container(
                    width: 92.w,
                    height: 92.w,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.grey.shade100,
                      border: Border.all(
                        color: imageFile != null
                            ? AppConstants.primaryColor
                            : Colors.grey.shade300,
                        width: 2.w,
                      ),
                      image: imageFile != null
                          ? DecorationImage(
                              image: FileImage(imageFile),
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    child: imageFile == null
                        ? Icon(
                            placeholderIcon,
                            size: 40.sp,
                            color: Colors.grey.shade400,
                          )
                        : null,
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      padding: EdgeInsets.all(7.w),
                      decoration: BoxDecoration(
                        color: AppConstants.primaryColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.15),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Icon(
                        Iconsax.camera,
                        size: 15.sp,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.sp,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmitButton({
    required String title,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 52.h,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppConstants.primaryColor,
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.r),
          ),
        ),
        onPressed: _isLoading ? null : onPressed,
        child: _isLoading
            ? const SizedBox(
                height: 24,
                width: 24,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.5,
                ),
              )
            : Text(
                title,
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
      ),
    );
  }
}

