import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';

class AdminPayment {
  const AdminPayment({
    required this.id,
    required this.amount,
    required this.status,
    this.projectTitle,
  });

  final String id;
  final double amount;
  final String status;
  final String? projectTitle;

  factory AdminPayment.fromJson(Map<String, dynamic> json) => AdminPayment(
        id: json['id'] as String,
        amount: double.tryParse('${json['amount'] ?? 0}') ?? 0,
        status: json['status']?.toString() ?? json['escrow']?['status']?.toString() ?? 'held',
        projectTitle: json['escrow']?['contract']?['project']?['title']?.toString(),
      );
}

class PaymentFilters {
  const PaymentFilters({this.status, this.search = ''});
  final String? status;
  final String search;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PaymentFilters &&
          runtimeType == other.runtimeType &&
          status == other.status &&
          search == other.search;

  @override
  int get hashCode => Object.hash(status, search);
}

List<dynamic> _extractList(dynamic body) {
  if (body is List) return body;
  if (body is Map<String, dynamic>) {
    final data = body['data'];
    if (data is List) return data;
    final items = body['items'];
    if (items is List) return items;
  }
  return const [];
}

final adminPaymentsProvider =
    FutureProvider.family<List<AdminPayment>, PaymentFilters>((ref, filters) async {
  final res = await ref.read(apiClientProvider).dio.get(ApiEndpoints.payments);
  var all = _extractList(res.data)
      .whereType<Map<String, dynamic>>()
      .map(AdminPayment.fromJson)
      .toList();
  if (filters.status != null && filters.status!.isNotEmpty) {
    all = all.where((p) => p.status == filters.status).toList();
  }
  final q = filters.search.trim().toLowerCase();
  if (q.isEmpty) return all;
  return all
      .where((p) =>
          p.id.toLowerCase().contains(q) ||
          (p.projectTitle?.toLowerCase().contains(q) ?? false))
      .toList();
});
