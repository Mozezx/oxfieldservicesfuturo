import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../../core/cache/cached_remote.dart';
import '../../core/storage/local_db.dart';

class PaymentItemModel {
  const PaymentItemModel({
    required this.id,
    required this.amount,
    required this.status,
    this.projectTitle,
    this.phaseDescription,
    this.paidAt,
  });

  final String id;
  final double amount;
  final String status;
  final String? projectTitle;
  final String? phaseDescription;
  final DateTime? paidAt;

  factory PaymentItemModel.fromJson(Map<String, dynamic> json) =>
      PaymentItemModel(
        id: json['id'] as String,
        amount: double.tryParse(json['amount'].toString()) ?? 0.0,
        status: json['status'] as String? ??
            json['escrow']?['status'] as String? ??
            'held',
        projectTitle: json['escrow']?['contract']?['project']?['title']
            as String?,
        phaseDescription: json['recipientType'] as String?,
        paidAt:
            json['paidAt'] != null ? DateTime.tryParse(json['paidAt']) : null,
      );

  bool get isReleased => status == 'released' || paidAt != null;
}

final paymentsProvider = FutureProvider<List<PaymentItemModel>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final result = await cachedRemote<List<PaymentItemModel>>(
    localDb: ref.read(localDbProvider),
    cacheKey: 'worker:payments:history',
    freshness: const Duration(minutes: 2),
    fetch: () async {
      final res = await api.dio.get(ApiEndpoints.paymentsHistory);
      final data = res.data as List<dynamic>;
      return data
          .map((e) => PaymentItemModel.fromJson(e as Map<String, dynamic>))
          .toList();
    },
    decode: (json) => (json as List<dynamic>)
        .map((e) => PaymentItemModel.fromJson(e as Map<String, dynamic>))
        .toList(),
    encode: (items) => items
        .map(
          (e) => {
            'id': e.id,
            'amount': e.amount,
            'status': e.status,
            'recipientType': e.phaseDescription,
            'paidAt': e.paidAt?.toIso8601String(),
            'escrow': {
              'status': e.status,
              'contract': {
                'project': {'title': e.projectTitle}
              }
            },
          },
        )
        .toList(),
  );
  return result.data;
});

final totalReceivedProvider = Provider<AsyncValue<double>>((ref) {
  return ref.watch(paymentsProvider).whenData(
    (payments) => payments
        .where((p) => p.isReleased)
        .fold(0.0, (sum, p) => sum + p.amount),
  );
});
