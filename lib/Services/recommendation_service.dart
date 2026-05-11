import 'dart:convert';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';

/// Lightweight recommendation engine for Deccan Crown.
///
/// Scoring weights:
///   ordered     → +5 per order (strongest signal)
///   viewed      → +2 per view
///   same-category as past order → +1
///
/// All events are stored in SharedPreferences as JSON maps.
class RecommendationService {
  static const _prefOrders = 'rec_orders';
  static const _prefViewed = 'rec_viewed';
  static const _maxHistory = 50;

  // ── Event recording ─────────────────────────────────────────────────────────

  /// Call when the user places an order containing [itemIds].
  static Future<void> recordOrder(List<String> itemIds) async {
    final prefs = await SharedPreferences.getInstance();
    final counts = _readMap(prefs, _prefOrders);
    for (final id in itemIds) {
      counts[id] = (counts[id] ?? 0) + 1;
    }
    _trimMap(counts);
    await prefs.setString(_prefOrders, jsonEncode(counts));
  }

  /// Call when the user opens an item details sheet.
  static Future<void> recordView(String itemId) async {
    final prefs = await SharedPreferences.getInstance();
    final counts = _readMap(prefs, _prefViewed);
    counts[itemId] = (counts[itemId] ?? 0) + 1;
    _trimMap(counts);
    await prefs.setString(_prefViewed, jsonEncode(counts));
  }

  // ── Scoring ─────────────────────────────────────────────────────────────────

  /// Returns the top-[topN] item IDs sorted by recommendation score.
  ///
  /// [allItemIds] — the full list of item IDs currently available.
  /// [categoryForId] — maps item ID → category name (for cross-category boost).
  static Future<List<String>> topRecommendations({
    required List<String> allItemIds,
    required Map<String, String> categoryForId,
    int topN = 10,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final orders = _readMap(prefs, _prefOrders);
    final views = _readMap(prefs, _prefViewed);

    // Build ordered-category set for cross-category boost
    final orderedCategories = <String>{};
    for (final id in orders.keys) {
      final cat = categoryForId[id];
      if (cat != null) orderedCategories.add(cat);
    }

    final scores = <String, double>{};
    for (final id in allItemIds) {
      double score = 0;
      score += (orders[id] ?? 0) * 5.0;
      score += (views[id] ?? 0) * 2.0;
      final cat = categoryForId[id];
      if (cat != null && orderedCategories.contains(cat)) {
        score += 1.0;
      }
      scores[id] = score;
    }

    // Sort by score descending, then shuffle ties for variety
    final sorted = allItemIds.toList()
      ..sort((a, b) {
        final diff = (scores[b] ?? 0).compareTo(scores[a] ?? 0);
        return diff != 0 ? diff : Random().nextInt(3) - 1;
      });

    return sorted.take(topN).toList();
  }

  /// Returns true if there is any recorded history.
  static Future<bool> hasHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final orders = _readMap(prefs, _prefOrders);
    final views = _readMap(prefs, _prefViewed);
    return orders.isNotEmpty || views.isNotEmpty;
  }

  /// Clears all recorded recommendation data.
  static Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefOrders);
    await prefs.remove(_prefViewed);
  }

  // ── Helpers ─────────────────────────────────────────────────────────────────

  static Map<String, int> _readMap(SharedPreferences prefs, String key) {
    final raw = prefs.getString(key);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
    } catch (_) {
      return {};
    }
  }

  /// Keep only the top [_maxHistory] most-frequent entries to cap storage.
  static void _trimMap(Map<String, int> map) {
    if (map.length <= _maxHistory) return;
    final sorted = map.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    map
      ..clear()
      ..addEntries(sorted.take(_maxHistory));
  }
}
