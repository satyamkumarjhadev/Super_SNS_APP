import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:iconsax/iconsax.dart';
import 'package:khujo_app/appconstants/appconstants.dart';
import 'package:khujo_app/models/master_model.dart';
import 'package:khujo_app/provider/master_provider.dart';

class AdminMastersScreen extends ConsumerStatefulWidget {
  const AdminMastersScreen({super.key});

  @override
  ConsumerState<AdminMastersScreen> createState() => _AdminMastersScreenState();
}

class _AdminMastersScreenState extends ConsumerState<AdminMastersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isSeeding = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _seedDefaultMasters() async {
    setState(() => _isSeeding = true);
    try {
      final repo = ref.read(masterRepositoryProvider);
      await repo.seedInitialMasters();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Default Products & Brands seeded into Firebase!"),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Seeding failed: $e"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSeeding = false);
    }
  }

  // Dialog to Add Product
  void _showAddProductDialog() {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.r)),
          title: Text("Add Product Master", style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  labelText: "Product Name*",
                  hintText: "e.g. Smart Board Panel, PTZ Camera",
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10.r)),
                ),
              ),
              SizedBox(height: 12.h),
              TextField(
                controller: descCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: "Description (Optional)",
                  hintText: "Brief description of the product type",
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10.r)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primaryColor),
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                Navigator.pop(ctx);
                await ref.read(masterRepositoryProvider).addProduct(
                      name: nameCtrl.text.trim(),
                      description: descCtrl.text.trim(),
                    );
              },
              child: const Text("Add", style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  // Dialog to Add Brand
  void _showAddBrandDialog() {
    final nameCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.r)),
          title: Text("Add Brand Master", style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold)),
          content: TextField(
            controller: nameCtrl,
            decoration: InputDecoration(
              labelText: "Brand Name*",
              hintText: "e.g. PencilAi, Maxhub, LG",
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10.r)),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppConstants.primaryColor),
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                Navigator.pop(ctx);
                await ref.read(masterRepositoryProvider).addBrand(
                      name: nameCtrl.text.trim(),
                    );
              },
              child: const Text("Add", style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        title: Text(
          "Master Management",
          style: TextStyle(
            color: Colors.black,
            fontSize: 18.sp,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: _isSeeding ? null : _seedDefaultMasters,
            icon: _isSeeding
                ? SizedBox(
                    height: 16.h,
                    width: 16.h,
                    child: const CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Iconsax.cloud_add, size: 18),
            label: Text(
              _isSeeding ? "Syncing..." : "Seed Defaults",
              style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w600),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppConstants.primaryColor,
          unselectedLabelColor: Colors.grey.shade600,
          indicatorColor: AppConstants.primaryColor,
          indicatorWeight: 3,
          tabs: const [
            Tab(text: "Products Master", icon: Icon(Iconsax.box)),
            Tab(text: "Brands Master", icon: Icon(Iconsax.tag)),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppConstants.primaryColor,
        onPressed: () {
          if (_tabController.index == 0) {
            _showAddProductDialog();
          } else {
            _showAddBrandDialog();
          }
        },
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildProductsTab(),
          _buildBrandsTab(),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // PRODUCTS TAB
  // -------------------------------------------------------------
  Widget _buildProductsTab() {
    final productsAsync = ref.watch(productsMasterProvider);

    return productsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text("Error: $e")),
      data: (products) {
        if (products.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Iconsax.box_remove, size: 60.sp, color: Colors.grey),
                SizedBox(height: 14.h),
                Text(
                  "No Products in Master yet",
                  style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 6.h),
                Text(
                  "Tap 'Seed Defaults' at the top or '+' to add.",
                  style: TextStyle(fontSize: 13.sp, color: Colors.grey.shade600),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
          itemCount: products.length,
          itemBuilder: (ctx, index) {
            final p = products[index];
            return Card(
              elevation: 0,
              margin: EdgeInsets.only(bottom: 10.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.r),
                side: BorderSide(color: Colors.grey.shade200),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppConstants.primaryColor.withOpacity(0.1),
                  child: const Icon(
                    Iconsax.category,
                    color: AppConstants.primaryColor,
                  ),
                ),
                title: Text(
                  p.name,
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.bold,
                    color: p.isActive ? Colors.black87 : Colors.grey,
                  ),
                ),
                subtitle: p.description.isNotEmpty
                    ? Text(
                        p.description,
                        style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade600),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      )
                    : null,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Switch(
                      value: p.isActive,
                      activeColor: AppConstants.primaryColor,
                      onChanged: (val) {
                        ref.read(masterRepositoryProvider).updateProduct(
                              id: p.id,
                              name: p.name,
                              description: p.description,
                              isActive: val,
                            );
                      },
                    ),
                    IconButton(
                      icon: const Icon(Iconsax.trash, size: 18, color: Colors.red),
                      onPressed: () {
                        ref.read(masterRepositoryProvider).deleteProduct(p.id);
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // -------------------------------------------------------------
  // BRANDS TAB
  // -------------------------------------------------------------
  Widget _buildBrandsTab() {
    final brandsAsync = ref.watch(brandsMasterProvider);

    return brandsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text("Error: $e")),
      data: (brands) {
        if (brands.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Iconsax.tag_cross, size: 60.sp, color: Colors.grey),
                SizedBox(height: 14.h),
                Text(
                  "No Brands in Master yet",
                  style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 6.h),
                Text(
                  "Tap 'Seed Defaults' at the top or '+' to add.",
                  style: TextStyle(fontSize: 13.sp, color: Colors.grey.shade600),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
          itemCount: brands.length,
          itemBuilder: (ctx, index) {
            final b = brands[index];
            return Card(
              elevation: 0,
              margin: EdgeInsets.only(bottom: 10.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.r),
                side: BorderSide(color: Colors.grey.shade200),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.blue.withOpacity(0.1),
                  child: Text(
                    b.name.isNotEmpty ? b.name[0].toUpperCase() : 'B',
                    style: const TextStyle(
                      color: Colors.blue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                title: Text(
                  b.name,
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.bold,
                    color: b.isActive ? Colors.black87 : Colors.grey,
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Switch(
                      value: b.isActive,
                      activeColor: AppConstants.primaryColor,
                      onChanged: (val) {
                        ref.read(masterRepositoryProvider).updateBrand(
                              id: b.id,
                              name: b.name,
                              isActive: val,
                            );
                      },
                    ),
                    IconButton(
                      icon: const Icon(Iconsax.trash, size: 18, color: Colors.red),
                      onPressed: () {
                        ref.read(masterRepositoryProvider).deleteBrand(b.id);
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

