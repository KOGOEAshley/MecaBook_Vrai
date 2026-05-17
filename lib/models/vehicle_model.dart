class VehicleModel {
  final String id;
  final String brand;
  final String model;
  final int year;
  final String? color;
  final String? plateNumber;
  final String vehicleType;
  final String engineType;
  final int currentMileage;
  final bool isActive;
  final List<dynamic> repairs;

  VehicleModel({
    required this.id,
    required this.brand,
    required this.model,
    required this.year,
    this.color,
    this.plateNumber,
    required this.vehicleType,
    required this.engineType,
    required this.currentMileage,
    required this.isActive,
    required this.repairs,
  });

  factory VehicleModel.fromJson(Map<String, dynamic> json) {
    return VehicleModel(
      id: json['id'] ?? '',
      brand: json['brand'] ?? '',
      model: json['model'] ?? '',
      year: json['year'] ?? 0,
      color: json['color'],
      plateNumber: json['plate_number'],
      vehicleType: json['vehicle_type'] ?? 'CAR',
      engineType: json['engine_type'] ?? 'PETROL',
      currentMileage: json['current_mileage'] ?? 0,
      isActive: json['is_active'] ?? true,
      repairs: json['repairs'] ?? [],
    );
  }
}