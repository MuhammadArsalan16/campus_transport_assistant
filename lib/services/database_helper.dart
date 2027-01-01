import 'sqlite_web.dart' if (dart.library.io) 'sqlite_desktop.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/bus_route.dart';
import '../models/travel_advisory.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  static void useTestDatabase(Database db) {
    _database = db;
  }

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('namal_transport.db');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    if (!kIsWeb) configureSqlite();

    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);

    return await openDatabase(
      path,
      version: 2,
      onCreate: createSchema,
      onUpgrade: (db, old, _) async {
        if (old < 2) await createReports(db);
      },
    );
  }

  Future<void> createSchema(Database db, int version) async {
    await createReports(db);
    await db.execute('''
      CREATE TABLE routes (
        id TEXT PRIMARY KEY,
        routeNumber TEXT NOT NULL,
        routeName TEXT NOT NULL,
        busPlateNumber TEXT NOT NULL,
        driverName TEXT NOT NULL,
        driverPhone TEXT NOT NULL,
        shift TEXT NOT NULL,
        status TEXT NOT NULL,
        delayMinutes INTEGER NOT NULL,
        stopsJson TEXT NOT NULL,
        isFavourite INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE saved_advisories (
        id TEXT PRIMARY KEY,
        location TEXT NOT NULL,
        temperatureC REAL NOT NULL,
        windSpeedKmh REAL NOT NULL,
        weatherCode INTEGER NOT NULL,
        conditionSummary TEXT NOT NULL,
        routeImpactNote TEXT NOT NULL,
        fetchedAt TEXT NOT NULL
      )
    ''');
  }

  // --- ROUTES CRUD ---

  Future<void> insertRoute(BusRoute route) async {
    if (kIsWeb) return;
    final db = await database;
    await db.insert(
      'routes',
      route.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<BusRoute>> getAllRoutes() async {
    if (kIsWeb) return [];
    final db = await database;
    final maps = await db.query('routes', orderBy: 'routeNumber ASC');
    return maps.map((m) => BusRoute.fromDbMap(m)).toList();
  }

  Future<int> updateRoute(BusRoute route) async {
    if (kIsWeb) return 0;
    final db = await database;
    return await db.update(
      'routes',
      route.toDbMap(),
      where: 'id = ?',
      whereArgs: [route.id],
    );
  }

  Future<int> deleteRoute(String id) async {
    if (kIsWeb) return 0;
    final db = await database;
    return await db.delete('routes', where: 'id = ?', whereArgs: [id]);
  }

  // --- SAVED API ADVISORIES CRUD (Task 5) ---

  Future<bool> saveAdvisory(TravelAdvisory advisory) async {
    if (kIsWeb) return false;
    final db = await database;
    final existing = await db.query(
      'saved_advisories',
      where: 'id = ?',
      whereArgs: [advisory.id],
    );
    if (existing.isNotEmpty) {
      return false; // Duplicate prevented
    }
    await db.insert('saved_advisories', advisory.toDbMap());
    return true;
  }

  Future<List<TravelAdvisory>> getSavedAdvisories() async {
    if (kIsWeb) return [];
    final db = await database;
    final maps = await db.query('saved_advisories', orderBy: 'fetchedAt DESC');
    return maps.map((m) => TravelAdvisory.fromDbMap(m)).toList();
  }

  Future<int> deleteAdvisory(String id) async {
    if (kIsWeb) return 0;
    final db = await database;
    return await db.delete(
      'saved_advisories',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  static Future<void> createReports(Database db) => db.execute("""
    CREATE TABLE reports(
      id TEXT PRIMARY KEY, userId TEXT NOT NULL, routeNumber TEXT NOT NULL,
      description TEXT NOT NULL, localImagePath TEXT, imageUrl TEXT,
      synced INTEGER NOT NULL DEFAULT 0, deleted INTEGER NOT NULL DEFAULT 0
    )
  """);

  Future<List<Map<String, dynamic>>> reports(String uid) async {
    if (kIsWeb) return [];
    return (await database).query(
      'reports',
      where: 'userId = ?',
      whereArgs: [uid],
      orderBy: 'rowid DESC',
    );
  }

  Future<void> saveReport(Map<String, dynamic> row) async {
    if (kIsWeb) return;
    await (await database).insert(
      'reports',
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
