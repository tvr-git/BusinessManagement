enum LeaveType {
  casual,
  sick,
  emergency,
  leaveWithoutPay,
}

enum LeaveStatus {
  pending,
  approved,
  rejected,
  cancelled,
}

class LeaveModel {
  final String id;
  final String userId;
  final LeaveType type;
  final DateTime startDate;
  final DateTime endDate;
  final bool isHalfDay;
  final String? reason;
  final LeaveStatus status;
  final String? approvedBy;
  final String? rejectedBy;
  final String? rejectionReason;
  final DateTime? approvedAt;
  final DateTime? rejectedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  LeaveModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.startDate,
    required this.endDate,
    this.isHalfDay = false,
    this.reason,
    required this.status,
    this.approvedBy,
    this.rejectedBy,
    this.rejectionReason,
    this.approvedAt,
    this.rejectedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory LeaveModel.fromJson(Map<String, dynamic> json) {
    return LeaveModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      type: LeaveType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => LeaveType.casual,
      ),
      startDate: DateTime.parse(json['start_date'] as String),
      endDate: DateTime.parse(json['end_date'] as String),
      isHalfDay: json['is_half_day'] as bool? ?? false,
      reason: json['reason'] as String?,
      status: LeaveStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => LeaveStatus.pending,
      ),
      approvedBy: json['approved_by'] as String?,
      rejectedBy: json['rejected_by'] as String?,
      rejectionReason: json['rejection_reason'] as String?,
      approvedAt: json['approved_at'] != null
          ? DateTime.parse(json['approved_at'] as String)
          : null,
      rejectedAt: json['rejected_at'] != null
          ? DateTime.parse(json['rejected_at'] as String)
          : null,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'type': type.name,
      'start_date': startDate.toIso8601String(),
      'end_date': endDate.toIso8601String(),
      'is_half_day': isHalfDay,
      'reason': reason,
      'status': status.name,
      'approved_by': approvedBy,
      'rejected_by': rejectedBy,
      'rejection_reason': rejectionReason,
      'approved_at': approvedAt?.toIso8601String(),
      'rejected_at': rejectedAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  int get daysCount {
    if (isHalfDay) return 0.5.toInt();
    return endDate.difference(startDate).inDays + 1;
  }
}

class LeaveBalance {
  final String userId;
  final int casualLeave;
  final int sickLeave;
  final int emergencyLeave;
  final int casualLeaveUsed;
  final int sickLeaveUsed;
  final int emergencyLeaveUsed;

  LeaveBalance({
    required this.userId,
    required this.casualLeave,
    required this.sickLeave,
    required this.emergencyLeave,
    required this.casualLeaveUsed,
    required this.sickLeaveUsed,
    required this.emergencyLeaveUsed,
  });

  factory LeaveBalance.fromJson(Map<String, dynamic> json) {
    return LeaveBalance(
      userId: json['user_id'] as String,
      casualLeave: json['casual_leave'] as int? ?? 0,
      sickLeave: json['sick_leave'] as int? ?? 0,
      emergencyLeave: json['emergency_leave'] as int? ?? 0,
      casualLeaveUsed: json['casual_leave_used'] as int? ?? 0,
      sickLeaveUsed: json['sick_leave_used'] as int? ?? 0,
      emergencyLeaveUsed: json['emergency_leave_used'] as int? ?? 0,
    );
  }

  int get casualLeaveRemaining => casualLeave - casualLeaveUsed;
  int get sickLeaveRemaining => sickLeave - sickLeaveUsed;
  int get emergencyLeaveRemaining => emergencyLeave - emergencyLeaveUsed;
}
