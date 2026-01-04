import 'package:flutter/material.dart';
import 'package:translator/translator.dart';
import 'package:audioplayers/audioplayers.dart';
import '../models/word_model.dart';
import '../services/dictionary_service.dart';
import '../services/storage_service.dart';

class DictionaryScreen extends StatefulWidget {
  const DictionaryScreen({super.key});

  @override
  State<DictionaryScreen> createState() => _DictionaryScreenState();
}

class _DictionaryScreenState extends State<DictionaryScreen> {
  final TextEditingController _searchController = TextEditingController();
  final GoogleTranslator translator = GoogleTranslator();
  final AudioPlayer audioPlayer = AudioPlayer();

  List<DictionaryMeaning> meaningsList = [];
  String searchedWord = ""; // Ekranda görünen İngilizce kelime
  String? audioUrl;
  String? pronunciation;

  bool isLoading = false;
  String? errorMessage;

  // --- GÜNCELLENEN ARAMA FONKSİYONU (TR -> EN DESTEĞİ) ---
  Future<void> _searchWord() async {
    String query = _searchController.text.trim();
    if (query.isEmpty) return;

    FocusScope.of(context).unfocus();

    setState(() {
      isLoading = true;
      errorMessage = null;
      meaningsList = [];
    });

    try {
      // 1. ADIM: Yazılanı önce İngilizceye çevir (Türkçe yazıldıysa diye)
      // Örn: "Elma" yazdıysan "Apple" olur. "Apple" yazdıysan "Apple" kalır.
      var translation = await translator.translate(query, to: 'en');
      String termToSearch =
          translation.text; // Artık elimizde kesin İngilizce var

      // 2. ADIM: API'den o İngilizce kelimenin detaylarını çek
      final results =
          await DictionaryService.fetchDetailedMeanings(termToSearch);
      final audioData =
          await DictionaryService.fetchAudioAndPhonetic(termToSearch);

      if (results.isEmpty) {
        setState(() {
          errorMessage = "Kelime bulunamadı.";
          isLoading = false;
        });
        return;
      }

      setState(() {
        meaningsList = results;
        searchedWord = termToSearch; // Ekrana İngilizcesini yaz (örn: Apple)
        audioUrl = audioData['audio'];
        pronunciation = audioData['phonetic'];
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        isLoading = false;
        errorMessage = "Bağlantı hatası.";
      });
    }
  }

  // İLK 4 ANLAMI KAYDETME (AYNI KALDI)
  Future<void> _addTop4Meanings() async {
    if (meaningsList.isEmpty) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text("İlk 4 anlam çevriliyor ve kaydediliyor..."),
          duration: Duration(seconds: 1)),
    );

    int count = meaningsList.length > 4 ? 4 : meaningsList.length;
    List<String> translatedMeanings = [];
    String? exampleSentence;

    for (int i = 0; i < count; i++) {
      var translation =
          await translator.translate(meaningsList[i].englishDef, to: 'tr');
      translatedMeanings.add(translation.text);

      if (exampleSentence == null && meaningsList[i].example != null) {
        exampleSentence = meaningsList[i].example;
      }
    }

    String finalTurkish = translatedMeanings.join(", ");

    Word newWord = Word(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      english: searchedWord,
      turkish: finalTurkish,
      pronunciation: pronunciation,
      audioUrl: audioUrl,
      exampleSentence: exampleSentence,
      isLearned: false,
    );

    bool exists = globalWordList
        .any((w) => w.english.toLowerCase() == searchedWord.toLowerCase());

    if (exists) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Bu kelime zaten listende var!")));
    } else {
      setState(() {
        globalWordList.add(newWord);
      });
      StorageService.saveWords(globalWordList);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text("$count anlam başarıyla eklendi! ✅"),
          backgroundColor: Colors.green));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Tureng Tarzı Sözlük"),
        backgroundColor: const Color(0xFFA80000),
      ),
      backgroundColor: Colors.white,
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            color: const Color(0xFFA80000),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(5),
              ),
              child: TextField(
                controller: _searchController,
                style: const TextStyle(color: Colors.black),
                decoration: InputDecoration(
                  hintText:
                      "Kelime ara (Tr veya Eng)...", // İpucunu güncelledim
                  border: InputBorder.none,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.search, color: Color(0xFFA80000)),
                    onPressed: _searchWord,
                  ),
                ),
                onSubmitted: (_) => _searchWord(),
              ),
            ),
          ),
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : errorMessage != null
                    ? Center(
                        child: Text(errorMessage!,
                            style: const TextStyle(color: Colors.red)))
                    : meaningsList.isEmpty
                        ? const Center(
                            child: Text("Arama yapın",
                                style: TextStyle(color: Colors.grey)))
                        : ListView.separated(
                            padding: const EdgeInsets.all(0),
                            itemCount: meaningsList.length + 1,
                            separatorBuilder: (ctx, i) =>
                                const Divider(height: 1, color: Colors.grey),
                            itemBuilder: (context, index) {
                              if (index == 0) {
                                return Container(
                                  padding: const EdgeInsets.all(15),
                                  color: const Color(0xFFF5F5F5),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            searchedWord,
                                            style: const TextStyle(
                                                fontSize: 24,
                                                fontWeight: FontWeight.bold,
                                                color: Color(0xFFA80000)),
                                          ),
                                          if (pronunciation != null)
                                            Text(pronunciation!,
                                                style: const TextStyle(
                                                    color: Colors.grey)),
                                        ],
                                      ),
                                      Row(
                                        children: [
                                          if (audioUrl != null)
                                            IconButton(
                                              icon: const CircleAvatar(
                                                backgroundColor:
                                                    Color(0xFFA80000),
                                                child: Icon(Icons.volume_up,
                                                    color: Colors.white),
                                              ),
                                              onPressed: () => audioPlayer
                                                  .play(UrlSource(audioUrl!)),
                                            ),
                                          const SizedBox(width: 10),
                                          ElevatedButton.icon(
                                            onPressed: _addTop4Meanings,
                                            icon:
                                                const Icon(Icons.add, size: 18),
                                            label: const Text("EKLE"),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.black87,
                                              foregroundColor: Colors.white,
                                            ),
                                          )
                                        ],
                                      )
                                    ],
                                  ),
                                );
                              }

                              final item = meaningsList[index - 1];

                              return FutureBuilder<Translation>(
                                  future: translator.translate(item.englishDef,
                                      to: 'tr'),
                                  builder: (context, snapshot) {
                                    String turkishMeaning = snapshot.hasData
                                        ? snapshot.data!.text
                                        : "Çeviriliyor...";

                                    return Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 15, vertical: 12),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          SizedBox(
                                            width: 40,
                                            child: Text(
                                              item.partOfSpeech,
                                              style: const TextStyle(
                                                  color: Color(0xFFA80000),
                                                  fontWeight: FontWeight.bold,
                                                  fontStyle: FontStyle.italic),
                                            ),
                                          ),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  turkishMeaning,
                                                  style: const TextStyle(
                                                      fontSize: 16,
                                                      fontWeight:
                                                          FontWeight.w500),
                                                ),
                                                Text(
                                                  item.englishDef,
                                                  style: TextStyle(
                                                      fontSize: 12,
                                                      color: Colors.grey[600]),
                                                ),
                                                if (item.example != null)
                                                  Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                            top: 4.0),
                                                    child: Text(
                                                      "\"${item.example}\"",
                                                      style: const TextStyle(
                                                          color:
                                                              Colors.blueGrey,
                                                          fontStyle:
                                                              FontStyle.italic),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  });
                            },
                          ),
          ),
        ],
      ),
    );
  }
}
