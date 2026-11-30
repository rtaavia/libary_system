import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('libary_system.db');

    // Pastikan tabel profil mahasiswa ada di database
    await _database!.execute('''
      CREATE TABLE IF NOT EXISTS tbl_profile (
        nim           TEXT PRIMARY KEY,
        foto_path     TEXT,
        scale         REAL,
        offset_x      REAL,
        offset_y      REAL,
        avatar_code   INTEGER
      )
    ''');

    // Migrasi kolom baru jika belum ada (Jam, Status, Tanggal Kembali)
    try {
      await _database!.execute("ALTER TABLE tbl_peminjaman ADD COLUMN jam_pinjam TEXT DEFAULT '10:00 WIB'");
    } catch (_) {}
    try {
      await _database!.execute("ALTER TABLE tbl_peminjaman ADD COLUMN status TEXT DEFAULT 'Sedang Dipinjam'");
    } catch (_) {}
    try {
      await _database!.execute("ALTER TABLE tbl_peminjaman ADD COLUMN tanggal_kembali TEXT");
    } catch (_) {}

    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS tbl_peminjaman (
        id              INTEGER PRIMARY KEY AUTOINCREMENT,
        nim_mahasiswa   TEXT    NOT NULL,
        nama_mahasiswa  TEXT    NOT NULL,
        judul_buku      TEXT    NOT NULL,
        kategori_buku   TEXT    NOT NULL,
        semester        TEXT    NOT NULL,
        jenis_pinjam    TEXT    NOT NULL,
        tanggal_pinjam  TEXT    NOT NULL,
        jam_pinjam      TEXT    DEFAULT '10:00 WIB',
        status          TEXT    DEFAULT 'Sedang Dipinjam',
        tanggal_kembali TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS tbl_profile (
        nim           TEXT PRIMARY KEY,
        foto_path     TEXT,
        scale         REAL,
        offset_x      REAL,
        offset_y      REAL,
        avatar_code   INTEGER
      )
    ''');
  }

  // ===== CRUD PEMINJAMAN =====
  Future<int> insertPeminjaman(Map<String, dynamic> data) async {
    final db = await database;
    return await db.insert('tbl_peminjaman', data);
  }

  Future<List<Map<String, dynamic>>> getAllPeminjaman() async {
    final db = await database;
    return await db.query('tbl_peminjaman', orderBy: 'id DESC');
  }

  // Ambil data peminjaman berdasarkan NIM mahasiswa yang login
  Future<List<Map<String, dynamic>>> getPeminjamanByNim(String nim) async {
    final db = await database;
    return await db.query(
      'tbl_peminjaman',
      where: 'nim_mahasiswa = ?',
      whereArgs: [nim],
      orderBy: 'id DESC',
    );
  }

  // Update status buku menjadi 'Sudah Dikembalikan'
  Future<int> kembalikanBuku(int id, String waktuKembali) async {
    final db = await database;
    return await db.update(
      'tbl_peminjaman',
      {
        'status': 'Sudah Dikembalikan',
        'tanggal_kembali': waktuKembali,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deletePeminjaman(int id) async {
    final db = await database;
    return await db.delete('tbl_peminjaman', where: 'id = ?', whereArgs: [id]);
  }

  // ===== CRUD FOTO PROFIL MAHASISWA =====
  Future<int> saveProfile(Map<String, dynamic> data) async {
    final db = await database;
    return await db.insert(
      'tbl_profile',
      data,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, dynamic>?> getProfile(String nim) async {
    final db = await database;
    final results = await db.query(
      'tbl_profile',
      where: 'nim = ?',
      whereArgs: [nim],
      limit: 1,
    );
    if (results.isNotEmpty) return results.first;
    return null;
  }

  Future<int> deleteProfilePhoto(String nim) async {
    final db = await database;
    return await db.delete('tbl_profile', where: 'nim = ?', whereArgs: [nim]);
  }
}
