import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:women_sos/models/history_model.dart';

class HistoryService {
  static const String _key = 'activity_history';

  static Future<void> addHistoryItem({
    required String title,
    required String description,
    required HistoryType type,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<String> historyJsonList = prefs.getStringList(_key) ?? [];

      final newItem = HistoryItem(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: title,
        description: description,
        timestamp: DateTime.now(),
        type: type,
      );

      historyJsonList.insert(0, json.encode(newItem.toMap()));
      
      if (historyJsonList.length > 100) {
        historyJsonList.removeLast();
      }

      await prefs.setStringList(_key, historyJsonList);
    } catch (e) {
      debugPrint("Error adding history item: $e");
    }
  }

  static Future<List<HistoryItem>> getHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<String> historyJsonList = prefs.getStringList(_key) ?? [];

      final List<HistoryItem> items = [];
      for (String itemStr in historyJsonList) {
        try {
          items.add(HistoryItem.fromMap(json.decode(itemStr)));
        } catch (e) {
          debugPrint("Skipping corrupted history item: $e");
        }
      }
      return items;
    } catch (e) {
      debugPrint("Error fetching history: $e");
      return [];
    }
  }

  static Future<void> clearHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    } catch (e) {
      debugPrint("Error clearing history: $e");
    }
  }

  static Future<void> deleteHistoryItem(String id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<String> historyJsonList = prefs.getStringList(_key) ?? [];

      historyJsonList.removeWhere((itemJson) {
        try {
          final item = HistoryItem.fromMap(json.decode(itemJson));
          return item.id == id;
        } catch (_) {
          return true; // remove invalid item
        }
      });

      await prefs.setStringList(_key, historyJsonList);
    } catch (e) {
      debugPrint("Error deleting history item: $e");
    }
  }
}
