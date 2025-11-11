import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';
import 'package:grocer_ai/database/tables/user_table.dart';
import 'package:grocer_ai/utils/debug.dart';

import '../../services/ai_expanse_service.dart';
import '../tables/app_notification_model.dart';
import '../tables/grocery_item_table.dart';
import '../tables/wishlist_model.dart';

class DataBaseHelper {
  static final DataBaseHelper instance = DataBaseHelper._internal();

  factory DataBaseHelper() => instance;

  DataBaseHelper._internal();

  static Database? _db;
  static const _dbName = "GrocerAI.db";
  static const _dbVersion = 1;

  // Table names
  static const userTable = "UserTable";

  // Column names
  static const uId = "uId";
  static const email = "email";

  // ─────────────────────────────────────────────────────
  // DB Access
  // ─────────────────────────────────────────────────────

  Future<Database> get db async {
    if (_db != null) return _db!;
    _db = await _init();
    return _db!;
  }

  Future<Database> _init() async {
    final dbPath = await getDatabasesPath();
    final dbFilePath = path.join(dbPath, _dbName);

    return await openDatabase(
      dbFilePath,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $userTable (
        $uId INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT,
        email TEXT,
        fcmToken TEXT,
        gender TEXT,
        profileImage TEXT,
        phoneNumber TEXT,
        income TEXT
      )
    ''');
    await db.execute('''
    CREATE TABLE WishlistTable (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      cost TEXT NOT NULL,
      isFulfilled INTEGER NOT NULL DEFAULT 0,
      fulfilledDate TEXT,
      monthKey TEXT
    )
  ''');

    await db.execute('''
  CREATE TABLE GroceryTable (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL,
    quantity TEXT NOT NULL,
    cost TEXT NOT NULL,
    category TEXT NOT NULL,
    isPurchased INTEGER NOT NULL DEFAULT 0,
    isPredicted INTEGER NOT NULL DEFAULT 0,
    isSynced INTEGER NOT NULL DEFAULT 0,
    monthKey TEXT NOT NULL
  )
''');

    Debug.printLog("📦 UserTable & WishlistTable created.");

    // Add this new table
    await db.execute('''
    CREATE TABLE PendingMonthlyListsTable (
      monthKey TEXT PRIMARY KEY,
      generatedAt TEXT NOT NULL,
      isConfirmed INTEGER NOT NULL DEFAULT 0
    )
  ''');

    await db.execute('''
    CREATE TABLE PendingMonthlyItemsTable (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      monthKey TEXT NOT NULL,
      name TEXT NOT NULL,
      quantity TEXT NOT NULL,
      cost TEXT NOT NULL,
      category TEXT NOT NULL,
      isChecked INTEGER NOT NULL DEFAULT 1,
      FOREIGN KEY (monthKey) REFERENCES PendingMonthlyListsTable(monthKey)
    )
  ''');

    //Notifications tables
    await db.execute('''
  CREATE TABLE IF NOT EXISTS NotificationsTable(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    title TEXT,
    message TEXT,
    type TEXT,
    monthKey TEXT,
    isRead INTEGER DEFAULT 0,
    createdAt TEXT
  )
''');

    await db.execute('''
  CREATE TABLE IF NOT EXISTS ListGenerationStatusTable(
    monthKey TEXT PRIMARY KEY,
    isGenerated INTEGER DEFAULT 0,
    isConfirmed INTEGER DEFAULT 0,
    generatedAt TEXT,
    confirmedAt TEXT
  )
''');

    Debug.printLog("📦 All tables created including PendingMonthlyLists");
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Handle schema upgrades here
    if (oldVersion < 2) {
      // db.execute("ALTER TABLE ...");
    }
  }

  // ─────────────────────────────────────────────────────
  // User Methods
  // ─────────────────────────────────────────────────────

  Future<int> insertUser(UserTable userData) async {
    final dbClient = await db;
    final result = await dbClient.insert(userTable, userData.toJson());
    Debug.printLog("📤 insertUser: $result");
    return result;
  }

  Future<int> updateUser(UserTable userData) async {
    final dbClient = await db;
    final result = await dbClient.update(
      userTable,
      userData.toJson(),
      where: '$uId = ?',
      whereArgs: [userData.uId],
    );
    Debug.printLog("🔄 updateUser: $result");
    return result;
  }

  Future<List<UserTable>> getUserData([String? userEmail]) async {
    final dbClient = await db;
    List<UserTable> userList = [];

    Debug.printLog("📥 getUserData by email: $userEmail");

    final maps = await dbClient.query(
      userTable,
      where: '$email = ?',
      whereArgs: [userEmail],
    );

    if (maps.isNotEmpty) {
      userList = maps.map((e) => UserTable.fromJson(e)).toList();
    }

    Debug.printLog("✅ getUserData found: ${userList.length}");
    return userList;
  }

  Future<int?> deleteUser([int? id]) async {
    final dbClient = await db;
    final result = await dbClient.delete(userTable);
    Debug.printLog("🗑️ deleteUser: $result");
    return result;
  }

  // ─────────────────────────────────────────────────────
  // Wishlist Methods
  // ─────────────────────────────────────────────────────

  // Replace your wishlist methods in DataBaseHelper with these fixed versions:

  // ─────────────────────────────────────────────────────
  // Fixed Wishlist Methods
  // ─────────────────────────────────────────────────────

  Future<int> insertWishlist(WishlistModel item) async {
    final dbClient = await db;

    // For new items (id is null), just insert
    if (item.id == null) {
      final itemJson = item.toJson();
      itemJson.remove('id'); // Remove null id from JSON
      return await dbClient.insert("WishlistTable", itemJson);
    }

    // For existing items with valid ID, check if it exists and update
    final existing = await dbClient.query(
      "WishlistTable",
      where: 'id = ?',
      whereArgs: [item.id],
    );

    if (existing.isNotEmpty) {
      // Update existing item
      return await dbClient.update(
        "WishlistTable",
        item.toJson(),
        where: 'id = ?',
        whereArgs: [item.id],
      );
    } else {
      // Insert with specific ID (shouldn't happen normally)
      return await dbClient.insert("WishlistTable", item.toJson());
    }
  }

  Future<List<WishlistModel>> getWishlistItems() async {
    final dbClient = await db;
    final maps = await dbClient.query("WishlistTable");
    return maps.map((e) => WishlistModel.fromJson(e)).toList();
  }

  Future<int> deleteWishlistItem(int id) async {
    final dbClient = await db;
    return await dbClient.delete(
      "WishlistTable",
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> updateWishlistItem(WishlistModel item) async {
    final dbClient = await db;
    return await dbClient.update(
      "WishlistTable",
      item.toJson(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  // ─────────────────────────────────────────────────────
  // Grocery List Methods
  // ─────────────────────────────────────────────────────

  Future<int> insertGroceryItem(GroceryItemModel item) async {
    final dbClient = await db;

    // If item has an ID, try to update first
    if (item.id != null) {
      final existing = await dbClient.query(
        "GroceryTable",
        where: 'id = ?',
        whereArgs: [item.id],
      );

      if (existing.isNotEmpty) {
        return await dbClient.update(
          "GroceryTable",
          item.toJson(),
          where: 'id = ?',
          whereArgs: [item.id],
        );
      }
    }

    // Insert new item (remove id from JSON when inserting)
    final itemJson = item.toJson();
    itemJson.remove('id'); // Remove id for insert
    return await dbClient.insert("GroceryTable", itemJson);
  }

  Future<List<GroceryItemModel>> getGroceryItems({String? monthKey}) async {
    final dbClient = await db;
    final maps = await dbClient.query(
      "GroceryTable",
      where: monthKey != null ? "monthKey = ?" : null,
      whereArgs: monthKey != null ? [monthKey] : null,
    );
    return maps.map((e) => GroceryItemModel.fromJson(e)).toList();
  }

  Future<int> updateGroceryItem(GroceryItemModel item) async {
    final dbClient = await db;
    return await dbClient.update(
      "GroceryTable",
      item.toJson(),
      where: "id = ?",
      whereArgs: [item.id],
    );
  }

  Future<int> deleteGroceryItem(int id) async {
    final dbClient = await db;
    return await dbClient.delete(
      "GroceryTable",
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ─────────────────────────────────────────────────────
  // Pending Monthly Lists Methods
  // ─────────────────────────────────────────────────────

  // Insert pending monthly list
  Future<void> insertPendingMonthlyList(
    String monthKey,
    DateTime generatedAt,
  ) async {
    final dbClient = await db;
    await dbClient.insert("PendingMonthlyListsTable", {
      'monthKey': monthKey,
      'generatedAt': generatedAt.toIso8601String(),
      'isConfirmed': 0,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    Debug.printLog("📤 Inserted pending monthly list: $monthKey");
  }

  // Insert pending monthly items
  Future<void> insertPendingMonthlyItems(
    List<Map<String, dynamic>> items,
  ) async {
    final dbClient = await db;
    final batch = dbClient.batch();

    for (var item in items) {
      batch.insert("PendingMonthlyItemsTable", item);
    }

    await batch.commit();
    Debug.printLog("📤 Inserted ${items.length} pending items");
  }

  // Get pending monthly list with items
  Future<Map<String, dynamic>?> getPendingMonthlyList(String monthKey) async {
    final dbClient = await db;

    // Get list metadata
    final listMaps = await dbClient.query(
      "PendingMonthlyListsTable",
      where: 'monthKey = ?',
      whereArgs: [monthKey],
    );

    if (listMaps.isEmpty) return null;

    // Get items
    final itemMaps = await dbClient.query(
      "PendingMonthlyItemsTable",
      where: 'monthKey = ?',
      whereArgs: [monthKey],
    );

    return {
      'monthKey': listMaps.first['monthKey'],
      'generatedAt': listMaps.first['generatedAt'],
      'isConfirmed': listMaps.first['isConfirmed'],
      'items': itemMaps,
    };
  }

  // Get all pending lists (unconfirmed)
  // Future<List<Map<String, dynamic>>> getAllPendingLists() async {
  //   final dbClient = await db;
  //
  //   final lists = await dbClient.query(
  //     "PendingMonthlyListsTable",
  //     where: 'isConfirmed = ?',
  //     whereArgs: [0],
  //     orderBy: 'generatedAt DESC',
  //   );
  //
  //   return lists;
  // }

  // Update item checked status
  Future<void> updatePendingItemChecked(int itemId, bool isChecked) async {
    final dbClient = await db;
    await dbClient.update(
      "PendingMonthlyItemsTable",
      {'isChecked': isChecked ? 1 : 0},
      where: 'id = ?',
      whereArgs: [itemId],
    );
  }

  // Delete pending list and items
  // Future<void> deletePendingList(String monthKey) async {
  //   final dbClient = await db;
  //   await dbClient.delete(
  //     "PendingMonthlyItemsTable",
  //     where: 'monthKey = ?',
  //     whereArgs: [monthKey],
  //   );
  //   await dbClient.delete(
  //     "PendingMonthlyListsTable",
  //     where: 'monthKey = ?',
  //     whereArgs: [monthKey],
  //   );
  //   Debug.printLog("🗑️ Deleted pending list: $monthKey");
  // }

  // ─────────────────────────────────────────────────────
  // Notification methods
  // ─────────────────────────────────────────────────────

  Future<int> insertNotification(AppNotificationModel notification) async {
    final dbClient = await db;
    final notifJson = notification.toJson();
    notifJson.remove('id');
    return await dbClient.insert("NotificationsTable", notifJson);
  }

  Future<List<AppNotificationModel>> getAllNotifications() async {
    final dbClient = await db;
    final maps = await dbClient.query(
      "NotificationsTable",
      orderBy: "createdAt DESC",
    );
    return maps.map((e) => AppNotificationModel.fromJson(e)).toList();
  }

  Future<List<AppNotificationModel>> getUnreadNotifications() async {
    final dbClient = await db;
    final maps = await dbClient.query(
      "NotificationsTable",
      where: "isRead = ?",
      whereArgs: [0],
      orderBy: "createdAt DESC",
    );
    return maps.map((e) => AppNotificationModel.fromJson(e)).toList();
  }

  Future<int> markNotificationAsRead(int id) async {
    final dbClient = await db;
    return await dbClient.update(
      "NotificationsTable",
      {'isRead': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> markAllNotificationsAsRead() async {
    final dbClient = await db;
    return await dbClient.update("NotificationsTable", {'isRead': 1});
  }

  Future<int> deleteNotification(int id) async {
    final dbClient = await db;
    return await dbClient.delete(
      "NotificationsTable",
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ─────────────────────────────────────────────────────
  // List Generation Status methods
  // ─────────────────────────────────────────────────────

  Future<void> saveListGenerationStatus(ListGenerationStatus status) async {
    final dbClient = await db;
    await dbClient.insert(
      "ListGenerationStatusTable",
      status.toJson(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<ListGenerationStatus?> getListGenerationStatus(String monthKey) async {
    final dbClient = await db;
    final maps = await dbClient.query(
      "ListGenerationStatusTable",
      where: "monthKey = ?",
      whereArgs: [monthKey],
    );

    if (maps.isEmpty) return null;
    return ListGenerationStatus.fromJson(maps.first);
  }

  Future<bool> isListAlreadyGenerated(String monthKey) async {
    final status = await getListGenerationStatus(monthKey);
    return status?.isGenerated ?? false;
  }

  Future<bool> isListConfirmed(String monthKey) async {
    final status = await getListGenerationStatus(monthKey);
    return status?.isConfirmed ?? false;
  }

  // ─────────────────────────────────────────────────────
  // Monthly Expense Prediction Methods
  // ─────────────────────────────────────────────────────

  // ─────────────────────────────────────────────────────
  // Monthly Expense Prediction Methods
  // ─────────────────────────────────────────────────────

  /// Get last N months of spending data for prediction

  /// Get monthly spending history (ordered newest to oldest by default)
  Future<List<Map<String, dynamic>>> getMonthlySpendingHistory(int months) async {
    try {
      final dbClient = await db;

      // Get distinct months with spending
      final monthsData = await dbClient.rawQuery('''
      SELECT 
        monthKey,
        SUM(CAST(cost AS REAL)) as totalSpent
      FROM GroceryTable
      WHERE isPurchased = 1
      GROUP BY monthKey
      ORDER BY monthKey DESC
      LIMIT ?
    ''', [months]);

      final history = monthsData.map((row) => {
        'monthKey': row['monthKey'] as String,
        'totalSpent': (row['totalSpent'] as num?)?.toDouble() ?? 0.0,
      }).toList();

      Debug.printLog("📅 Retrieved $months months of spending history: ${history.length} months found");

      return history;
    } catch (e) {
      Debug.printLog("❌ Error getting spending history: $e");
      return [];
    }
  }

  // Future<List<Map<String, dynamic>>> getMonthlySpendingHistory(int months) async {
  //
  //   final now = DateTime.now();
  //   List<Map<String, dynamic>> history = [];
  //
  //   for (int i = 1; i <= months; i++) {
  //     final targetMonth = DateTime(now.year, now.month - i);
  //     final monthKey = DateFormat('yyyy-MM').format(targetMonth);
  //
  //     // Get all purchased items for that month
  //     final items = await getGroceryItems(monthKey: monthKey);
  //     final purchasedItems = items.where((item) => item.isPurchased == true);
  //
  //     double totalSpent = purchasedItems.fold(0.0, (sum, item) {
  //       return sum + (double.tryParse(item.cost) ?? 0.0);
  //     });
  //
  //     history.add({
  //       'monthKey': monthKey,
  //       'totalSpent': totalSpent,
  //     });
  //   }
  //
  //   Debug.printLog("📊 Retrieved $months months of spending history");
  //   return history;
  // }

  /// Check if user has minimum required months of data
  // ============================================
  // ✅ UPDATED: AI-POWERED EXPENSE PREDICTION
  // ============================================

  /// Check if user has minimum data for AI predictions (3 months)
  Future<bool> hasMinimumSpendingData() async {
    try {
      final dbClient = await db;

      // Get distinct months that have purchased items
      final result = await dbClient.rawQuery('''
      SELECT DISTINCT monthKey 
      FROM GroceryTable 
      WHERE isPurchased = 1
      ORDER BY monthKey DESC
      LIMIT ${AiExpenseService.MIN_MONTHS_REQUIRED}
    ''');

      final hasEnough = result.length >= AiExpenseService.MIN_MONTHS_REQUIRED;

      Debug.printLog(
        "📊 Spending data check: ${result.length} months found (need ${AiExpenseService.MIN_MONTHS_REQUIRED})",
      );

      return hasEnough;
    } catch (e) {
      Debug.printLog("❌ Error checking spending data: $e");
      return false;
    }
  }


  /// ✅ NEW: AI-powered expense prediction using LSTM model
  /// Uses last 3 months of spending to predict next month
  Future<double> predictMonthlyExpense() async {
    try {
      Debug.printLog("🤖 Generating AI expense prediction...");

      // Get last 3 months of spending history
      final spendingHistory = await getMonthlySpendingHistory(3);

      if (spendingHistory.length < 3) {
        Debug.printLog(
          "⚠️ Insufficient data for AI prediction, using fallback",
        );
        return _fallbackPrediction(spendingHistory);
      }

      // Extract spending amounts (oldest to newest for LSTM)
      final amounts = spendingHistory.reversed
          .map((month) => month['totalSpent'] as double)
          .toList();

      Debug.printLog(
        "📊 Spending history: ${amounts.map((e) => 'PKR ${e.toStringAsFixed(0)}').join(', ')}",
      );

      // Use AI service for prediction
      final aiPrediction = await AiExpenseService().predictExpense(amounts);

      if (aiPrediction != null && aiPrediction > 0) {
        Debug.printLog(
          "✅ AI prediction: PKR ${aiPrediction.toStringAsFixed(0)}",
        );
        return aiPrediction;
      } else {
        Debug.printLog("⚠️ AI prediction failed, using fallback");
        return _fallbackPrediction(spendingHistory);
      }
    } catch (e) {
      Debug.printLog("❌ Error in AI prediction: $e");
      // Fallback to simple average if AI fails
      final spendingHistory = await getMonthlySpendingHistory(3);
      return _fallbackPrediction(spendingHistory);
    }
  }

  /// Fallback prediction method (simple average) if AI fails
  Future<double> _fallbackPrediction(List<Map<String, dynamic>> history) async {
    if (history.isEmpty) return 0.0;

    final total = history.fold<double>(
      0.0,
      (sum, month) => sum + (month['totalSpent'] as double),
    );

    final average = total / history.length;
    Debug.printLog(
      "📊 Fallback average prediction: PKR ${average.toStringAsFixed(0)}",
    );
    return average;
  }

  /// Check if a pending list exists for the given month
  Future<bool> hasPendingList(String monthKey) async {
    final data = await getPendingMonthlyList(monthKey);
    return data != null;
  }

  /// Clear generation status when list is confirmed
  /// This allows regeneration if user wants to create a new list

  /// Update generation status to confirmed

  /// Get all pending lists (for debugging)
  Future<List<Map<String, dynamic>>> getAllPendingLists() async {
    final dbClient = await db;
    final result = await dbClient.query("PendingMonthlyListsTable");
    return result;
  }

  /// Get all generation statuses (for debugging)
  Future<List<ListGenerationStatus>> getAllGenerationStatuses() async {
    final dbClient = await db;
    final maps = await dbClient.query("ListGenerationStatusTable");
    return maps.map((e) => ListGenerationStatus.fromJson(e)).toList();
  }

  /// Reset generation status for testing purposes
  /// WARNING: Use only for debugging/testing
  Future<void> resetGenerationStatus(String monthKey) async {
    final dbClient = await db;

    // Delete the generation status
    await dbClient.delete(
      "ListGenerationStatusTable",
      where: "monthKey = ?",
      whereArgs: [monthKey],
    );

    // Delete pending list
    await dbClient.delete(
      "PendingMonthlyListsTable",
      where: "monthKey = ?",
      whereArgs: [monthKey],
    );

    // Delete pending items
    await dbClient.delete(
      "PendingMonthlyItemsTable",
      where: "monthKey = ?",
      whereArgs: [monthKey],
    );

    Debug.printLog("🔄 Reset all data for $monthKey");
  }

  // ─────────────────────────────────────────────────────
  // Enhanced Pending List Methods
  // ─────────────────────────────────────────────────────

  /// Delete pending list and its items
  Future<void> deletePendingList(String monthKey) async {
    final dbClient = await db;

    // Delete from pending lists table
    await dbClient.delete(
      "PendingMonthlyListsTable",
      where: "monthKey = ?",
      whereArgs: [monthKey],
    );

    // Delete all items for this month
    await dbClient.delete(
      "PendingMonthlyItemsTable",
      where: "monthKey = ?",
      whereArgs: [monthKey],
    );

    Debug.printLog("🗑️ Deleted pending list and items for $monthKey");
  }

  /// Check if list can be regenerated
  /// Returns true if:
  /// 1. No pending list exists, OR
  /// 2. Pending list exists but is not confirmed
  Future<bool> canRegenerateList(String monthKey) async {
    // Check if pending list exists
    final hasPending = await hasPendingList(monthKey);

    if (!hasPending) {
      // No pending list, can generate
      return true;
    }

    // Check if confirmed
    final isConfirmed = await isListConfirmed(monthKey);

    // Can regenerate only if not confirmed
    return !isConfirmed;
  }

  // ✅ ADD THIS METHOD to your DatabaseHelper class:

  /// Clear generation status when list is discarded
  /// This allows regeneration if user wants to create a new list
  Future<void> clearGenerationStatus(String monthKey) async {
    final dbClient = await db;
    await dbClient.delete(
      "ListGenerationStatusTable",
      where: "monthKey = ?",
      whereArgs: [monthKey],
    );
    Debug.printLog("🗑️ Cleared generation status for $monthKey");
  }

  /// ✅ UPDATE THIS METHOD (if not already present):
  /// Update generation status to confirmed
  Future<void> markListAsConfirmed(String monthKey) async {
    final dbClient = await db;
    final now = DateTime.now();

    // Update pending monthly list
    await dbClient.update(
      "PendingMonthlyListsTable",
      {'isConfirmed': 1},
      where: 'monthKey = ?',
      whereArgs: [monthKey],
    );

    // ✅ CRITICAL: Also update ListGenerationStatus
    await dbClient.update(
      "ListGenerationStatusTable",
      {'isConfirmed': 1, 'confirmedAt': now.toIso8601String()},
      where: 'monthKey = ?',
      whereArgs: [monthKey],
    );

    Debug.printLog("✅ Marked list as confirmed for $monthKey");
  }

  /// ✅ ADD THIS METHOD (if not already present):
  /// Update ListGenerationStatus when list is confirmed
  Future<void> updateListGenerationConfirmation(String monthKey) async {
    final dbClient = await db;

    // Update the ListGenerationStatus table to mark as confirmed
    await dbClient.update(
      "ListGenerationStatusTable",
      {'isConfirmed': 1, 'confirmedAt': DateTime.now().toIso8601String()},
      where: 'monthKey = ?',
      whereArgs: [monthKey],
    );

    Debug.printLog("✅ Updated ListGenerationStatus for $monthKey as confirmed");
  }

  // ═══════════════════════════════════════════════════════════════════
  // SECTION 3: Add new method for handling wishlist fulfillment
  // (Add this in the Wishlist Methods section, after existing wishlist methods)
  // ═══════════════════════════════════════════════════════════════════

  /// ✅ NEW METHOD: Mark wishlist item as fulfilled and record transaction
  /// This method is called when user checks a wishlist item as fulfilled
  Future<bool> fulfillWishlistItem(WishlistModel item) async {
    try {
      final dbClient = await db;

      // Get current date and month key
      final now = DateTime.now();
      final monthKey = '${now.year}-${now.month.toString().padLeft(2, '0')}';

      // Update wishlist item with fulfillment details
      item.isFulfilled = true;
      item.fulfilledDate = now.toIso8601String();
      item.monthKey = monthKey;

      await dbClient.update(
        'WishlistTable',
        item.toJson(),
        where: 'id = ?',
        whereArgs: [item.id],
      );

      Debug.printLog(
        "✅ Wishlist item fulfilled: ${item.name} for PKR ${item.cost}",
      );
      return true;
    } catch (e) {
      Debug.printLog("❌ Error fulfilling wishlist item: $e");
      return false;
    }
  }

  /// ✅ NEW METHOD: Get total fulfilled wishlist amount for a specific month
  /// Used to calculate expenses in Summary screen
  Future<double> getFulfilledWishlistAmountForMonth(String monthKey) async {
    try {
      final dbClient = await db;
      final result = await dbClient.query(
        'WishlistTable',
        where: 'isFulfilled = ? AND monthKey = ?',
        whereArgs: [1, monthKey],
      );

      double total = 0.0;
      for (var item in result) {
        final cost = double.tryParse(item['cost'].toString()) ?? 0.0;
        total += cost;
      }

      Debug.printLog("📊 Total fulfilled wishlist for $monthKey: PKR $total");
      return total;
    } catch (e) {
      Debug.printLog("❌ Error calculating fulfilled wishlist amount: $e");
      return 0.0;
    }
  }

  /// ✅ NEW METHOD: Get all fulfilled wishlist items for a month
  Future<List<WishlistModel>> getFulfilledWishlistForMonth(
    String monthKey,
  ) async {
    try {
      final dbClient = await db;
      final result = await dbClient.query(
        'WishlistTable',
        where: 'isFulfilled = ? AND monthKey = ?',
        whereArgs: [1, monthKey],
      );

      return result.map((json) => WishlistModel.fromJson(json)).toList();
    } catch (e) {
      Debug.printLog("❌ Error fetching fulfilled wishlist items: $e");
      return [];
    }
  }
}
