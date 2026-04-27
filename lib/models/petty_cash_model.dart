enum PettyCashStatus {
  pending,
  approved,
  rejected,
}

class PettyCashModel {
  final String id;
  final String userId;
  final double amount;
  final String category;
  final String? description;
  final PettyCashStatus status;
  final String? approvedBy;
  final String? rejectedBy;
  final String? rejectionReason;
  final DateTime createdAt;
  final DateTime updatedAt;

  PettyCashModel({
    required this.id,
    required this.userId,
    required this.amount,
    required this.category,
    this.description,
    required this.status,
    this.approvedBy,
    this.rejectedBy,
    this.rejectionReason,
    required this.createdAt,
    required this.updatedAt,
  });

  factory PettyCashModel.fromJson(Map<String, dynamic> json) {
    return PettyCashModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      amount: (json['amount'] as num).toDouble(),
      category: json['category'] as String,
      description: json['description'] as String?,
      status: PettyCashStatus.values.firstWhere(
        (e) => e.name == json['status'] as String?,
        orElse: () => PettyCashStatus.pending,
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
      'amount': amount,
      'category': category,
      'description': description,
      'status': status.name,
      'approved_by': approvedBy,
      'rejected_by': rejectedBy,
      'rejection_reason': rejectionReason,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}
