class FuelLog {
  final int? id;
  final int vehicleId;
  final DateTime date;
  final double odometer;
  final double liters;
  final double totalCost;
  final bool isFullTank;
  final String? notes;

  const FuelLog({
    this.id,
    required this.vehicleId,
    required this.date,
    required this.odometer,
    required this.liters,
    required this.totalCost,
    required this.isFullTank,
    this.notes,
  });

  double get pricePerLiter => liters > 0 ? totalCost / liters : 0.0;

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'vehicle_id': vehicleId,
      'date': date.toIso8601String(),
      'odometer': odometer,
      'liters': liters,
      'total_cost': totalCost,
      'is_full_tank': isFullTank ? 1 : 0,
      'notes': notes,
    };
  }

  factory FuelLog.fromMap(Map<String, dynamic> map) {
    return FuelLog(
      id: map['id'] as int?,
      vehicleId: (map['vehicle_id'] as num).toInt(),
      date: DateTime.parse(map['date'] as String),
      odometer: (map['odometer'] as num).toDouble(),
      liters: (map['liters'] as num).toDouble(),
      totalCost: (map['total_cost'] as num).toDouble(),
      isFullTank: (map['is_full_tank'] as int? ?? 0) == 1,
      notes: map['notes'] as String?,
    );
  }

  FuelLog copyWith({
    int? id,
    int? vehicleId,
    DateTime? date,
    double? odometer,
    double? liters,
    double? totalCost,
    bool? isFullTank,
    String? notes,
  }) {
    return FuelLog(
      id: id ?? this.id,
      vehicleId: vehicleId ?? this.vehicleId,
      date: date ?? this.date,
      odometer: odometer ?? this.odometer,
      liters: liters ?? this.liters,
      totalCost: totalCost ?? this.totalCost,
      isFullTank: isFullTank ?? this.isFullTank,
      notes: notes ?? this.notes,
    );
  }

  /// Calculates km/l efficiency between consecutive full-tank refills.
  /// Partial refills occurring between two full tanks are accumulated into the
  /// fuel total so that the distance / fuel ratio remains accurate.
  static List<FuelEfficiencyPoint> calculateEfficiencies(List<FuelLog> logs) {
    if (logs.length < 2) return const [];

    final sorted = List<FuelLog>.from(logs)
      ..sort((a, b) {
        final odoCmp = a.odometer.compareTo(b.odometer);
        if (odoCmp != 0) return odoCmp;
        return a.date.compareTo(b.date);
      });

    final List<FuelEfficiencyPoint> points = [];
    FuelLog? lastFullTank;
    double accumulatedLiters = 0;
    double accumulatedCost = 0;

    for (final log in sorted) {
      if (lastFullTank == null) {
        if (log.isFullTank) {
          lastFullTank = log;
          accumulatedLiters = 0;
          accumulatedCost = 0;
        }
        continue;
      }

      accumulatedLiters += log.liters;
      accumulatedCost += log.totalCost;

      if (log.isFullTank) {
        final distance = log.odometer - lastFullTank.odometer;
        if (distance > 0 && accumulatedLiters > 0) {
          final kmPerLiter = distance / accumulatedLiters;
          final costPerKm = accumulatedCost / distance;
          points.add(
            FuelEfficiencyPoint(
              fuelLog: log,
              distanceKm: distance,
              litersConsumed: accumulatedLiters,
              kmPerLiter: kmPerLiter,
              costPerKm: costPerKm,
            ),
          );
        }
        lastFullTank = log;
        accumulatedLiters = 0;
        accumulatedCost = 0;
      }
    }

    return points;
  }
}

class FuelEfficiencyPoint {
  final FuelLog fuelLog;
  final double distanceKm;
  final double litersConsumed;
  final double kmPerLiter;
  final double costPerKm;

  const FuelEfficiencyPoint({
    required this.fuelLog,
    required this.distanceKm,
    required this.litersConsumed,
    required this.kmPerLiter,
    required this.costPerKm,
  });
}
