import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';

class AdminTool {
  const AdminTool({
    required this.id,
    required this.name,
    this.category,
    this.imageUrl,
  });

  final String id;
  final String name;
  final String? category;
  final String? imageUrl;

  factory AdminTool.fromJson(Map<String, dynamic> json) => AdminTool(
        id: json['id'] as String,
        name: json['name']?.toString() ?? 'Sem nome',
        category: json['category']?['name']?.toString() ?? json['categoryName']?.toString(),
        imageUrl: json['imageUrl']?.toString(),
      );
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

final adminToolsProvider = FutureProvider<List<AdminTool>>((ref) async {
  final res = await ref.read(apiClientProvider).dio.get(ApiEndpoints.tools);
  return _extractList(res.data).whereType<Map<String, dynamic>>().map(AdminTool.fromJson).toList();
});
