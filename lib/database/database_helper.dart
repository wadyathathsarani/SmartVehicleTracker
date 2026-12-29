import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/fuel_log.dart';
import '../models/service_record.dart';
import '../models/vehicle.dart';
import '../models/vehicle_document.dart';

class DatabaseHelper {
  static const String _databaseName = 'smart_vehicle_tracker.db';
  static const int _databaseVersion = 1;

  static const String tableVehicles = 'vehicles';
  static const String tableFuelLogs = 'fuel_logs';
  static const String tableServiceRecords = 'service_records';
  static const String tableDocuments = 'vehicle_documents';
  static const String tableSettings = 'app_settings';

  static final DatabaseHelper instance = DatabaseHelper._internal();

  Database? _database;

  DatabaseHelper._internal();

  DatabaseHelper.forTesting(Database testDb) : _database = testDb;

  DatabaseHelper.forSubclass();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String dbPath;
    if (!kIsWeb && (Platform.isWindows || Platform.isLinux)) {
      final dir = await getApplicationSupportDirectory();
      dbPath = dir.path;
    } else {
      dbPath = await getDatabasesPath();
    }
    final path = p.join(dbPath, _databaseName);
    return openDatabase(
      path,
      version: _databaseVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: createSchema,
    );
  }

  static Future<void> createSchema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableVehicles (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        make TEXT NOT NULL,
        model TEXT NOT NULL,
        year INTEGER NOT NULL,
        reg_number TEXT NOT NULL,
        fuel_type TEXT NOT NULL,
        current_odometer REAL NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableFuelLogs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        vehicle_id INTEGER NOT NULL,
        date TEXT NOT NULL,
        odometer REAL NOT NULL,
        liters REAL NOT NULL,
        total_cost REAL NOT NULL,
        is_full_tank INTEGER NOT NULL DEFAULT 1,
        notes TEXT,
        FOREIGN KEY (vehicle_id) REFERENCES $tableVehicles (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableServiceRecords (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        vehicle_id INTEGER NOT NULL,
        service_type TEXT NOT NULL,
        service_date TEXT NOT NULL,
        odometer REAL NOT NULL,
        cost REAL NOT NULL DEFAULT 0,
        notes TEXT,
        next_due_date TEXT,
        next_due_odometer REAL,
        is_reminder_completed INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (vehicle_id) REFERENCES $tableVehicles (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableDocuments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        vehicle_id INTEGER NOT NULL,
        doc_type TEXT NOT NULL,
        document_number TEXT,
        issue_date TEXT,
        expiry_date TEXT NOT NULL,
        image_path TEXT,
        notes TEXT,
        FOREIGN KEY (vehicle_id) REFERENCES $tableVehicles (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableSettings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_fuel_vehicle_odo ON $tableFuelLogs (vehicle_id, odometer)',
    );
    await db.execute(
      'CREATE INDEX idx_service_vehicle_date ON $tableServiceRecords (vehicle_id, service_date)',
    );
    await db.execute(
      'CREATE INDEX idx_docs_vehicle_expiry ON $tableDocuments (vehicle_id, expiry_date)',
    );
  }

  // -------------------- SETTINGS --------------------

  Future<String?> getSetting(String key) async {
    final db = await database;
    final rows = await db.query(
      tableSettings,
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await database;
    await db.insert(
      tableSettings,
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // -------------------- VEHICLES --------------------

  Future<int> insertVehicle(Vehicle vehicle) async {
    final db = await database;
    return db.insert(tableVehicles, vehicle.toMap());
  }

  Future<List<Vehicle>> getVehicles() async {
    final db = await database;
    final rows = await db.query(tableVehicles, orderBy: 'created_at ASC');
    return rows.map(Vehicle.fromMap).toList();
  }

  Future<int> updateVehicle(Vehicle vehicle) async {
    final db = await database;
    return db.update(
      tableVehicles,
      vehicle.toMap(),
      where: 'id = ?',
      whereArgs: [vehicle.id],
    );
  }

  Future<void> syncVehicleOdometer(int vehicleId, double odometer) async {
    final db = await database;
    await db.rawUpdate(
      '''
      UPDATE $tableVehicles
      SET current_odometer = CASE
        WHEN current_odometer < ? THEN ?
        ELSE current_odometer
      END
      WHERE id = ?
      ''',
      [odometer, odometer, vehicleId],
    );
  }

  Future<int> deleteVehicle(int id) async {
    final db = await database;
    return db.delete(tableVehicles, where: 'id = ?', whereArgs: [id]);
  }

  // -------------------- FUEL LOGS --------------------

  Future<int> insertFuelLog(FuelLog log) async {
    final db = await database;
    final id = await db.insert(tableFuelLogs, log.toMap());
    await syncVehicleOdometer(log.vehicleId, log.odometer);
    return id;
  }

  Future<List<FuelLog>> getFuelLogsByVehicle(int vehicleId) async {
    final db = await database;
    final rows = await db.query(
      tableFuelLogs,
      where: 'vehicle_id = ?',
      whereArgs: [vehicleId],
      orderBy: 'odometer DESC, date DESC',
    );
    return rows.map(FuelLog.fromMap).toList();
  }

  Future<double?> getLatestFuelOdometer(
    int vehicleId, {
    int? excludeLogId,
  }) async {
    final db = await database;
    final where = excludeLogId != null
        ? 'vehicle_id = ? AND id != ?'
        : 'vehicle_id = ?';
    final args = excludeLogId != null ? [vehicleId, excludeLogId] : [vehicleId];
    final rows = await db.query(
      tableFuelLogs,
      columns: ['MAX(odometer) as max_odo'],
      where: where,
      whereArgs: args,
    );
    if (rows.isEmpty || rows.first['max_odo'] == null) return null;
    return (rows.first['max_odo'] as num).toDouble();
  }

  Future<int> updateFuelLog(FuelLog log) async {
    final db = await database;
    final count = await db.update(
      tableFuelLogs,
      log.toMap(),
      where: 'id = ?',
      whereArgs: [log.id],
    );
    await syncVehicleOdometer(log.vehicleId, log.odometer);
    return count;
  }

  Future<int> deleteFuelLog(int id) async {
    final db = await database;
    return db.delete(tableFuelLogs, where: 'id = ?', whereArgs: [id]);
  }

  // -------------------- SERVICE RECORDS --------------------

  Future<int> insertServiceRecord(ServiceRecord record) async {
    final db = await database;
    final id = await db.insert(tableServiceRecords, record.toMap());
    await syncVehicleOdometer(record.vehicleId, record.odometer);
    return id;
  }

  Future<List<ServiceRecord>> getServiceRecordsByVehicle(int vehicleId) async {
    final db = await database;
    final rows = await db.query(
      tableServiceRecords,
      where: 'vehicle_id = ?',
      whereArgs: [vehicleId],
      orderBy: 'service_date DESC, id DESC',
    );
    return rows.map(ServiceRecord.fromMap).toList();
  }

  Future<int> updateServiceRecord(ServiceRecord record) async {
    final db = await database;
    final count = await db.update(
      tableServiceRecords,
      record.toMap(),
      where: 'id = ?',
      whereArgs: [record.id],
    );
    await syncVehicleOdometer(record.vehicleId, record.odometer);
    return count;
  }

  Future<int> deleteServiceRecord(int id) async {
    final db = await database;
    return db.delete(tableServiceRecords, where: 'id = ?', whereArgs: [id]);
  }

  // -------------------- DOCUMENTS --------------------

  Future<int> insertDocument(VehicleDocument document) async {
    final db = await database;
    return db.insert(tableDocuments, document.toMap());
  }

  Future<List<VehicleDocument>> getDocumentsByVehicle(int vehicleId) async {
    final db = await database;
    final rows = await db.query(
      tableDocuments,
      where: 'vehicle_id = ?',
      whereArgs: [vehicleId],
      orderBy: 'expiry_date ASC',
    );
    return rows.map(VehicleDocument.fromMap).toList();
  }

  Future<int> updateDocument(VehicleDocument document) async {
    final db = await database;
    return db.update(
      tableDocuments,
      document.toMap(),
      where: 'id = ?',
      whereArgs: [document.id],
    );
  }

  Future<int> deleteDocument(int id) async {
    final db = await database;
    return db.delete(tableDocuments, where: 'id = ?', whereArgs: [id]);
  }

  // -------------------- SAMPLE DATA (SRI LANKA) --------------------

  Future<void> seedSriLankanSampleData() async {
    final now = DateTime.now();

    // 1. Toyota Aqua Hybrid Car
    final carId = await insertVehicle(
      Vehicle(
        type: VehicleType.car,
        make: 'Toyota',
        model: 'Aqua',
        year: 2016,
        regNumber: 'CAB-4582',
        fuelType: FuelType.hybrid,
        currentOdometer: 64820,
      ),
    );

    final carLogs = [
      FuelLog(
        vehicleId: carId,
        date: now.subtract(const Duration(days: 72)),
        odometer: 62150,
        liters: 28.5,
        totalCost: 9462,
        isFullTank: true,
        notes: 'Ceypetco Maharagama',
      ),
      FuelLog(
        vehicleId: carId,
        date: now.subtract(const Duration(days: 54)),
        odometer: 62780,
        liters: 27.4,
        totalCost: 9097,
        isFullTank: true,
        notes: 'Lanka IOC Nugegoda',
      ),
      FuelLog(
        vehicleId: carId,
        date: now.subtract(const Duration(days: 38)),
        odometer: 63430,
        liters: 27.8,
        totalCost: 9230,
        isFullTank: true,
        notes: 'Sinopec Kottawa',
      ),
      FuelLog(
        vehicleId: carId,
        date: now.subtract(const Duration(days: 20)),
        odometer: 64110,
        liters: 28.2,
        totalCost: 9362,
        isFullTank: true,
        notes: 'Ceypetco Battaramulla',
      ),
      FuelLog(
        vehicleId: carId,
        date: now.subtract(const Duration(days: 5)),
        odometer: 64820,
        liters: 29.0,
        totalCost: 9628,
        isFullTank: true,
        notes: 'Lanka IOC Homagama',
      ),
    ];
    for (final log in carLogs) {
      await insertFuelLog(log);
    }

    await insertServiceRecord(
      ServiceRecord(
        vehicleId: carId,
        serviceType: ServiceCategories.oilChange,
        serviceDate: now.subtract(const Duration(days: 110)),
        odometer: 60200,
        cost: 18500,
        notes: '0W-20 synthetic oil + genuine Toyota filter',
        nextDueDate: now.add(const Duration(days: 18)),
        nextDueOdometer: 65200,
      ),
    );
    await insertServiceRecord(
      ServiceRecord(
        vehicleId: carId,
        serviceType: ServiceCategories.brakePads,
        serviceDate: now.subtract(const Duration(days: 220)),
        odometer: 55000,
        cost: 24000,
        notes: 'Front brake pads replaced',
        nextDueOdometer: 75000,
      ),
    );
    await insertServiceRecord(
      ServiceRecord(
        vehicleId: carId,
        serviceType: ServiceCategories.wheelAlignment,
        serviceDate: now.subtract(const Duration(days: 200)),
        odometer: 54500,
        cost: 4500,
        notes: '4-wheel alignment & balancing',
        nextDueDate: now.subtract(const Duration(days: 6)),
        nextDueOdometer: 64500,
      ),
    );

    await insertDocument(
      VehicleDocument(
        vehicleId: carId,
        docType: DocumentType.revenueLicense,
        documentNumber: 'WP-RL-2026-88412',
        issueDate: now.subtract(const Duration(days: 345)),
        expiryDate: now.add(const Duration(days: 20)),
        notes: 'Western Province Divisional Secretariat',
      ),
    );
    await insertDocument(
      VehicleDocument(
        vehicleId: carId,
        docType: DocumentType.insurance,
        documentNumber: 'SLIC-M-904521',
        issueDate: now.subtract(const Duration(days: 160)),
        expiryDate: now.add(const Duration(days: 205)),
        notes: 'Comprehensive Motor Insurance',
      ),
    );
    await insertDocument(
      VehicleDocument(
        vehicleId: carId,
        docType: DocumentType.ecoTest,
        documentNumber: 'DRIVEGREEN-448210',
        issueDate: now.subtract(const Duration(days: 355)),
        expiryDate: now.add(const Duration(days: 10)),
        notes: 'Drivegreen Maharagama Center',
      ),
    );

    // 2. Honda Dio Scooter
    final bikeId = await insertVehicle(
      Vehicle(
        type: VehicleType.bike,
        make: 'Honda',
        model: 'Dio',
        year: 2019,
        regNumber: 'BGE-7821',
        fuelType: FuelType.petrol92,
        currentOdometer: 28450,
      ),
    );

    final bikeLogs = [
      FuelLog(
        vehicleId: bikeId,
        date: now.subtract(const Duration(days: 28)),
        odometer: 27980,
        liters: 4.5,
        totalCost: 1494,
        isFullTank: true,
      ),
      FuelLog(
        vehicleId: bikeId,
        date: now.subtract(const Duration(days: 14)),
        odometer: 28210,
        liters: 4.8,
        totalCost: 1594,
        isFullTank: true,
      ),
      FuelLog(
        vehicleId: bikeId,
        date: now.subtract(const Duration(days: 2)),
        odometer: 28450,
        liters: 4.9,
        totalCost: 1627,
        isFullTank: true,
      ),
    ];
    for (final log in bikeLogs) {
      await insertFuelLog(log);
    }

    await insertServiceRecord(
      ServiceRecord(
        vehicleId: bikeId,
        serviceType: ServiceCategories.fullService,
        serviceDate: now.subtract(const Duration(days: 40)),
        odometer: 27500,
        cost: 4200,
        notes: 'Engine oil, gear oil, air filter clean',
        nextDueDate: now.add(const Duration(days: 75)),
        nextDueOdometer: 30000,
      ),
    );

    await insertDocument(
      VehicleDocument(
        vehicleId: bikeId,
        docType: DocumentType.revenueLicense,
        documentNumber: 'WP-RL-2026-11920',
        issueDate: now.subtract(const Duration(days: 120)),
        expiryDate: now.add(const Duration(days: 245)),
      ),
    );

    // 3. Bajaj RE Three-Wheeler
    final tukId = await insertVehicle(
      Vehicle(
        type: VehicleType.threeWheeler,
        make: 'Bajaj',
        model: 'RE 4S',
        year: 2017,
        regNumber: 'ABQ-3419',
        fuelType: FuelType.petrol92,
        currentOdometer: 81200,
      ),
    );

    await insertFuelLog(
      FuelLog(
        vehicleId: tukId,
        date: now.subtract(const Duration(days: 12)),
        odometer: 80960,
        liters: 7.0,
        totalCost: 2324,
        isFullTank: true,
      ),
    );
    await insertFuelLog(
      FuelLog(
        vehicleId: tukId,
        date: now.subtract(const Duration(days: 3)),
        odometer: 81200,
        liters: 7.5,
        totalCost: 2490,
        isFullTank: true,
      ),
    );
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
