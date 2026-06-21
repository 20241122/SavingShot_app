
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'expense.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('saving_shot.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE expenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        price INTEGER NOT NULL,
        category TEXT NOT NULL,
        emotion TEXT NOT NULL,
        imagePath TEXT,
        memo TEXT NOT NULL,
        date TEXT NOT NULL
      )
    ''');
  }

  Future<int> insertExpense(Expense expense) async {
    final db = await instance.database;
    return await db.insert('expenses', expense.toMap());
  }

  Future<List<Expense>> getAllExpenses() async {
    final db = await instance.database;
    final result = await db.query('expenses', orderBy: 'date DESC');
    return result.map((json) => Expense.fromMap(json)).toList();
  }

  Future<List<Expense>> getExpensesByDate(String date) async {
    final db = await instance.database;
    final result = await db.query(
      'expenses',
      where: 'date = ?',
      whereArgs: [date],
    );
    return result.map((json) => Expense.fromMap(json)).toList();
  }

  Future<int> updateExpense(Expense expense) async {
    final db = await instance.database;
    return db.update(
      'expenses',
      expense.toMap(),
      where: 'id = ?',
      whereArgs: [expense.id],
    );
  }

  Future<int> deleteExpense(int id) async {
    final db = await instance.database;
    return await db.delete(
      'expenses',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> clearAllExpenses() async {
    final db = await instance.database;
    await db.delete('expenses');
  }

  Future<List<String>> getCategories() async {
    final db = await instance.database;
    await db.execute('CREATE TABLE IF NOT EXISTS categories (name TEXT PRIMARY KEY)');

    // rowid(입력된 순서) 기준으로 오름차순 정렬해서 가져오기
    final List<Map<String, dynamic>> maps = await db.query('categories', orderBy: 'rowid ASC');

    if (maps.isEmpty) {
      final defaultCats = ['식비', '교통비', '쇼핑', '문화생활', '기타'];
      for (var cat in defaultCats) {
        await db.insert('categories', {'name': cat}, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
      return defaultCats;
    }

    return List.generate(maps.length, (i) => maps[i]['name'] as String);
  }

  Future<void> insertCategory(String name) async {
    final db = await instance.database;
    await db.execute('CREATE TABLE IF NOT EXISTS categories (name TEXT PRIMARY KEY)');
    await db.insert('categories', {'name': name}, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<void> deleteCategory(String name) async {
    final db = await instance.database;
    await db.delete('categories', where: 'name = ?', whereArgs: [name]);
  }

  Future<bool> isCategoryUsed(String category) async {
    final db = await instance.database;
    final result = await db.query(
      'expenses',
      where: 'category = ?',
      whereArgs: [category],
      limit: 1,
    );
    return result.isNotEmpty;
  }

  Future<void> updateExpensesCategory(String oldCategory, String newCategory) async {
    final db = await instance.database;
    await db.update(
      'expenses',
      {'category': newCategory},
      where: 'category = ?',
      whereArgs: [oldCategory],
    );
  }

  // 카테고리 순서를 새롭게 저장
  Future<void> updateCategoryOrder(List<String> orderedCategories) async {
    final db = await instance.database;
    await db.execute('CREATE TABLE IF NOT EXISTS categories (name TEXT PRIMARY KEY)');

    // 기존 카테고리를 싹 지우고 변경된 순서대로 다시 집어넣음
    await db.transaction((txn) async {
      await txn.delete('categories');
      for (String cat in orderedCategories) {
        await txn.insert('categories', {'name': cat});
      }
    });
  }
}