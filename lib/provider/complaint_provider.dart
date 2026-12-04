import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khujo_app/models/complaint_model.dart';
import 'package:khujo_app/repository/complaint_repository.dart';

final complaintRepositoryProvider = Provider<ComplaintRepository>((ref) {
  return ComplaintRepository();
});

// Stream customer complaints
final customerComplaintsProvider =
    StreamProvider.family<List<ComplaintModel>, String>((ref, customerId) {
  final repo = ref.watch(complaintRepositoryProvider);
  return repo.getCustomerComplaints(customerId);
});

// Admin: Stream all complaints with status filter
final adminComplaintsProvider =
    StreamProvider.family<List<ComplaintModel>, String?>((ref, statusFilter) {
  final repo = ref.watch(complaintRepositoryProvider);
  return repo.getAllComplaints(statusFilter: statusFilter);
});

// Provider: Stream assigned complaints
final providerAssignedComplaintsProvider =
    StreamProvider.family<List<ComplaintModel>, String>((ref, providerId) {
  final repo = ref.watch(complaintRepositoryProvider);
  return repo.getAssignedComplaints(providerId);
});

