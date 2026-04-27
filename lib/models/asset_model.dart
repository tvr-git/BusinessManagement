enum AssetStatus {
  available,
  assigned,
  maintenance,
  retired,
}

class AssetModel {
  final String id;
  final String name;
  final String category;
  final String? serialNumber;
  final String? assignedTo;
  final AssetStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;

  AssetModel({
    required this.id,
    required this.name,
    required this.category,
    this.serialNumber,
    this.assignedTo,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AssetModel.fromJson(Map<String, dynamic> json) {
    return AssetModel(
      id: json['id'] as String,
      name: json['name'] as String,
      category: json['category'] as String,
      serialNumber: json['serial_number'] as String?,
      assignedTo: json['assigned_to'] as String?,
      status: AssetStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => AssetStatus.available,
      ),
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'serial_number': serialNumber,
      'assigned_to': assignedTo,
      'status': status.name,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}
