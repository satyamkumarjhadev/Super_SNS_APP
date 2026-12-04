import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khujo_app/models/user_model.dart';
import 'package:khujo_app/repository/auth_repository.dart';
import 'package:khujo_app/repository/user_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository();
});

final userRepositoryProvider = Provider<UserRepository>((ref) {
  return UserRepository();
});

// To get userData by Id
final userDataProvider = StreamProvider.family<UserModel, String>((
  ref,
  userId,
) {
  final repo = ref.watch(userRepositoryProvider);
  return repo.getUserDataById(userId);
});

// Admin: Stream of pending Service Providers
final pendingServiceProvidersProvider = StreamProvider<List<UserModel>>((ref) {
  final repo = ref.watch(userRepositoryProvider);
  return repo.getPendingServiceProviders();
});

// Admin: Stream of all service providers
final allServiceProvidersProvider = StreamProvider<List<UserModel>>((ref) {
  final repo = ref.watch(userRepositoryProvider);
  return repo.getAllServiceProviders();
});

// Admin: Stream of all users
final allUsersProvider = StreamProvider.family<List<UserModel>, String?>((ref, filterType) {
  final repo = ref.watch(userRepositoryProvider);
  return repo.getAllUsers(filterType: filterType);
});
