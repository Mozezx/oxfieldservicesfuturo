import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';

// ── Models ──────────────────────────────────────────────────────────────────

class RequisitionItem {
  const RequisitionItem({
    required this.id,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
    this.productCode,
  });

  final String id;
  final String? productCode;
  final String productName;
  final int quantity;
  final double unitPrice;
  final double lineTotal;

  factory RequisitionItem.fromJson(Map<String, dynamic> j) => RequisitionItem(
        id: j['id'] as String,
        productCode: j['productCode'] as String?,
        productName: j['productName'] as String,
        quantity: j['quantity'] as int,
        unitPrice: double.tryParse(j['unitPrice'].toString()) ?? 0,
        lineTotal: double.tryParse(j['lineTotal'].toString()) ?? 0,
      );
}

class ToolRequisitionModel {
  const ToolRequisitionModel({
    required this.id,
    required this.status,
    required this.items,
    required this.createdAt,
    this.notes,
    this.reviewedAt,
  });

  final String id;
  final String status;
  final List<RequisitionItem> items;
  final DateTime createdAt;
  final String? notes;
  final DateTime? reviewedAt;

  double get total => items.fold(0, (s, i) => s + i.lineTotal);

  bool get isPending => status == 'PENDING_APPROVAL';
  bool get isApproved => status == 'APPROVED';
  bool get isRejected => status == 'REJECTED';
  bool get isDelivered => status == 'DELIVERED';

  factory ToolRequisitionModel.fromJson(Map<String, dynamic> j) =>
      ToolRequisitionModel(
        id: j['id'] as String,
        status: j['status'] as String,
        notes: j['notes'] as String?,
        createdAt: DateTime.parse(j['createdAt'] as String),
        reviewedAt: j['reviewedAt'] != null
            ? DateTime.tryParse(j['reviewedAt'].toString())
            : null,
        items: (j['items'] as List<dynamic>)
            .map((e) => RequisitionItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

// ── Provider ────────────────────────────────────────────────────────────────

class ToolRequisitionsNotifier
    extends AsyncNotifier<List<ToolRequisitionModel>> {
  @override
  Future<List<ToolRequisitionModel>> build() => _fetch();

  Future<List<ToolRequisitionModel>> _fetch() async {
    final api = ref.read(apiClientProvider);
    final res = await api.dio.get(ApiEndpoints.toolRequisitions);
    final raw = res.data;
    final List<dynamic> rows;
    if (raw is List<dynamic>) {
      rows = raw;
    } else if (raw is Map<String, dynamic>) {
      rows = raw['items'] as List<dynamic>? ?? [];
    } else {
      rows = [];
    }
    return rows
        .map((e) => ToolRequisitionModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ToolRequisitionModel> placeOrder({
    required List<Map<String, dynamic>> items,
    String? notes,
  }) async {
    final api = ref.read(apiClientProvider);
    final res = await api.dio.post(
      ApiEndpoints.toolRequisitions,
      data: {'items': items, if (notes != null) 'notes': notes},
    );
    final created =
        ToolRequisitionModel.fromJson(res.data as Map<String, dynamic>);
    state = AsyncData([created, ...state.valueOrNull ?? []]);
    return created;
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetch);
  }
}

final toolRequisitionsProvider =
    AsyncNotifierProvider<ToolRequisitionsNotifier, List<ToolRequisitionModel>>(
  ToolRequisitionsNotifier.new,
);
