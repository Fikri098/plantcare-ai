// Named parameters cannot be private, so the fields below are assigned in the
// initializer list instead of using initializing formals.
// ignore_for_file: prefer_initializing_formals
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_constants.dart';

/// Owns the local SQLite database.
///
/// A [DatabaseFactory] and [overridePath] may be supplied so repository tests
/// can run on the Dart VM using `sqflite_common_ffi`.
class AppDatabase {
  AppDatabase({DatabaseFactory? factory, String? overridePath})
      : _factory = factory,
        _overridePath = overridePath;

  final DatabaseFactory? _factory;
  final String? _overridePath;
  Database? _database;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null) return existing;
    final opened = await _open();
    _database = opened;
    return opened;
  }

  Future<Database> _open() async {
    final factory = _factory ?? databaseFactory;
    final path = _overridePath ?? p.join(await factory.getDatabasesPath(), 'plantcare_ai.db');
    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: AppConstants.databaseVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (db, version) async {
          await _createSchema(db);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          // Version 1 is the initial schema. Future migrations must be
          // additive and documented in docs/database/DATABASE_SCHEMA.md.
        },
      ),
    );
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }

  static Future<void> _createSchema(Database db) async {
    final batch = db.batch();

    batch.execute('''
      CREATE TABLE installed_modules (
        module_id TEXT PRIMARY KEY,
        module_name TEXT NOT NULL,
        plant_id TEXT NOT NULL,
        plant_name TEXT NOT NULL,
        version TEXT NOT NULL,
        schema_version INTEGER NOT NULL,
        minimum_app_version TEXT NOT NULL,
        publisher_name TEXT NOT NULL DEFAULT '',
        publisher_id TEXT NOT NULL DEFAULT '',
        license_name TEXT NOT NULL DEFAULT '',
        is_mock INTEGER NOT NULL DEFAULT 0,
        enabled INTEGER NOT NULL DEFAULT 1,
        install_path TEXT NOT NULL,
        manifest_json TEXT NOT NULL,
        installed_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        status TEXT NOT NULL,
        size_bytes INTEGER NOT NULL DEFAULT 0,
        class_count INTEGER NOT NULL DEFAULT 0,
        signature_verified INTEGER NOT NULL DEFAULT 0,
        reference_json TEXT
      )
    ''');
    batch.execute('CREATE INDEX idx_modules_plant ON installed_modules(plant_id)');
    batch.execute('CREATE INDEX idx_modules_enabled ON installed_modules(enabled)');

    batch.execute('''
      CREATE TABLE module_files (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        module_id TEXT NOT NULL,
        relative_path TEXT NOT NULL,
        role TEXT NOT NULL,
        sha256 TEXT,
        size_bytes INTEGER NOT NULL DEFAULT 0,
        UNIQUE(module_id, relative_path),
        FOREIGN KEY(module_id) REFERENCES installed_modules(module_id) ON DELETE CASCADE
      )
    ''');
    batch.execute('CREATE INDEX idx_module_files_module ON module_files(module_id)');

    batch.execute('''
      CREATE TABLE plants (
        id TEXT PRIMARY KEY,
        plant_type TEXT NOT NULL,
        variety TEXT,
        name TEXT NOT NULL,
        planting_date TEXT,
        location TEXT,
        growth_stage TEXT,
        latest_condition TEXT,
        module_id TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    batch.execute('CREATE INDEX idx_plants_type ON plants(plant_type)');

    batch.execute('''
      CREATE TABLE diagnosis_records (
        id TEXT PRIMARY KEY,
        report_number TEXT NOT NULL,
        plant_record_id TEXT,
        module_id TEXT NOT NULL,
        module_name TEXT NOT NULL,
        module_version TEXT NOT NULL,
        model_version TEXT,
        plant_type TEXT NOT NULL,
        timestamp TEXT NOT NULL,
        image_path TEXT,
        predicted_label TEXT NOT NULL,
        display_label TEXT NOT NULL,
        confidence REAL NOT NULL,
        status TEXT NOT NULL,
        is_mock INTEGER NOT NULL DEFAULT 0,
        explanation TEXT,
        symptoms_json TEXT,
        causes_json TEXT,
        recommendations_json TEXT,
        prevention_json TEXT,
        safety_json TEXT,
        alternatives_json TEXT,
        guide_ids_json TEXT,
        limitations TEXT,
        engine_id TEXT,
        FOREIGN KEY(plant_record_id) REFERENCES plants(id) ON DELETE SET NULL
      )
    ''');
    batch.execute('CREATE INDEX idx_diagnosis_timestamp ON diagnosis_records(timestamp DESC)');
    batch.execute('CREATE INDEX idx_diagnosis_plant ON diagnosis_records(plant_record_id)');
    batch.execute('CREATE INDEX idx_diagnosis_module ON diagnosis_records(module_id)');
    batch.execute('CREATE INDEX idx_diagnosis_label ON diagnosis_records(predicted_label)');

    batch.execute('''
      CREATE TABLE diagnosis_images (
        id TEXT PRIMARY KEY,
        diagnosis_id TEXT NOT NULL,
        file_path TEXT NOT NULL,
        kind TEXT NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY(diagnosis_id) REFERENCES diagnosis_records(id) ON DELETE CASCADE
      )
    ''');
    batch.execute('CREATE INDEX idx_diagnosis_images_diagnosis ON diagnosis_images(diagnosis_id)');

    batch.execute('''
      CREATE TABLE care_guides (
        guide_id TEXT PRIMARY KEY,
        plant_id TEXT NOT NULL,
        plant_name TEXT NOT NULL,
        module_id TEXT NOT NULL,
        title TEXT NOT NULL,
        category TEXT NOT NULL,
        summary TEXT NOT NULL DEFAULT '',
        description TEXT NOT NULL DEFAULT '',
        content_json TEXT NOT NULL,
        source_status TEXT NOT NULL DEFAULT 'unverified',
        content_version TEXT NOT NULL DEFAULT '0.0.0',
        last_verified_at TEXT NOT NULL DEFAULT '',
        reviewer TEXT NOT NULL DEFAULT '',
        is_mock INTEGER NOT NULL DEFAULT 0
      )
    ''');
    batch.execute('CREATE INDEX idx_care_guides_module ON care_guides(module_id)');
    batch.execute('CREATE INDEX idx_care_guides_plant ON care_guides(plant_id)');

    batch.execute('''
      CREATE TABLE treatment_guides (
        guide_id TEXT PRIMARY KEY,
        plant_id TEXT NOT NULL,
        module_id TEXT NOT NULL,
        title TEXT NOT NULL,
        content_json TEXT NOT NULL,
        source_status TEXT NOT NULL DEFAULT 'unverified',
        content_version TEXT NOT NULL DEFAULT '0.0.0',
        last_verified_at TEXT NOT NULL DEFAULT '',
        reviewer TEXT NOT NULL DEFAULT '',
        is_mock INTEGER NOT NULL DEFAULT 0
      )
    ''');

    batch.execute('''
      CREATE TABLE care_actions (
        id TEXT PRIMARY KEY,
        plant_id TEXT NOT NULL,
        guide_id TEXT,
        diagnosis_id TEXT,
        action_type TEXT NOT NULL,
        title TEXT NOT NULL,
        notes TEXT,
        performed_at TEXT NOT NULL,
        done INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY(plant_id) REFERENCES plants(id) ON DELETE CASCADE
      )
    ''');
    batch.execute('CREATE INDEX idx_care_actions_plant ON care_actions(plant_id, performed_at DESC)');

    batch.execute('''
      CREATE TABLE monitoring_records (
        id TEXT PRIMARY KEY,
        plant_id TEXT NOT NULL,
        diagnosis_id TEXT,
        status TEXT NOT NULL,
        notes TEXT,
        photo_path TEXT,
        created_at TEXT NOT NULL,
        next_check_at TEXT,
        FOREIGN KEY(plant_id) REFERENCES plants(id) ON DELETE CASCADE
      )
    ''');
    batch.execute('CREATE INDEX idx_monitoring_plant ON monitoring_records(plant_id, created_at DESC)');
    batch.execute('CREATE INDEX idx_monitoring_next ON monitoring_records(next_check_at)');

    batch.execute('''
      CREATE TABLE notification_schedules (
        id TEXT PRIMARY KEY,
        target_type TEXT NOT NULL,
        target_id TEXT NOT NULL,
        title TEXT NOT NULL,
        body TEXT NOT NULL,
        scheduled_at TEXT NOT NULL,
        recurrence TEXT NOT NULL DEFAULT 'none',
        enabled INTEGER NOT NULL DEFAULT 1,
        notification_id INTEGER NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
    batch.execute('CREATE INDEX idx_notifications_enabled ON notification_schedules(enabled, scheduled_at)');

    batch.execute('''
      CREATE TABLE pdf_documents (
        id TEXT PRIMARY KEY,
        kind TEXT NOT NULL,
        title TEXT NOT NULL,
        file_path TEXT NOT NULL,
        reference_id TEXT,
        created_at TEXT NOT NULL,
        size_bytes INTEGER NOT NULL DEFAULT 0
      )
    ''');
    batch.execute('CREATE INDEX idx_pdf_created ON pdf_documents(created_at DESC)');
    batch.execute('CREATE INDEX idx_pdf_reference ON pdf_documents(reference_id)');

    batch.execute('''
      CREATE TABLE app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await batch.commit(noResult: true);
  }
}
