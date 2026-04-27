enum TravelStatus {
  pending,
  approved,
  rejected,
}

class TravelModel {
  final String id;
  final String userId;
  final String destination;
  final String purpose;
  final DateTime startDate;
  final DateTime endDate;
  final double? estimatedCost;
  final TravelStatus status;
  final String? approvedBy;
  final String? rejectedBy;
  final String? rejectionReason;
  final DateTime createdAt;
  final DateTime updatedAt;

  TravelModel({
    required this.id,
    required this.userId,
    required this.destination,
    required this.purpose,
    required this.startDate,
    required this.endDate,
    this.estimatedCost,
    required this.status,
    this.approvedBy,
    this.rejectedBy,
    this.rejectionReason,
    required this.createdAt,
    required this.updatedAt,
  });

  factory TravelModel.fromJson(Map<String, dynamic> json) {
    return TravelModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      destination: json['destination'] as String,
      purpose: json['purpose'] as String,
      startDate: json['start_date'] != null
          ? DateTime.parse(json['start_date'] as String)
          : DateTime.now(),
      endDate: json['end_date'] != null
          ? DateTime.parse(json['end_date'] as String)
          : DateTime.now(),
      estimatedCost: json['estimated_cost'] != null
          ? (json['estimated_cost'] as num).toDouble()
          : null,
      status: TravelStatus.values.firstWhere(
        (e) => e.name == json['status'] as String?,
        orElse: () => TravelStatus.pending,
      ),
      approvedBy: json['approved_by'] as String?,
      rejectedBy: json['rejected_by'] as String?,
      rejectionReason: json['rejection_reason'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'destination': destination,
      'purpose': purpose,
      'start_date': startDate.toIso8601String(),
      'end_date': endDate.toIso8601String(),
      'estimated_cost': estimatedCost,
      'status': status.name,
      'approved_by': approvedBy,
      'rejected_by': rejectedBy,
      'rejection_reason': rejectionReason,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}
