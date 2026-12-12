import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 日记条目模型
class DiaryEntry {
  final int? id;
  final String text;
  final String mood;
  final String visibility; // couple / public / private
  final String date; // yyyy-MM-dd
  final String createdAt;
  final String? media; // 逗号分隔的图片路径
  final String? location;
  final int deleted; // 0 正常, 1 回收站

  DiaryEntry({
    this.id,
    required this.text,
    required this.mood,
    required this.visibility,
    required this.date,
    required this.createdAt,
    this.media,
    this.location,
    this.deleted = 0,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'text': text,
        'mood': mood,
        'visibility': visibility,
        'date': date,
        'created_at': createdAt,
        'media': media,
        'location': location,
        'deleted': deleted,
      };

  factory DiaryEntry.fromMap(Map<String, dynamic> m) => DiaryEntry(
        id: m['id'],
        text: m['text'],
        mood: m['mood'] ?? '😊',
        visibility: m['visibility'] ?? 'couple',
        date: m['date'],
        createdAt: m['created_at'],
        media: m['media'],
        location: m['location'],
        deleted: m['deleted'] ?? 0,
      );
}

/// 纪念日模型
class Anniversary {
  final int? id;
  final String type;
  final String name;
  final String date; // yyyy-MM-dd

  Anniversary({this.id, required this.type, required this.name, required this.date});

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'type': type,
        'name': name,
        'date': date,
      };

  factory Anniversary.fromMap(Map<String, dynamic> m) => Anniversary(
        id: m['id'],
        type: m['type'],
        name: m['name'],
        date: m['date'],
      );
}

class DB {
  static Database? _db;

  static Future<Database> get database async {
    if (_db != null) return _db!;
    final path = await getDatabasesPath();
    _db = await openDatabase(
      join(path, 'love_diary.db'),
      version: 2,
      onCreate: (db, v) async {
        await db.execute('''
          CREATE TABLE entries(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            text TEXT NOT NULL,
            mood TEXT DEFAULT '😊',
            visibility TEXT DEFAULT 'couple',
            date TEXT,
            created_at TEXT,
            media TEXT,
            location TEXT,
            deleted INTEGER DEFAULT 0
          )
        ''');
        await db.execute('''
          CREATE TABLE anniversaries(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            type TEXT,
            name TEXT,
            date TEXT
          )
        ''');
      },
      onUpgrade: (db, oldV, newV) async {
        if (oldV < 2) {
          await db.execute('ALTER TABLE entries ADD COLUMN deleted INTEGER DEFAULT 0');
        }
      },
    );
    return _db!;
  }

  // ===== 日记 =====
  static Future<List<DiaryEntry>> getEntries() async {
    final db = await database;
    final list = await db.query('entries', where: 'deleted = 0', orderBy: 'created_at DESC');
    return list.map(DiaryEntry.fromMap).toList();
  }

  static Future<List<DiaryEntry>> getDeletedEntries() async {
    final db = await database;
    final list = await db.query('entries', where: 'deleted = 1', orderBy: 'created_at DESC');
    return list.map(DiaryEntry.fromMap).toList();
  }

  static Future<List<DiaryEntry>> getEntriesByDate(String date) async {
    final db = await database;
    final list = await db.query('entries', where: 'date = ? AND deleted = 0', whereArgs: [date], orderBy: 'created_at DESC');
    return list.map(DiaryEntry.fromMap).toList();
  }

  static Future<int> insertEntry(DiaryEntry e) async {
    final db = await database;
    return await db.insert('entries', e.toMap());
  }

  static Future<int> updateEntry(DiaryEntry e) async {
    final db = await database;
    return await db.update('entries', e.toMap(), where: 'id = ?', whereArgs: [e.id]);
  }

  // 软删除：标记进回收站
  static Future<int> deleteEntry(int id) async {
    final db = await database;
    return await db.update('entries', {'deleted': 1}, where: 'id = ?', whereArgs: [id]);
  }

  // 从回收站恢复
  static Future<int> restoreEntry(int id) async {
    final db = await database;
    return await db.update('entries', {'deleted': 0}, where: 'id = ?', whereArgs: [id]);
  }

  // 彻底删除（含媒体文件由调用方清理）
  static Future<int> purgeEntry(int id) async {
    final db = await database;
    return await db.delete('entries', where: 'id = ?', whereArgs: [id]);
  }

  // ===== 纪念日 =====
  static Future<List<Anniversary>> getAnniversaries() async {
    final db = await database;
    final list = await db.query('anniversaries', orderBy: 'date ASC');
    return list.map(Anniversary.fromMap).toList();
  }

  static Future<int> insertAnniversary(Anniversary a) async {
    final db = await database;
    return await db.insert('anniversaries', a.toMap());
  }

  static Future<int> deleteAnniversary(int id) async {
    final db = await database;
    return await db.delete('anniversaries', where: 'id = ?', whereArgs: [id]);
  }

  // ===== 设置（在一起纪念日等） =====
  static Future<String?> getSetting(String key) async {
    final sp = await SharedPreferences.getInstance();
    return sp.getString(key);
  }

  static Future<void> setSetting(String key, String value) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(key, value);
  }
}
