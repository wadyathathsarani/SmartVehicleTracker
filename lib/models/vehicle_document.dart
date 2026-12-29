enum DocumentType {
  revenueLicense('revenue_license'),
  insurance('insurance'),
  ecoTest('eco_test');

  const DocumentType(this.value);
  final String value;

  static DocumentType fromValue(String value) {
    return DocumentType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => DocumentType.revenueLicense,
    );
  }
}

enum DocumentStatus { valid, expiringSoon, expired }

class VehicleDocument {
  final int? id;
  final int vehicleId;
  final DocumentType docType;
  final String? documentNumber;
  final DateTime? issueDate;
  final DateTime expiryDate;
  final String? imagePath;
  final String? notes;

  const VehicleDocument({
    this.id,
    required this.vehicleId,
    required this.docType,
    this.documentNumber,
    this.issueDate,
    required this.expiryDate,
    this.imagePath,
    this.notes,
  });

  int daysUntilExpiry([DateTime? now]) {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    final expiry = DateTime(expiryDate.year, expiryDate.month, expiryDate.day);
    return expiry.difference(today).inDays;
  }

  DocumentStatus evaluateStatus([DateTime? now]) {
    final days = daysUntilExpiry(now);
    if (days < 0) return DocumentStatus.expired;
    if (days <= 30) return DocumentStatus.expiringSoon;
    return DocumentStatus.valid;
  }

  bool isExpiringWithin30Days([DateTime? now]) {
    final days = daysUntilExpiry(now);
    return days >= 0 && days <= 30;
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'vehicle_id': vehicleId,
      'doc_type': docType.value,
      'document_number': documentNumber,
      'issue_date': issueDate?.toIso8601String(),
      'expiry_date': expiryDate.toIso8601String(),
      'image_path': imagePath,
      'notes': notes,
    };
  }

  factory VehicleDocument.fromMap(Map<String, dynamic> map) {
    return VehicleDocument(
      id: map['id'] as int?,
      vehicleId: (map['vehicle_id'] as num).toInt(),
      docType: DocumentType.fromValue(
        map['doc_type'] as String? ?? 'revenue_license',
      ),
      documentNumber: map['document_number'] as String?,
      issueDate: map['issue_date'] != null
          ? DateTime.tryParse(map['issue_date'] as String)
          : null,
      expiryDate: DateTime.parse(map['expiry_date'] as String),
      imagePath: map['image_path'] as String?,
      notes: map['notes'] as String?,
    );
  }

  VehicleDocument copyWith({
    int? id,
    int? vehicleId,
    DocumentType? docType,
    String? documentNumber,
    DateTime? issueDate,
    DateTime? expiryDate,
    String? imagePath,
    bool clearImagePath = false,
    String? notes,
  }) {
    return VehicleDocument(
      id: id ?? this.id,
      vehicleId: vehicleId ?? this.vehicleId,
      docType: docType ?? this.docType,
      documentNumber: documentNumber ?? this.documentNumber,
      issueDate: issueDate ?? this.issueDate,
      expiryDate: expiryDate ?? this.expiryDate,
      imagePath: clearImagePath ? null : (imagePath ?? this.imagePath),
      notes: notes ?? this.notes,
    );
  }
}
