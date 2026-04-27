class UserModel {
  final String id;
  final String email;
  final String? fullName;
  final String? phone;
  final String? profilePhotoUrl;
  final String role; // 'employee', 'manager', 'admin'
  final String? department;
  final String? designation;
  final String? emergencyContact;
  final String? emergencyPhone;
  final String? address;
  final String? managerId; // ID of the manager who manages this employee
  final String? teamName; // Name of the team/department
  final String? company;
  final DateTime? joiningDate;
  final String? personalEmail;
  final String? reportingManager;
  final String? aadharNumber;
  final DateTime? dateOfBirth;
  final String? panNumber;
  final String? associationType;
  final String accountStatus; // 'pending_approval', 'active', 'rejected', 'suspended'
  final DateTime? createdAt;
  final DateTime? updatedAt;

  UserModel({
    required this.id,
    required this.email,
    this.fullName,
    this.phone,
    this.profilePhotoUrl,
    required this.role,
    this.department,
    this.designation,
    this.emergencyContact,
    this.emergencyPhone,
    this.address,
    this.managerId,
    this.teamName,
    this.company,
    this.joiningDate,
    this.personalEmail,
    this.reportingManager,
    this.aadharNumber,
    this.dateOfBirth,
    this.panNumber,
    this.associationType,
    this.accountStatus = 'pending_approval',
    this.createdAt,
    this.updatedAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      email: json['email'] as String,
      fullName: json['full_name'] as String?,
      phone: json['phone'] as String?,
      profilePhotoUrl: json['profile_photo_url'] as String?,
      role: json['role'] as String? ?? 'employee',
      department: json['department'] as String?,
      designation: json['designation'] as String?,
      emergencyContact: json['emergency_contact'] as String?,
      emergencyPhone: json['emergency_phone'] as String?,
      address: json['address'] as String?,
      managerId: json['manager_id'] as String?,
      teamName: json['team_name'] as String?,
      company: json['company'] as String?,
      joiningDate: json['joining_date'] != null
          ? DateTime.tryParse(json['joining_date'].toString())
          : null,
      personalEmail: json['personal_email'] as String?,
      reportingManager: json['reporting_manager'] as String?,
      aadharNumber: json['aadhar_number'] as String?,
      dateOfBirth: json['date_of_birth'] != null
          ? DateTime.tryParse(json['date_of_birth'].toString())
          : null,
      panNumber: json['pan_number'] as String?,
      associationType: json['association_type'] as String?,
      accountStatus: json['account_status'] as String? ?? 'pending_approval',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'full_name': fullName,
      'phone': phone,
      'profile_photo_url': profilePhotoUrl,
      'role': role,
      'department': department,
      'designation': designation,
      'emergency_contact': emergencyContact,
      'emergency_phone': emergencyPhone,
      'address': address,
      'manager_id': managerId,
      'team_name': teamName,
      'company': company,
      'joining_date': joiningDate?.toIso8601String(),
      'personal_email': personalEmail,
      'reporting_manager': reportingManager,
      'aadhar_number': aadharNumber,
      'date_of_birth': dateOfBirth?.toIso8601String(),
      'pan_number': panNumber,
      'association_type': associationType,
      'account_status': accountStatus,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  UserModel copyWith({
    String? id,
    String? email,
    String? fullName,
    String? phone,
    String? profilePhotoUrl,
    String? role,
    String? department,
    String? designation,
    String? emergencyContact,
    String? emergencyPhone,
    String? address,
    String? managerId,
    String? teamName,
    String? company,
    DateTime? joiningDate,
    String? personalEmail,
    String? reportingManager,
    String? aadharNumber,
    DateTime? dateOfBirth,
    String? panNumber,
    String? associationType,
    String? accountStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      profilePhotoUrl: profilePhotoUrl ?? this.profilePhotoUrl,
      role: role ?? this.role,
      department: department ?? this.department,
      designation: designation ?? this.designation,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      emergencyPhone: emergencyPhone ?? this.emergencyPhone,
      address: address ?? this.address,
      managerId: managerId ?? this.managerId,
      teamName: teamName ?? this.teamName,
      company: company ?? this.company,
      joiningDate: joiningDate ?? this.joiningDate,
      personalEmail: personalEmail ?? this.personalEmail,
      reportingManager: reportingManager ?? this.reportingManager,
      aadharNumber: aadharNumber ?? this.aadharNumber,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      panNumber: panNumber ?? this.panNumber,
      associationType: associationType ?? this.associationType,
      accountStatus: accountStatus ?? this.accountStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
