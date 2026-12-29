enum ReminderStatus { good, upcoming, overdue, completed }

class ServiceCategories {
  static const String oilChange = 'oil_change';
  static const String brakePads = 'brake_pads';
  static const String tires = 'tires';
  static const String battery = 'battery';
  static const String airFilter = 'air_filter';
  static const String fullService = 'full_service';
  static const String wheelAlignment = 'wheel_alignment';
  static const String chainBelt = 'chain_belt';
  static const String coolant = 'coolant';
  static const String other = 'other';

  static const List<String> all = [
    oilChange,
    brakePads,
    tires,
    battery,
    airFilter,
    fullService,
    wheelAlignment,
    chainBelt,
    coolant,
    other,
  ];
}

class ServiceRecord {
  final int? id;
  final int vehicleId;
  final String serviceType;
  final DateTime serviceDate;
  final double odometer;
  final double cost;
  final String? notes;
  final DateTime? nextDueDate;
  final double? nextDueOdometer;
  final bool isReminderCompleted;

  const ServiceRecord({
    this.id,
    required this.vehicleId,
    required this.serviceType,
    required this.serviceDate,
    required this.odometer,
    required this.cost,
    this.notes,
    this.nextDueDate,
    this.nextDueOdometer,
    this.isReminderCompleted = false,
  });

  bool get hasReminder => nextDueDate != null || nextDueOdometer != null;

  int? daysRemaining([DateTime? now]) {
    if (nextDueDate == null) return null;
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    final due = DateTime(
      nextDueDate!.year,
      nextDueDate!.month,
      nextDueDate!.day,
    );
    return due.difference(today).inDays;
  }

  double? kmRemaining(double currentOdometer) {
    if (nextDueOdometer == null) return null;
    return nextDueOdometer! - currentOdometer;
  }

  ReminderStatus evaluateStatus({
    required double currentOdometer,
    DateTime? now,
    int upcomingDaysThreshold = 30,
    double upcomingKmThreshold = 1000,
  }) {
    if (!hasReminder || isReminderCompleted) {
      return ReminderStatus.completed;
    }

    bool isOverdue = false;
    bool isUpcoming = false;

    final days = daysRemaining(now);
    if (days != null) {
      if (days < 0) {
        isOverdue = true;
      } else if (days <= upcomingDaysThreshold) {
        isUpcoming = true;
      }
    }

    final km = kmRemaining(currentOdometer);
    if (km != null) {
      if (km <= 0) {
        isOverdue = true;
      } else if (km <= upcomingKmThreshold) {
        isUpcoming = true;
      }
    }

    if (isOverdue) return ReminderStatus.overdue;
    if (isUpcoming) return ReminderStatus.upcoming;
    return ReminderStatus.good;
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'vehicle_id': vehicleId,
      'service_type': serviceType,
      'service_date': serviceDate.toIso8601String(),
      'odometer': odometer,
      'cost': cost,
      'notes': notes,
      'next_due_date': nextDueDate?.toIso8601String(),
      'next_due_odometer': nextDueOdometer,
      'is_reminder_completed': isReminderCompleted ? 1 : 0,
    };
  }

  factory ServiceRecord.fromMap(Map<String, dynamic> map) {
    return ServiceRecord(
      id: map['id'] as int?,
      vehicleId: (map['vehicle_id'] as num).toInt(),
      serviceType: map['service_type'] as String? ?? ServiceCategories.other,
      serviceDate: DateTime.parse(map['service_date'] as String),
      odometer: (map['odometer'] as num).toDouble(),
      cost: (map['cost'] as num).toDouble(),
      notes: map['notes'] as String?,
      nextDueDate: map['next_due_date'] != null
          ? DateTime.tryParse(map['next_due_date'] as String)
          : null,
      nextDueOdometer: (map['next_due_odometer'] as num?)?.toDouble(),
      isReminderCompleted: (map['is_reminder_completed'] as int? ?? 0) == 1,
    );
  }

  ServiceRecord copyWith({
    int? id,
    int? vehicleId,
    String? serviceType,
    DateTime? serviceDate,
    double? odometer,
    double? cost,
    String? notes,
    DateTime? nextDueDate,
    bool clearNextDueDate = false,
    double? nextDueOdometer,
    bool clearNextDueOdometer = false,
    bool? isReminderCompleted,
  }) {
    return ServiceRecord(
      id: id ?? this.id,
      vehicleId: vehicleId ?? this.vehicleId,
      serviceType: serviceType ?? this.serviceType,
      serviceDate: serviceDate ?? this.serviceDate,
      odometer: odometer ?? this.odometer,
      cost: cost ?? this.cost,
      notes: notes ?? this.notes,
      nextDueDate: clearNextDueDate ? null : (nextDueDate ?? this.nextDueDate),
      nextDueOdometer: clearNextDueOdometer
          ? null
          : (nextDueOdometer ?? this.nextDueOdometer),
      isReminderCompleted: isReminderCompleted ?? this.isReminderCompleted,
    );
  }
}
