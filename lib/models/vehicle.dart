enum VehicleType {
  car('car'),
  bike('bike'),
  threeWheeler('three_wheeler');

  const VehicleType(this.value);
  final String value;

  static VehicleType fromValue(String value) {
    return VehicleType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => VehicleType.car,
    );
  }
}

enum FuelType {
  petrol92('petrol_92'),
  petrol95('petrol_95'),
  autoDiesel('auto_diesel'),
  superDiesel('super_diesel'),
  hybrid('hybrid'),
  electric('electric');

  const FuelType(this.value);
  final String value;

  static FuelType fromValue(String value) {
    return FuelType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => FuelType.petrol92,
    );
  }
}

class Vehicle {
  final int? id;
  final VehicleType type;
  final String make;
  final String model;
  final int year;
  final String regNumber;
  final FuelType fuelType;
  final double currentOdometer;
  final DateTime createdAt;

  Vehicle({
    this.id,
    required this.type,
    required this.make,
    required this.model,
    required this.year,
    required this.regNumber,
    required this.fuelType,
    this.currentOdometer = 0,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  String get displayName => '$make $model';

  String get subtitle => '$regNumber • $year';

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'type': type.value,
      'make': make,
      'model': model,
      'year': year,
      'reg_number': regNumber,
      'fuel_type': fuelType.value,
      'current_odometer': currentOdometer,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Vehicle.fromMap(Map<String, dynamic> map) {
    return Vehicle(
      id: map['id'] as int?,
      type: VehicleType.fromValue(map['type'] as String? ?? 'car'),
      make: map['make'] as String? ?? '',
      model: map['model'] as String? ?? '',
      year: (map['year'] as num?)?.toInt() ?? DateTime.now().year,
      regNumber: map['reg_number'] as String? ?? '',
      fuelType: FuelType.fromValue(map['fuel_type'] as String? ?? 'petrol_92'),
      currentOdometer: (map['current_odometer'] as num?)?.toDouble() ?? 0.0,
      createdAt:
          DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Vehicle copyWith({
    int? id,
    VehicleType? type,
    String? make,
    String? model,
    int? year,
    String? regNumber,
    FuelType? fuelType,
    double? currentOdometer,
    DateTime? createdAt,
  }) {
    return Vehicle(
      id: id ?? this.id,
      type: type ?? this.type,
      make: make ?? this.make,
      model: model ?? this.model,
      year: year ?? this.year,
      regNumber: regNumber ?? this.regNumber,
      fuelType: fuelType ?? this.fuelType,
      currentOdometer: currentOdometer ?? this.currentOdometer,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
