import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/health_measurement.dart';
import '../models/user_profile.dart';

class DatabaseService {
  static Database? _database;
  
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'health_monitor.db');
    
    return await openDatabase(
      path,
      version: 1,
      onCreate: _createTables,
    );
  }

  Future<void> _createTables(Database db, int version) async {
    await db.execute('''
      CREATE TABLE measurements (
        id TEXT PRIMARY KEY,
        type INTEGER NOT NULL,
        timestamp INTEGER NOT NULL,
        data TEXT NOT NULL,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE user_profile (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        gender INTEGER NOT NULL,
        birth_date INTEGER NOT NULL,
        height INTEGER NOT NULL,
        weight INTEGER NOT NULL
      )
    ''');
  }

  Future<void> initialize() async {
    await database;
  }

  Future<void> saveMeasurement(HealthMeasurement measurement) async {
    final db = await database;
    await db.insert(
      'measurements',
      {
        'id': measurement.id,
        'type': measurement.type.index,
        'timestamp': measurement.timestamp.millisecondsSinceEpoch,
        'data': jsonEncode(measurement.values),
        'notes': measurement.notes,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<HealthMeasurement>> getAllMeasurements() async {
    final db = await database;
    final maps = await db.query(
      'measurements',
      orderBy: 'timestamp DESC',
    );

    return maps.map((map) => HealthMeasurement(
      id: map['id'] as String,
      type: MeasurementType.values[map['type'] as int],
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int),
      values: jsonDecode(map['data'] as String),
      notes: map['notes'] as String?,
    )).toList();
  }

  Future<List<HealthMeasurement>> getMeasurementsByType(MeasurementType type) async {
    final db = await database;
    final maps = await db.query(
      'measurements',
      where: 'type = ?',
      whereArgs: [type.index],
      orderBy: 'timestamp DESC',
    );

    return maps.map((map) => HealthMeasurement(
      id: map['id'] as String,
      type: MeasurementType.values[map['type'] as int],
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int),
      values: jsonDecode(map['data'] as String),
      notes: map['notes'] as String?,
    )).toList();
  }

  Future<void> deleteMeasurement(String id) async {
    final db = await database;
    await db.delete(
      'measurements',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> saveUserProfile(UserProfile profile) async {
    final db = await database;
    await db.insert(
      'user_profile',
      {
        'id': 1,
        'name': profile.name,
        'gender': profile.gender,
        'birth_date': profile.birthDate.millisecondsSinceEpoch,
        'height': profile.height,
        'weight': profile.weight,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<UserProfile?> getUserProfile() async {
    final db = await database;
    final maps = await db.query(
      'user_profile',
      where: 'id = ?',
      whereArgs: [1],
    );

    if (maps.isEmpty) return null;

    final map = maps.first;
    return UserProfile(
      name: map['name'] as String,
      gender: map['gender'] as int,
      birthDate: DateTime.fromMillisecondsSinceEpoch(map['birth_date'] as int),
      height: map['height'] as int,
      weight: map['weight'] as int,
    );
  }

  Future<void> clearAllData() async {
    final db = await database;
    await db.delete('measurements');
    await db.delete('user_profile');
  }
}