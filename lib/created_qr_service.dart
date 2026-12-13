import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class CreatedQrItem {
  final String id;
  final String title;
  final String content;
  final String type; // 'url', 'text', 'image'
  final int foregroundColor;
  final int backgroundColor;
  final DateTime createdAt;

  CreatedQrItem({
    required this.id,
    required this.title,
    required this.content,
    required this.type,
    required this.foregroundColor,
    required this.backgroundColor,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'content': content,
        'type': type,
        'foregroundColor': foregroundColor,
        'backgroundColor': backgroundColor,
        'createdAt': createdAt.toIso8601String(),
      };

  factory CreatedQrItem.fromJson(Map<String, dynamic> json) => CreatedQrItem(
        id: json['id'] ?? '',
        title: json['title'] ?? 'QR Code',
        content: json['content'] ?? '',
        type: json['type'] ?? 'text',
        foregroundColor: json['foregroundColor'] ?? 0xFF000000,
        backgroundColor: json['backgroundColor'] ?? 0xFFFFFFFF,
        createdAt: json['createdAt'] != null
            ? DateTime.parse(json['createdAt'])
            : DateTime.now(),
      );
}

class CreatedQrService {
  static const String _key = 'created_qr_history';

  static Future<List<CreatedQrItem>> getHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final String? jsonString = prefs.getString(_key);
    if (jsonString == null || jsonString.isEmpty) return [];

    try {
      final List<dynamic> jsonList = jsonDecode(jsonString);
      return jsonList.map((e) => CreatedQrItem.fromJson(e)).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveItem(CreatedQrItem item) async {
    final prefs = await SharedPreferences.getInstance();
    final List<CreatedQrItem> history = await getHistory();

    // Remove duplicates with same content and type
    history.removeWhere((e) => e.content == item.content && e.type == item.type);
    history.insert(0, item);

    final String jsonString = jsonEncode(history.map((e) => e.toJson()).toList());
    await prefs.setString(_key, jsonString);
  }

  static Future<void> deleteItem(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final List<CreatedQrItem> history = await getHistory();

    history.removeWhere((e) => e.id == id);

    final String jsonString = jsonEncode(history.map((e) => e.toJson()).toList());
    await prefs.setString(_key, jsonString);
  }

  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
