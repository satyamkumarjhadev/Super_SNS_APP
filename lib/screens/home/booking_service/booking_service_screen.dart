import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:khujo_app/appconstants/appconstants.dart';
import 'package:khujo_app/provider/datas_provider.dart';
import 'package:khujo_app/screens/home/booking_service/booking_service_widget.dart';

class BookingServiceScreen extends ConsumerStatefulWidget {
  const BookingServiceScreen({super.key});

  @override
  ConsumerState<BookingServiceScreen> createState() =>
      _BookingServiceScreenState();
}

class _BookingServiceScreenState extends ConsumerState<BookingServiceScreen> {
  int selectedIndex = 0;
  String? selectedCategory;

  @override
  Widget build(BuildContext context) {
    final allCategoriesAsync = ref.watch(allCategoriesListProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF7F6F6),
      body: allCategoriesAsync.when(
        data: (allCategoriesData) {
          if (allCategoriesData.isEmpty) {
            return const Center(child: Text("No Categories Available"));
          }

          // Set default selected category on first load
          selectedCategory ??= allCategoriesData.first.title;

          return SingleChildScrollView(
            child: Column(
              children: [
                SizedBox(height: 10.h),
                GridView.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    childAspectRatio: 0.9,
                    crossAxisSpacing: 8.w,
                    mainAxisSpacing: 8.h,
                  ),
                  padding: EdgeInsets.symmetric(horizontal: 4.w),
                  itemCount: allCategoriesData.length,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemBuilder: (context, index) {
                    final data = allCategoriesData[index];
                    final isSelected = selectedIndex == index;
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          selectedIndex = index;
                          selectedCategory = data.title;
                        });
                      },
                      child: Card(
                        color: isSelected
                            ? AppConstants.primaryColor
                            : Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        elevation: isSelected ? 4 : 1,
                        child: Padding(
                          padding: EdgeInsets.all(8.r),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Expanded(
                                child: CachedNetworkImage(
                                  imageUrl: data.icon,
                                  fit: BoxFit.contain,
                                  color: isSelected ? Colors.white : null,
                                  colorBlendMode: isSelected
                                      ? BlendMode.srcIn
                                      : null,
                                  placeholder: (_, __) => Center(
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: isSelected
                                          ? Colors.white
                                          : AppConstants.primaryColor,
                                    ),
                                  ),
                                  errorWidget: (_, __, ___) => Icon(
                                    Icons.image_not_supported_outlined,
                                    color: isSelected
                                        ? Colors.white
                                        : Colors.grey,
                                    size: 24.sp,
                                  ),
                                ),
                              ),
                              SizedBox(height: 5.h),
                              Text(
                                data.title,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: isSelected
                                      ? Colors.white
                                      : Colors.black87,
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
                SizedBox(height: 20.h),
                if (selectedCategory != null)
                  BookingServiceWidget(
                    serviceCategoryName: selectedCategory!,
                  ),
              ],
            ),
          );
        },
        error: (err, _) => Center(child: Text(err.toString())),
        loading: () => const Center(child: CircularProgressIndicator()),
      ),
    );
  }
}
