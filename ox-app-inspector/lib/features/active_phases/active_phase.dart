class ActivePhase {
  const ActivePhase({
    required this.id,
    required this.phaseName,
    required this.projectName,
    required this.workerName,
    required this.status,
    required this.startedAt,
    this.workerAvatar,
    this.latitude,
    this.longitude,
    this.address,
  });

  final String id;
  final String phaseName;
  final String projectName;
  final String workerName;
  final String? workerAvatar;
  final String status;
  final DateTime startedAt;
  final double? latitude;
  final double? longitude;
  final String? address;

  bool get hasLocation => latitude != null && longitude != null;

  factory ActivePhase.fromJson(Map<String, dynamic> json) {
    return ActivePhase(
      id: json['id'] as String,
      phaseName: json['phaseName'] as String,
      projectName: json['projectName'] as String,
      workerName: json['workerName'] as String? ?? '—',
      workerAvatar: json['workerAvatar'] as String?,
      status: json['status'] as String? ?? 'in_progress',
      startedAt: DateTime.tryParse(json['startedAt'] as String? ?? '') ??
          DateTime.now(),
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      address: json['address'] as String?,
    );
  }

  ActivePhase copyWith({
    String? id,
    String? phaseName,
    String? projectName,
    String? workerName,
    String? workerAvatar,
    String? status,
    DateTime? startedAt,
    double? latitude,
    double? longitude,
    String? address,
  }) =>
      ActivePhase(
        id: id ?? this.id,
        phaseName: phaseName ?? this.phaseName,
        projectName: projectName ?? this.projectName,
        workerName: workerName ?? this.workerName,
        workerAvatar: workerAvatar ?? this.workerAvatar,
        status: status ?? this.status,
        startedAt: startedAt ?? this.startedAt,
        latitude: latitude ?? this.latitude,
        longitude: longitude ?? this.longitude,
        address: address ?? this.address,
      );
}
