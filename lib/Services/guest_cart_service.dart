import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class GuestCartService {
  GuestCartService._();

  static const String _cartKey = 'guest_cart_items';
  static const String _guestSessionKey = 'guest_cart_session_id';

  static Future<String> getOrCreateGuestSessionId() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(_guestSessionKey);
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }

    final created = 'guest_${DateTime.now().millisecondsSinceEpoch}';
    await prefs.setString(_guestSessionKey, created);
    return created;
  }

  static Future<List<Map<String, dynamic>>> getItems() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cartKey);
    if (raw == null || raw.isEmpty) {
      return [];
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return [];
      }
      return decoded
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveItems(List<Map<String, dynamic>> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cartKey, jsonEncode(items));
  }

  static Future<int> getItemCount() async {
    final items = await getItems();
    return items.fold<int>(
      0,
      (sum, item) => sum + _readQuantity(item),
    );
  }

  static Future<bool> addToCart(
    Map<String, dynamic> item, {
    int quantity = 1,
  }) async {
    final items = await getItems();
    final itemId = (item['id'] ?? DateTime.now().millisecondsSinceEpoch)
        .toString();
    final index = items.indexWhere((entry) => '${entry['id']}' == itemId);

    if (index >= 0) {
      final updated = Map<String, dynamic>.from(items[index]);
      updated['quantity'] = _readQuantity(updated) + quantity;
      updated['updatedAt'] = DateTime.now().toIso8601String();
      items[index] = updated;
    } else {
      items.add({
        ...item,
        'id': itemId,
        'quantity': quantity,
        'addedAt': DateTime.now().toIso8601String(),
        'updatedAt': DateTime.now().toIso8601String(),
      });
    }

    await saveItems(items);
    await getOrCreateGuestSessionId();
    return true;
  }

  static Future<bool> updateQuantity(String itemId, int quantity) async {
    final items = await getItems();
    final index = items.indexWhere((entry) => '${entry['id']}' == itemId);
    if (index < 0) {
      return false;
    }

    if (quantity <= 0) {
      items.removeAt(index);
    } else {
      final updated = Map<String, dynamic>.from(items[index]);
      updated['quantity'] = quantity;
      updated['updatedAt'] = DateTime.now().toIso8601String();
      items[index] = updated;
    }

    await saveItems(items);
    return true;
  }

  static Future<bool> removeItem(String itemId) async {
    final items = await getItems();
    items.removeWhere((entry) => '${entry['id']}' == itemId);
    await saveItems(items);
    return true;
  }

  static Future<bool> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cartKey);
    return true;
  }

  static int _readQuantity(Map<String, dynamic> item) {
    final raw = item['quantity'];
    if (raw is num) {
      return raw.toInt();
    }
    return int.tryParse('${raw ?? 1}') ?? 1;
  }
}
