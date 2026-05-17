class RepairModel {
  final String id;
  final String vehicleId;
  final String description;
  final int mileageAtRepair;
  final String status;
  final DateTime repairDate;
  final List<dynamic> partsReplaced;
  final Map<String, dynamic>? createdBy;
  final Map<String, dynamic>? vehicle;
  final String? rejectionReason;

  RepairModel({
    required this.id,
    required this.vehicleId,
    required this.description,
    required this.mileageAtRepair,
    required this.status,
    required this.repairDate,
    required this.partsReplaced,
    this.createdBy,
    this.vehicle,
    this.rejectionReason,
  });

  factory RepairModel.fromJson(Map<String, dynamic> json) {
    return RepairModel(
      id: json['id'] ?? '',
      vehicleId: json['vehicle_id'] ?? '',
      description: json['description'] ?? '',
      mileageAtRepair: json['mileage_at_repair'] ?? 0,
      status: json['status'] ?? 'DRAFT',
      repairDate: DateTime.parse(json['repair_date'] ?? DateTime.now().toIso8601String()),
      partsReplaced: json['parts_replaced'] ?? [],
      createdBy: json['created_by'],
      vehicle: json['vehicle'],
      rejectionReason: json['rejection_reason'],
    );
  }

  String get statusLabel {
    switch (status) {
      case 'VALIDATED': return 'Validée';
      case 'PENDING_VALIDATION': return 'En attente';
      case 'REJECTED': return 'Refusée';
      case 'IN_PROGRESS': return 'En cours';
      case 'CANCELLED': return 'Annulée';
      default: return status;
    }
  }
}