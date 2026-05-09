import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../../core/cache/cached_remote.dart';
import '../../core/storage/local_db.dart';

class WorkerProfileModel {
  const WorkerProfileModel({
    required this.id,
    required this.userId,
    required this.rating,
    required this.available,
    required this.shelterCertified,
    this.skills = const [],
    this.name,
    this.email,
    this.avatarUrl,
  });

  final String id;
  final String userId;
  final double rating;
  final bool available;
  final bool shelterCertified;
  final List<String> skills;
  final String? name;
  final String? email;
  final String? avatarUrl;

  factory WorkerProfileModel.fromJson(Map<String, dynamic> json) =>
      WorkerProfileModel(
        id: json['id'] as String,
        userId: json['userId'] as String? ?? '',
        rating: double.tryParse(json['rating']?.toString() ?? '0') ?? 0.0,
        available: json['available'] as bool? ?? true,
        shelterCertified: json['shelterCertified'] as bool? ?? false,
        skills: (json['skills'] as List<dynamic>? ?? [])
            .map((s) => s.toString())
            .toList(),
        name: json['user']?['name'] as String?,
        email: json['user']?['email'] as String?,
        avatarUrl: json['user']?['avatarUrl'] as String?,
      );

  WorkerProfileModel copyWith({
    bool? available,
    List<String>? skills,
    String? avatarUrl,
  }) =>
      WorkerProfileModel(
        id: id,
        userId: userId,
        rating: rating,
        available: available ?? this.available,
        shelterCertified: shelterCertified,
        skills: skills ?? this.skills,
        name: name,
        email: email,
        avatarUrl: avatarUrl ?? this.avatarUrl,
      );
}

final workerProfileProvider = FutureProvider<WorkerProfileModel?>((ref) async {
  final api = ref.watch(apiClientProvider);
  final result = await cachedRemote<WorkerProfileModel?>(
    localDb: ref.read(localDbProvider),
    cacheKey: 'worker:profile:me',
    freshness: const Duration(seconds: 600),
    fetch: () async {
      final res = await api.dio.get(ApiEndpoints.workerMe);
      return WorkerProfileModel.fromJson(res.data as Map<String, dynamic>);
    },
    decode: (json) {
      if (json == null) return null;
      return WorkerProfileModel.fromJson(json as Map<String, dynamic>);
    },
    encode: (value) {
      if (value == null) return null;
      return {
        'id': value.id,
        'userId': value.userId,
        'rating': value.rating,
        'available': value.available,
        'shelterCertified': value.shelterCertified,
        'skills': value.skills,
        'user': {
          'name': value.name,
          'email': value.email,
          'avatarUrl': value.avatarUrl,
        },
      };
    },
  );
  return result.data;
});

class WorkerProfileNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> toggleAvailability(bool available) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final api = ref.read(apiClientProvider);
      await api.dio.patch(
        ApiEndpoints.workerMe,
        data: {'available': available},
      );
      ref.invalidate(workerProfileProvider);
    });
  }

  Future<void> updateSkills(List<String> skills) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final api = ref.read(apiClientProvider);
      await api.dio.patch(
        ApiEndpoints.workerMe,
        data: {'skills': skills},
      );
      ref.invalidate(workerProfileProvider);
    });
  }
}

final workerProfileNotifierProvider =
    AsyncNotifierProvider<WorkerProfileNotifier, void>(WorkerProfileNotifier.new);

class PredefinedSkill {
  const PredefinedSkill({required this.id, required this.name, required this.label});
  final String id;
  final String name;
  final String label;

  factory PredefinedSkill.fromJson(Map<String, dynamic> json) => PredefinedSkill(
        id: json['id'] as String,
        name: json['name'] as String,
        label: json['label'] as String,
      );
}

final predefinedSkillsProvider =
    FutureProvider<List<PredefinedSkill>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final result = await cachedRemote<List<PredefinedSkill>>(
    localDb: ref.read(localDbProvider),
    cacheKey: 'worker:profile:skillsCatalog',
    freshness: const Duration(hours: 24),
    fetch: () async {
      final res = await api.dio.get(ApiEndpoints.skills);
      final list = res.data as List<dynamic>;
      return list
          .map((e) => PredefinedSkill.fromJson(e as Map<String, dynamic>))
          .toList();
    },
    decode: (json) => (json as List<dynamic>)
        .map((e) => PredefinedSkill.fromJson(e as Map<String, dynamic>))
        .toList(),
    encode: (list) => list
        .map((e) => {'id': e.id, 'name': e.name, 'label': e.label})
        .toList(),
  );
  return result.data;
});
