import 'dart:convert';
import 'package:http/http.dart' as http;

class DictionaryMeaning {
  final String partOfSpeech; // s., zf., i. gibi
  final String englishDef; // İngilizce tanım
  final String? example; // Örnek cümle

  DictionaryMeaning({
    required this.partOfSpeech,
    required this.englishDef,
    this.example,
  });
}

class DictionaryService {
  static Future<List<DictionaryMeaning>> fetchDetailedMeanings(
      String word) async {
    final url =
        Uri.parse('https://api.dictionaryapi.dev/api/v2/entries/en/$word');

    try {
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        List<DictionaryMeaning> results = [];

        if (data is List && data.isNotEmpty) {
          // Kelimenin farklı türleri (noun, verb...) arasında dön
          for (var entry in data) {
            if (entry['meanings'] != null) {
              for (var meaning in entry['meanings']) {
                String pos = _mapPartOfSpeech(meaning['partOfSpeech']);

                // O türdeki tanımları al
                for (var def in meaning['definitions']) {
                  results.add(DictionaryMeaning(
                    partOfSpeech: pos,
                    englishDef: def['definition'],
                    example: def['example'],
                  ));
                }
              }
            }
          }
        }
        return results;
      }
      return [];
    } catch (e) {
      print("Sözlük Hatası: $e");
      return [];
    }
  }

  // Tureng tarzı kısaltmalar
  static String _mapPartOfSpeech(String? pos) {
    switch (pos) {
      case 'noun':
        return 'i.';
      case 'verb':
        return 'f.';
      case 'adjective':
        return 's.';
      case 'adverb':
        return 'zf.';
      case 'preposition':
        return 'ed.';
      case 'pronoun':
        return 'zm.';
      case 'conjunction':
        return 'bağ.';
      default:
        return pos ?? '';
    }
  }

  // Eski metot uyumluluk için (gerekirse diye bırakıyorum)
  static Future<Map<String, dynamic>> fetchWordData(String word) async {
    final list = await fetchDetailedMeanings(word);
    if (list.isNotEmpty) {
      // İlk bulduğunu döndür (ses dosyası mantığı için gerekebilir)
      // Ses dosyası URL'si API yapısında ayrı yerde, onu burada basitleştirdik.
      // Hızlı çözüm için burayı boş dönüyoruz, detaylı listeden çekeceğiz.
      return {};
    }
    return {};
  }

  // Ses dosyası için basit metot (WordListScreen kullanıyor)
  static Future<Map<String, String?>> fetchAudioAndPhonetic(String word) async {
    final url =
        Uri.parse('https://api.dictionaryapi.dev/api/v2/entries/en/$word');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data is List && data.isNotEmpty) {
          String? audio;
          String? phonetic = data[0]['phonetic'];

          // Ses dosyasını bul
          var phonetics = data[0]['phonetics'];
          if (phonetics != null) {
            for (var p in phonetics) {
              if (p['audio'] != null && p['audio'].toString().isNotEmpty) {
                audio = p['audio'];
                break;
              }
            }
          }
          return {'audio': audio, 'phonetic': phonetic};
        }
      }
    } catch (e) {}
    return {'audio': null, 'phonetic': null};
  }
}
