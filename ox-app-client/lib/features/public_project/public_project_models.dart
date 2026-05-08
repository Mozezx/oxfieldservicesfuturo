class PublicEvidenceDto {
  const PublicEvidenceDto({
    required this.id,
    required this.url,
    required this.type,
    required this.uploadedAt,
  });

  final String id;
  final String url;
  final String type;
  final DateTime uploadedAt;

  factory PublicEvidenceDto.fromJson(Map<String, dynamic> json) {
    return PublicEvidenceDto(
      id: json['id'] as String,
      url: json['url'] as String,
      type: json['type'] as String? ?? 'image/jpeg',
      uploadedAt: DateTime.parse(json['uploadedAt'] as String),
    );
  }

  bool get isVideo {
    final t = type.toLowerCase();
    return t.startsWith('video/') ||
        t.contains('mp4') ||
        t.contains('webm') ||
        t.contains('quicktime');
  }
}

class PublicPhaseCommentDto {
  const PublicPhaseCommentDto({
    required this.id,
    required this.authorName,
    required this.body,
    required this.createdAt,
  });

  final String id;
  final String authorName;
  final String body;
  final DateTime createdAt;

  factory PublicPhaseCommentDto.fromJson(Map<String, dynamic> json) {
    return PublicPhaseCommentDto(
      id: json['id'] as String,
      authorName: json['authorName'] as String,
      body: json['body'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}

class PublicPhaseDto {
  const PublicPhaseDto({
    required this.id,
    required this.name,
    required this.status,
    required this.order,
    required this.evidences,
    required this.comments,
  });

  final String id;
  final String name;
  final String status;
  final int order;
  final List<PublicEvidenceDto> evidences;
  final List<PublicPhaseCommentDto> comments;

  factory PublicPhaseDto.fromJson(Map<String, dynamic> json) {
    final ev = (json['evidences'] as List<dynamic>? ?? [])
        .map((e) => PublicEvidenceDto.fromJson(e as Map<String, dynamic>))
        .toList();
    final cm = (json['comments'] as List<dynamic>? ?? [])
        .map((c) => PublicPhaseCommentDto.fromJson(c as Map<String, dynamic>))
        .toList();
    return PublicPhaseDto(
      id: json['id'] as String,
      name: json['name'] as String,
      status: json['status'] as String,
      order: (json['order'] as num).toInt(),
      evidences: ev,
      comments: cm,
    );
  }
}

class PublicPendingInvoiceDto {
  const PublicPendingInvoiceDto({
    required this.id,
    required this.number,
    required this.totalAmount,
    this.dueDate,
    required this.status,
    required this.payToken,
  });

  final String id;
  final String number;
  final double totalAmount;
  final DateTime? dueDate;
  final String status;
  final String payToken;

  factory PublicPendingInvoiceDto.fromJson(Map<String, dynamic> json) {
    return PublicPendingInvoiceDto(
      id: json['id'] as String,
      number: json['number'] as String,
      totalAmount: (json['totalAmount'] as num).toDouble(),
      dueDate: json['dueDate'] != null
          ? DateTime.parse(json['dueDate'] as String)
          : null,
      status: json['status'] as String,
      payToken: json['payToken'] as String,
    );
  }
}

class PublicProjectViewDto {
  const PublicProjectViewDto({
    required this.title,
    required this.status,
    this.organizationName,
    this.organizationLogo,
    required this.clientDisplayName,
    required this.phases,
    required this.pendingInvoices,
  });

  final String title;
  final String status;
  final String? organizationName;
  final String? organizationLogo;
  final String clientDisplayName;
  final List<PublicPhaseDto> phases;
  final List<PublicPendingInvoiceDto> pendingInvoices;

  factory PublicProjectViewDto.fromJson(Map<String, dynamic> json) {
    final phases = (json['phases'] as List<dynamic>? ?? [])
        .map((p) => PublicPhaseDto.fromJson(p as Map<String, dynamic>))
        .toList();
    final inv = (json['pendingInvoices'] as List<dynamic>? ?? [])
        .map((i) =>
            PublicPendingInvoiceDto.fromJson(i as Map<String, dynamic>))
        .toList();
    return PublicProjectViewDto(
      title: json['title'] as String,
      status: json['status'] as String,
      organizationName: json['organizationName'] as String?,
      organizationLogo: json['organizationLogo'] as String?,
      clientDisplayName: json['clientDisplayName'] as String? ?? '',
      phases: phases,
      pendingInvoices: inv,
    );
  }
}
