import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/word_model.dart'; // Model dosyasını tanıması şart

class StorageService {
  // Telefon hafızasındaki anahtar kelime
  static const String _keyWords = 'saved_words';

  // 1. Kelimeleri Kaydet
  static Future<void> saveWords(List<Word> words) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Listeyi JSON metnine çevir
      final String data = json.encode(words.map((w) => w.toJson()).toList());
      // Telefona kaydet
      await prefs.setString(_keyWords, data);
      print("💾 Hafızaya kaydedildi: ${words.length} kelime.");
    } catch (e) {
      print("Kayıt hatası: $e");
    }
  }

  // 2. Kelimeleri Yükle
  static Future<List<Word>> loadWords() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? data = prefs.getString(_keyWords);

      if (data == null) return []; // Hiç kayıt yoksa boş liste dön

      final List<dynamic> jsonList = json.decode(data);
      return jsonList.map((json) => Word.fromJson(json)).toList();
    } catch (e) {
      print("Yükleme hatası: $e");
      return [];
    }
  }
}
