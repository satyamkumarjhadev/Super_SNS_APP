import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khujo_app/models/master_model.dart';
import 'package:khujo_app/repository/master_repository.dart';

final masterRepositoryProvider = Provider<MasterRepository>((ref) {
  return MasterRepository();
});

// Stream of products master
final productsMasterProvider = StreamProvider<List<ProductMasterModel>>((ref) {
  final repo = ref.watch(masterRepositoryProvider);
  return repo.getProductsMaster();
});

// Stream of active products master (for customer or SP booking dropdowns)
final activeProductsMasterProvider =
    StreamProvider<List<ProductMasterModel>>((ref) {
  final repo = ref.watch(masterRepositoryProvider);
  return repo.getProductsMaster(activeOnly: true);
});

// Stream of brands master
final brandsMasterProvider = StreamProvider<List<BrandMasterModel>>((ref) {
  final repo = ref.watch(masterRepositoryProvider);
  return repo.getBrandsMaster();
});

// Stream of active brands master (for customer or SP booking dropdowns)
final activeBrandsMasterProvider =
    StreamProvider<List<BrandMasterModel>>((ref) {
  final repo = ref.watch(masterRepositoryProvider);
  return repo.getBrandsMaster(activeOnly: true);
});

