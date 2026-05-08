import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';

class AdminSkill {
  const AdminSkill({required this.id, required this.name});
  final String id;
  final String name;

  factory AdminSkill.fromJson(Map<String, dynamic> json) => AdminSkill(
        id: json['id'] as String,
        name: json['name']?.toString() ?? 'Sem nome',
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

final adminSkillsProvider = FutureProvider<List<AdminSkill>>((ref) async {
  final res = await ref.read(apiClientProvider).dio.get(ApiEndpoints.skills);
  return _extractList(res.data).whereType<Map<String, dynamic>>().map(AdminSkill.fromJson).toList();
});
