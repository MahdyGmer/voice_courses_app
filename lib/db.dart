// import 'package:sqflite/sqflite.dart';
// import 'package:path/path.dart';

// class LocalDatabase {
//   static final LocalDatabase _instance = LocalDatabase._internal();
//   factory LocalDatabase() => _instance;
//   LocalDatabase._internal();

//   Database? _db;

//   Future<Database> get database async {
//     if (_db != null) return _db!;
//     _db = await _initDB();
//     return _db!;
//   }

//   Future<Database> _initDB() async {
//     final dbPath = await getDatabasesPath();
//     final path = join(dbPath, 'user_selection.db');

//     return await openDatabase(
//       path,
//       version: 1,
//       onCreate: (db, version) async {
//         // جدول لتخزين اختيار المستخدم (التخصص - المستوى - السمستر)
//         await db.execute('''
//           CREATE TABLE selection(
//             id INTEGER PRIMARY KEY AUTOINCREMENT,
//             specialization TEXT,
//             level INTEGER,
//             semester TEXT
//           )
//         ''');

//         // لاحقًا: جدول لتخزين تقدم المستخدم في المحاضرة
//         // CREATE TABLE lecture_progress(courseId TEXT, lectureId TEXT, lastPosition INTEGER)
//       },
//     );
//   }

//   Future<void> saveSelection(String specialization, int level, String semester) async {
//     final db = await database;
//     await db.delete('selection'); // مسح الاختيار السابق قبل الحفظ
//     await db.insert('selection', {
//       'specialization': specialization,
//       'level': level,
//       'semester': semester,
//     });
//   }

//   Future<Map<String, dynamic>?> getSelection() async {
//     final db = await database;
//     final result = await db.query('selection', limit: 1);
//     if (result.isNotEmpty) return result.first;
//     return null;
//   }

//   Future<void> clearSelection() async {
//     final db = await database;
//     await db.delete('selection');
//   }
// }
