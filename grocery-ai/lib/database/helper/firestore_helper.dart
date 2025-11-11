import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:grocer_ai/connectivity_manager/connectivity_manager.dart';

import 'package:grocer_ai/main.dart';
import 'package:grocer_ai/routes/app_routes.dart';
import 'package:grocer_ai/utils/constant.dart';
import 'package:grocer_ai/utils/debug.dart';
import 'package:grocer_ai/utils/preference.dart';
import 'package:grocer_ai/utils/utils.dart';

import '../tables/grocery_item_table.dart';
import '../tables/user_table.dart';
import '../tables/wishlist_model.dart';
import 'database_helper.dart';

class FireStoreHelper {
  /// USER TABLE
  String usersTable = "Users";
  String userId = "UserId";
  String userName = "UserName";
  String userEmail = "UserEmail";
  String userToken = "userToken";

  CollectionReference _getDataBaseTable(String tableName) {
    return MyApp.firebaseFirestore.collection(tableName);
  }

  Future onSync() async {
    if (await InternetConnectivity.isInternetConnect(Get.context!)) {
      return _getDataBaseTable(
        usersTable,
      ).doc(Utils.getFirebaseUid()).get().then((value) async {
        if (!value.exists) {
          Debug.printLog("NOT EXIST");
        } else {
          print('Logging/syncing...');
          await syncWishlistData();
          await syncGroceryData();
          //TODO:Sync to firebase
          //await syncPendingListsData();

          Debug.printLog(
            "--------------<><><> ALL DATA SYNC SUCCESSFULLY ON SERVER <><><>--------------",
          );
        }
      });
    }
  }

  addUser(UserTable? user) {
    return _getDataBaseTable(usersTable).doc(Utils.getFirebaseUid()).get().then(
      (value) {
        if (!value.exists) {
          _getDataBaseTable(usersTable)
              .doc(Utils.getFirebaseUid())
              .set(user!.toJson())
              .then((value) {
                Debug.printLog("User Added Success");
              })
              .catchError(
                (error) => Debug.printLog("Failed to add user: $error"),
              );
        } else {
          _getDataBaseTable(usersTable)
              .doc(Utils.getFirebaseUid())
              .update(user!.toJson())
              .then((value) {
                Debug.printLog("Update User Success");
              })
              .catchError(
                (error) => Debug.printLog("Failed to Update user: $error"),
              );
        }
      },
    );
  }

  checkAndSyncExistingUser() {
    return _getDataBaseTable(usersTable).doc(Utils.getFirebaseUid()).get().then(
      (value) async {
        if (value.exists) {
          print('object:1');
          Debug.printLog(
            "checkAndSyncExistingUser",
            UserTable().fromDocumentSnapshot(value).toRawJson(),
          );
          print('object:2');
          await DataBaseHelper.instance.insertUser(
            UserTable().fromDocumentSnapshot(value),
          );
          print('object:3');
          Preference.shared.setIsUserLogin(true);
          print('object:4');
          Preference.shared.setProfileAdded(true);
          print('object:5');
          await FireStoreHelper().onSync();
          print('object:6');

          Get.offAllNamed(
            AppRoutes.dashboard,
            parameters: {Constant.idIsFromLogIn: "true"},
          );
        } else {
          Preference.shared.setIsUserLogin(false);
          Get.toNamed(
            AppRoutes.addOrEditProfile,
            parameters: {Constant.idIsEditProfile: "false"},
          );
        }
      },
    );
  }

  // ─────────────────────────────────────────────────────
  // Wishlist Methods
  // ─────────────────────────────────────────────────────

  /// 🔄 SYNC: Wishlist -> Local sqflite
  Future<void> syncWishlistData() async {
    var data = await _getDataBaseTable(
      usersTable,
    ).doc(Utils.getFirebaseUid()).collection("WishlistTable").get();

    final allData = data.docs.map((doc) => doc.data()).toList();
    for (var element in allData) {
      await DataBaseHelper.instance.insertWishlist(
        WishlistModel.fromJson(element),
      );
    }

    Debug.printLog("✅ Wishlist synced from Firestore");
  }

  /// 🔄 SYNC: Wishlist -> Firestore (Push/update)
  Future<bool?> addOrUpdateWishlistItem(WishlistModel item) async {
    var doc = _getDataBaseTable(usersTable)
        .doc(Utils.getFirebaseUid())
        .collection("WishlistTable")
        .doc(item.id.toString());

    var value = await doc.get();
    if (!value.exists) {
      return await doc.set(item.toJson()).then((value) async {
        Debug.printLog("✅ Wishlist item added");
        return true;
      });
    } else {
      return await doc.update(item.toJson()).then((value) async {
        Debug.printLog("✅ Wishlist item updated");
        return true;
      });
    }
  }

  /// 🗑 Delete Wishlist Item from Firestore
  Future<void> deleteWishlistItem(int id) async {
    final doc = _getDataBaseTable(usersTable)
        .doc(Utils.getFirebaseUid())
        .collection("WishlistTable")
        .doc(id.toString());

    await doc
        .delete()
        .then((_) {
          Debug.printLog(
            "🗑️ Wishlist item with ID $id deleted from Firestore",
          );
        })
        .catchError((error) {
          Debug.printLog("❌ Failed to delete wishlist item: $error");
        });
  }

  // ─────────────────────────────────────────────────────
  // Grocery List Methods
  // ─────────────────────────────────────────────────────

  Future<bool?> addOrUpdateGroceryItem(GroceryItemModel item) async {
    final doc = _getDataBaseTable(usersTable)
        .doc(Utils.getFirebaseUid())
        .collection("GroceryTable")
        .doc(item.id.toString());

    var value = await doc.get();

    item.isSynced = true;

    if (!value.exists) {
      return await doc.set(item.toJson()).then((_) => true);
    } else {
      return await doc.update(item.toJson()).then((_) => true);
    }
  }

  Future<void> syncGroceryData() async {
    var data = await _getDataBaseTable(
      usersTable,
    ).doc(Utils.getFirebaseUid()).collection("GroceryTable").get();

    final allData = data.docs.map((doc) => doc.data()).toList();

    for (var element in allData) {
      await DataBaseHelper.instance.insertGroceryItem(
        GroceryItemModel.fromJson(element),
      );
    }

    Debug.printLog("✅ Grocery synced from Firestore");
  }

  /// 🗑 Delete Grocery Item from Firestore
  Future<void> deleteGroceryItem(int id) async {
    final doc = _getDataBaseTable(
      usersTable,
    ).doc(Utils.getFirebaseUid()).collection("GroceryTable").doc(id.toString());

    await doc
        .delete()
        .then((_) {
          Debug.printLog("🗑️ Grocery item with ID $id deleted from Firestore");
        })
        .catchError((error) {
          Debug.printLog("❌ Failed to delete grocery item: $error");
        });
  }

  // ✅ NEW: Sync pending list confirmation to Firebase
  Future<void> syncPendingListConfirmation(String monthKey) async {
    try {
      await _getDataBaseTable(usersTable)
          .doc(Utils.getFirebaseUid())
          .collection("PendingMonthlyLists")
          .doc(monthKey)
          .update({
            'isConfirmed': true,
            'confirmedAt': DateTime.now().toIso8601String(),
          });
      Debug.printLog("✅ Synced confirmation to Firebase for: $monthKey");
    } catch (e) {
      Debug.printLog("❌ Failed to sync confirmation: $e");
    }
  }

  // ✅ NEW: Add or update pending monthly list in Firebase
  Future<void> addOrUpdatePendingList(
    String monthKey,
    DateTime generatedAt,
    List<Map<String, dynamic>> items,
  ) async {
    try {
      final doc = _getDataBaseTable(usersTable)
          .doc(Utils.getFirebaseUid())
          .collection("PendingMonthlyLists")
          .doc(monthKey);

      await doc.set({
        'monthKey': monthKey,
        'generatedAt': generatedAt.toIso8601String(),
        'isConfirmed': false,
        'items': items,
      });

      Debug.printLog("✅ Synced pending list to Firebase: $monthKey");
    } catch (e) {
      Debug.printLog("❌ Failed to sync pending list: $e");
    }
  }

  // ✅ NEW: Sync pending lists from Firebase to local DB
  Future<void> syncPendingListsData() async {
    try {
      var data = await _getDataBaseTable(
        usersTable,
      ).doc(Utils.getFirebaseUid()).collection("PendingMonthlyLists").get();

      for (var doc in data.docs) {
        final monthKey = doc.data()['monthKey'];
        final generatedAt = DateTime.parse(doc.data()['generatedAt']);
        final isConfirmed = doc.data()['isConfirmed'] ?? false;
        final items = doc.data()['items'] as List<dynamic>;

        // Insert to local DB
        await DataBaseHelper.instance.insertPendingMonthlyList(
          monthKey,
          generatedAt,
        );

        if (items.isNotEmpty) {
          await DataBaseHelper.instance.insertPendingMonthlyItems(
            items.map((item) => Map<String, dynamic>.from(item)).toList(),
          );
        }

        if (isConfirmed) {
          await DataBaseHelper.instance.markListAsConfirmed(monthKey);
        }
      }

      Debug.printLog("✅ Pending lists synced from Firestore");
    } catch (e) {
      Debug.printLog("❌ Failed to sync pending lists: $e");
    }
  }
}
