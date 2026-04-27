class TrainingModel {
  final String id;
  final String userId;
  final String title;
  final String? provider;
  final DateTime? completionDate;
  final String? certificateUrl;
  final DateTime createdAt;

  TrainingModel({
    required this.id,
    required this.userId,
    required this.title,
    this.provider,
    this.completionDate,
    this.certificateUrl,
    required this.createdAt,
  });

  factory TrainingModel.fromJson(Map<String, dynamic> json) {
    return TrainingModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      title: json['title'] as String,
      provider: json['provider'] as String?,
      completionDate: json['completion_date'] != null
          ? DateTime.parse(json['completion_date'] as String)
          : null,
      certificateUrl: json['certificate_url'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'provider': provider,
      'completion_date': completionDate?.toIso8601String(),
      'certificate_url': certificateUrl,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
