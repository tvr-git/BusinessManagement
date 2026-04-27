enum ConsumableStatus {
  pending,
  approved,
  rejected,
}

class ConsumableModel {
  final String id;
  final String userId;
  final String itemName;
  final int quantity;
  final String? purpose;
  final ConsumableStatus status;
  final String? approvedBy;
  final String? rejectedBy;
  final String? rejectionReason;
  final DateTime createdAt;
  final DateTime updatedAt;

  ConsumableModel({
    required this.id,
    required this.userId,
    required this.itemName,
    required this.quantity,
    this.purpose,
    required this.status,
    this.approvedBy,
    this.rejectedBy,
    this.rejectionReason,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ConsumableModel.fromJson(Map<String, dynamic> json) {
    return ConsumableModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      itemName: json['item_name'] as String,
      quantity: json['quantity'] as int,
      purpose: json['purpose'] as String?,
      status: ConsumableStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => ConsumableStatus.pending,
      ),
      approvedBy: json['approved_by'] as String?,
      rejectedBy: json['rejected_by'] as String?,
      rejectionReason: json['rejection_reason'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'item_name': itemName,
      'quantity': quantity,
      'purpose': purpose,
      'status': status.name,
      'approved_by': approvedBy,
      'rejected_by': rejectedBy,
      'rejection_reason': rejectionReason,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}
