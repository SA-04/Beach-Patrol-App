import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/patrol.dart';
import '../models/gps_point.dart';
import '../models/observation.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('beach_patrol.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 2,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Add server_id column to patrols table
      await db.execute('ALTER TABLE patrols ADD COLUMN server_id INTEGER');
    }
  }

  Future<void> _createDB(Database db, int version) async {
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const textType = 'TEXT NOT NULL';
    const realType = 'REAL';
    const intType = 'INTEGER';

    // Patrols table
    await db.execute('''
      CREATE TABLE patrols (
        id $idType,
        start_time $textType,
        end_time TEXT,
        total_distance $realType,
        sync_status $textType,
        weather TEXT,
        beach_conditions TEXT,
        notes TEXT,
        server_id $intType
      )
    ''');

    // GPS Points table
    await db.execute('''
      CREATE TABLE gps_points (
        id $idType,
        patrol_id $intType NOT NULL,
        latitude $realType NOT NULL,
        longitude $realType NOT NULL,
        timestamp $textType,
        accuracy $realType,
        altitude $realType,
        speed $realType,
        FOREIGN KEY (patrol_id) REFERENCES patrols (id) ON DELETE CASCADE
      )
    ''');

    // Observations table
    await db.execute('''
      CREATE TABLE observations (
        id $idType,
        patrol_id $intType NOT NULL,
        species $textType,
        count $intType NOT NULL,
        notes TEXT,
        latitude $realType NOT NULL,
        longitude $realType NOT NULL,
        timestamp $textType,
        condition TEXT,
        photo_path TEXT,
        FOREIGN KEY (patrol_id) REFERENCES patrols (id) ON DELETE CASCADE
      )
    ''');
  }

  // Patrol CRUD operations
  Future<int> createPatrol(Patrol patrol) async {
    final db = await database;
    return await db.insert('patrols', patrol.toMap());
  }

  Future<Patrol?> getPatrol(int id) async {
    final db = await database;
    final maps = await db.query(
      'patrols',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      return Patrol.fromMap(maps.first);
    }
    return null;
  }

  Future<List<Patrol>> getAllPatrols() async {
    final db = await database;
    final result = await db.query('patrols', orderBy: 'start_time DESC');
    return result.map((map) => Patrol.fromMap(map)).toList();
  }

  Future<int> updatePatrol(Patrol patrol) async {
    final db = await database;
    return await db.update(
      'patrols',
      patrol.toMap(),
      where: 'id = ?',
      whereArgs: [patrol.id],
    );
  }

  Future<int> deletePatrol(int id) async {
    final db = await database;
    return await db.delete(
      'patrols',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // GPS Point operations
  Future<int> createGpsPoint(GpsPoint point) async {
    final db = await database;
    return await db.insert('gps_points', point.toMap());
  }

  Future<List<GpsPoint>> getGpsPointsForPatrol(int patrolId) async {
    final db = await database;
    final result = await db.query(
      'gps_points',
      where: 'patrol_id = ?',
      whereArgs: [patrolId],
      orderBy: 'timestamp ASC',
    );
    return result.map((map) => GpsPoint.fromMap(map)).toList();
  }

  // Observation operations
  Future<int> createObservation(Observation observation) async {
    final db = await database;
    return await db.insert('observations', observation.toMap());
  }

  Future<List<Observation>> getObservationsForPatrol(int patrolId) async {
    final db = await database;
    final result = await db.query(
      'observations',
      where: 'patrol_id = ?',
      whereArgs: [patrolId],
      orderBy: 'timestamp DESC',
    );
    return result.map((map) => Observation.fromMap(map)).toList();
  }

  Future<int> updateObservation(Observation observation) async {
    final db = await database;
    return await db.update(
      'observations',
      observation.toMap(),
      where: 'id = ?',
      whereArgs: [observation.id],
    );
  }

  Future<int> deleteObservation(int id) async {
    final db = await database;
    return await db.delete(
      'observations',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Get patrols pending sync
  Future<List<Patrol>> getPendingSyncPatrols() async {
    final db = await database;
    final result = await db.query(
      'patrols',
      where: 'sync_status = ?',
      whereArgs: ['pending'],
    );
    return result.map((map) => Patrol.fromMap(map)).toList();
  }

  // Close database
  Future<void> close() async {
    final db = await database;
    await db.close();
  }
}
