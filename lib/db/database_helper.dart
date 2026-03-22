import 'dart:io';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class DB {
  static Database? _db;

  static Future<Database> get instance async {
    if (_db != null) return _db!;
    _db = await _init();
    return _db!;
  }

  static Future<Database> _init() async {
    // FFI init for desktop
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    final dir  = await getApplicationDocumentsDirectory();
    final path = join(dir.path, 'khat_al_maa.db');

    return databaseFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: _onCreate,
      ),
    );
  }

  static Future<void> _onCreate(Database db, int v) async {
    final batch = db.batch();

    // ── المواقع ─────────────────────────────────────────────
    batch.execute('''CREATE TABLE sites(
      id          INTEGER PRIMARY KEY AUTOINCREMENT,
      name        TEXT NOT NULL,
      description TEXT DEFAULT '',
      created_at  TEXT DEFAULT (datetime('now','localtime'))
    )''');

    // ── أسماء بنود الحرف (قابلة للتعديل) ───────────────────
    batch.execute('''CREATE TABLE trade_item_names(
      id          INTEGER PRIMARY KEY AUTOINCREMENT,
      site_id     INTEGER NOT NULL,
      trade_code  TEXT NOT NULL,
      item_index  INTEGER NOT NULL,
      item_name   TEXT NOT NULL,
      UNIQUE(site_id, trade_code, item_index),
      FOREIGN KEY(site_id) REFERENCES sites(id) ON DELETE CASCADE
    )''');

    // ── مصروفات الواصل (t1) ──────────────────────────────
    batch.execute('''CREATE TABLE wasil_rows(
      id          INTEGER PRIMARY KEY AUTOINCREMENT,
      site_id     INTEGER NOT NULL,
      trade_code  TEXT NOT NULL,
      row_date    TEXT DEFAULT '',
      description TEXT DEFAULT '',
      amount      REAL DEFAULT 0,
      contractor  TEXT DEFAULT '',
      FOREIGN KEY(site_id) REFERENCES sites(id) ON DELETE CASCADE
    )''');

    // ── حصر الكميات (t2) ─────────────────────────────────
    batch.execute('''CREATE TABLE hasr_rows(
      id          INTEGER PRIMARY KEY AUTOINCREMENT,
      site_id     INTEGER NOT NULL,
      trade_code  TEXT NOT NULL,
      description TEXT DEFAULT '',
      qty0 REAL DEFAULT 0, date0 TEXT DEFAULT '',
      qty1 REAL DEFAULT 0, date1 TEXT DEFAULT '',
      qty2 REAL DEFAULT 0, date2 TEXT DEFAULT '',
      qty3 REAL DEFAULT 0, date3 TEXT DEFAULT '',
      qty4 REAL DEFAULT 0, date4 TEXT DEFAULT '',
      FOREIGN KEY(site_id) REFERENCES sites(id) ON DELETE CASCADE
    )''');

    // ── تصفية الحسابات (tA) ──────────────────────────────
    batch.execute('''CREATE TABLE tasfiya_rows(
      id           INTEGER PRIMARY KEY AUTOINCREMENT,
      site_id      INTEGER NOT NULL,
      trade_code   TEXT NOT NULL,
      is_base      INTEGER DEFAULT 1,
      item_index   INTEGER DEFAULT -1,
      description  TEXT DEFAULT '',
      unit         TEXT DEFAULT 'م2',
      price        REAL DEFAULT 0,
      qty          REAL DEFAULT 0,
      discount_pct REAL DEFAULT 0,
      sort_order   INTEGER DEFAULT 0,
      FOREIGN KEY(site_id) REFERENCES sites(id) ON DELETE CASCADE
    )''');

    // ── الموظفين ─────────────────────────────────────────
    batch.execute('''CREATE TABLE employees(
      id          INTEGER PRIMARY KEY AUTOINCREMENT,
      site_id     INTEGER NOT NULL,
      name        TEXT NOT NULL,
      job         TEXT DEFAULT '',
      base_salary REAL DEFAULT 0,
      FOREIGN KEY(site_id) REFERENCES sites(id) ON DELETE CASCADE
    )''');

    // ── معاملات الموظف (خصومات / سلف / إضافي) ───────────
    batch.execute('''CREATE TABLE emp_transactions(
      id          INTEGER PRIMARY KEY AUTOINCREMENT,
      employee_id INTEGER NOT NULL,
      type        TEXT NOT NULL CHECK(type IN ('disc','loan','bonus')),
      trans_date  TEXT DEFAULT '',
      description TEXT DEFAULT '',
      amount      REAL DEFAULT 0,
      FOREIGN KEY(employee_id) REFERENCES employees(id) ON DELETE CASCADE
    )''');

    // ── يوميات الشركة ─────────────────────────────────────
    batch.execute('''CREATE TABLE daily_rows(
      id          INTEGER PRIMARY KEY AUTOINCREMENT,
      site_id     INTEGER NOT NULL,
      row_date    TEXT DEFAULT '',
      name        TEXT DEFAULT '',
      job         TEXT DEFAULT '',
      ajr         REAL DEFAULT 0,
      extra       REAL DEFAULT 0,
      wasil       REAL DEFAULT 0,
      daftar      TEXT DEFAULT '',
      page_num    TEXT DEFAULT '',
      FOREIGN KEY(site_id) REFERENCES sites(id) ON DELETE CASCADE
    )''');

    // ── المشتريات ────────────────────────────────────────
    batch.execute('''CREATE TABLE purchases(
      id          INTEGER PRIMARY KEY AUTOINCREMENT,
      site_id     INTEGER NOT NULL,
      purch_date  TEXT DEFAULT '',
      item_name   TEXT DEFAULT '',
      unit        TEXT DEFAULT '',
      qty         REAL DEFAULT 0,
      price       REAL DEFAULT 0,
      FOREIGN KEY(site_id) REFERENCES sites(id) ON DELETE CASCADE
    )''');

    // ── المعدات ──────────────────────────────────────────
    batch.execute('''CREATE TABLE equipment(
      id          INTEGER PRIMARY KEY AUTOINCREMENT,
      site_id     INTEGER NOT NULL,
      equip_name  TEXT DEFAULT '',
      gaz         REAL DEFAULT 0,
      oil         REAL DEFAULT 0,
      maintenance REAL DEFAULT 0,
      license_fee REAL DEFAULT 0,
      FOREIGN KEY(site_id) REFERENCES sites(id) ON DELETE CASCADE
    )''');

    // ── أصول الشركة والمخازن ─────────────────────────────
    batch.execute('''CREATE TABLE assets(
      id          INTEGER PRIMARY KEY AUTOINCREMENT,
      description TEXT DEFAULT '',
      unit        TEXT DEFAULT '',
      size_desc   TEXT DEFAULT '',
      qty_main    REAL DEFAULT 0,
      qty_purch   REAL DEFAULT 0,
      purch_date  TEXT DEFAULT '',
      qty_site    REAL DEFAULT 0,
      site_date   TEXT DEFAULT '',
      hasr_date   TEXT DEFAULT '',
      wh_main     REAL DEFAULT 0,
      wh_site     REAL DEFAULT 0,
      missing     REAL DEFAULT 0
    )''');

    await batch.commit(noResult: true);
  }

  // ── SITES ─────────────────────────────────────────────────
  static Future<int> insertSite(String name, String desc) async {
    final db = await instance;
    return db.insert('sites', {'name': name, 'description': desc});
  }

  static Future<List<Map<String, dynamic>>> getSites() async {
    final db = await instance;
    return db.query('sites', orderBy: 'id ASC');
  }

  static Future<void> updateSite(int id, String name, String desc) async {
    final db = await instance;
    await db.update('sites', {'name': name, 'description': desc},
        where: 'id=?', whereArgs: [id]);
  }

  static Future<void> deleteSite(int id) async {
    final db = await instance;
    await db.delete('sites', where: 'id=?', whereArgs: [id]);
  }

  // ── TRADE ITEM NAMES ─────────────────────────────────────
  static final Map<String, List<String>> _defaultNames = {
    'nag': ['العادية', 'المسلحة', 'الحوائط', 'الأعمدة', 'السقف'],
    'had': ['العادية', 'المسلحة', 'الحوائط', 'الأعمدة', 'السقف'],
  };

  static Future<List<String>> getItemNames(int siteId, String code) async {
    final db = await instance;
    final rows = await db.query('trade_item_names',
        where: 'site_id=? AND trade_code=?',
        whereArgs: [siteId, code],
        orderBy: 'item_index ASC');
    if (rows.isEmpty) {
      return _defaultNames[code] ??
          List.generate(5, (i) => 'بند ${i + 1}');
    }
    return rows.map((r) => r['item_name'] as String).toList();
  }

  static Future<void> saveItemNames(
      int siteId, String code, List<String> names) async {
    final db = await instance;
    await db.delete('trade_item_names',
        where: 'site_id=? AND trade_code=?', whereArgs: [siteId, code]);
    for (int i = 0; i < names.length; i++) {
      await db.insert('trade_item_names', {
        'site_id': siteId,
        'trade_code': code,
        'item_index': i,
        'item_name': names[i],
      });
    }
  }

  // ── GENERIC CRUD ─────────────────────────────────────────
  static Future<int> insert(String table, Map<String, dynamic> data) async {
    final db = await instance;
    return db.insert(table, data);
  }

  static Future<List<Map<String, dynamic>>> getRows(
    String table,
    int siteId, {
    String? tradeCode,
    String orderBy = 'id ASC',
  }) async {
    final db = await instance;
    if (tradeCode != null) {
      return db.query(table,
          where: 'site_id=? AND trade_code=?',
          whereArgs: [siteId, tradeCode],
          orderBy: orderBy);
    }
    return db.query(table,
        where: 'site_id=?', whereArgs: [siteId], orderBy: orderBy);
  }

  static Future<void> updateRow(
      String table, int id, Map<String, dynamic> data) async {
    final db = await instance;
    await db.update(table, data, where: 'id=?', whereArgs: [id]);
  }

  static Future<void> deleteRow(String table, int id) async {
    final db = await instance;
    await db.delete(table, where: 'id=?', whereArgs: [id]);
  }

  // ── EMPLOYEES ────────────────────────────────────────────
  static Future<List<Map<String, dynamic>>> getEmployees(int siteId) async {
    final db = await instance;
    return db.query('employees',
        where: 'site_id=?', whereArgs: [siteId], orderBy: 'id ASC');
  }

  static Future<List<Map<String, dynamic>>> getEmpTransactions(
      int empId, String type) async {
    final db = await instance;
    return db.query('emp_transactions',
        where: 'employee_id=? AND type=?',
        whereArgs: [empId, type],
        orderBy: 'id ASC');
  }

  // ── ASSETS ───────────────────────────────────────────────
  static Future<List<Map<String, dynamic>>> getAllAssets() async {
    final db = await instance;
    return db.query('assets', orderBy: 'id ASC');
  }

  // ── DB PATH ──────────────────────────────────────────────
  static Future<String> getDbPath() async {
    final dir = await getApplicationDocumentsDirectory();
    return join(dir.path, 'khat_al_maa.db');
  }
}
