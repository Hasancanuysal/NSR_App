import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:excel/excel.dart';
import '../models/word_model.dart';
import '../services/storage_service.dart';
import '../services/dictionary_service.dart'; // Veri çekmek için gerekli

class AllWordsScreen extends StatefulWidget {
  const AllWordsScreen({super.key});

  @override
  State<AllWordsScreen> createState() => _AllWordsScreenState();
}

class _AllWordsScreenState extends State<AllWordsScreen> {
  bool isLoading = false;
  String loadingMessage = "";

  // --- EXCEL (.xlsx) YÜKLEME VE VERİ İNDİRME ---
  Future<void> _importExcel() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
      );

      if (result != null) {
        setState(() {
          isLoading = true;
          loadingMessage = "Dosya analiz ediliyor...";
        });

        var fileBytes = File(result.files.single.path!).readAsBytesSync();
        var excel = Excel.decodeBytes(fileBytes);

        int addedCount = 0;
        int totalRows = 0;

        // Toplam satır sayısını bul
        if (excel.tables.isNotEmpty) {
          totalRows = excel.tables[excel.tables.keys.first]?.rows.length ?? 0;
        }

        if (excel.tables.isNotEmpty) {
          var table = excel.tables[excel.tables.keys.first];

          if (table != null) {
            int currentRow = 0;

            for (var row in table.rows) {
              currentRow++;
              if (row.isEmpty) continue;

              // A Sütunu -> İngilizce
              String en = "";
              if (row.length > 0 && row[0] != null && row[0]!.value != null) {
                en = row[0]!.value.toString().trim();
              }

              if (en.isEmpty) continue;

              // Kullanıcıya bilgi ver
              setState(() {
                loadingMessage =
                    "$en indiriliyor...\n($currentRow / $totalRows)";
              });

              // --- İNTERNETTEN VERİ ÇEKME (SES ve OKUNUŞ) ---
              String? audioUrl;
              String? pronunciation;

              try {
                // Az önce yazdığımız gelişmiş fonksiyonu kullanıyoruz
                final apiData =
                    await DictionaryService.fetchAudioAndPhonetic(en);
                audioUrl = apiData['audio'];
                pronunciation = apiData['phonetic'];
              } catch (e) {
                print("$en için veri bulunamadı: $e");
              }
              // ------------------------------------------------

              // B-I Sütunları -> Türkçe Anlamlar
              List<String> meanings = [];
              for (int i = 1; i <= 8; i++) {
                if (row.length > i && row[i] != null && row[i]!.value != null) {
                  String val = row[i]!.value.toString().trim();
                  if (val.isNotEmpty) meanings.add(val);
                }
              }
              String finalTr = meanings.join(", ");

              // J Sütunu -> Cümle
              String? sentence;
              if (row.length > 9 && row[9] != null && row[9]!.value != null) {
                sentence = row[9]!.value.toString().trim();
                if (sentence == "null" || sentence!.isEmpty) sentence = null;
              }

              if (en.isNotEmpty && finalTr.isNotEmpty) {
                globalWordList.add(Word(
                  id: DateTime.now().millisecondsSinceEpoch.toString() + en,
                  english: en,
                  turkish: finalTr,
                  exampleSentence: sentence,
                  audioUrl: audioUrl, // İndirdiğimiz ses
                  pronunciation: pronunciation, // İndirdiğimiz okunuş
                  isLearned: false,
                ));
                addedCount++;
              }

              // API'yi yormamak için minik bekleme
              await Future.delayed(const Duration(milliseconds: 50));
            }
          }
        }

        StorageService.saveWords(globalWordList);

        setState(() {
          isLoading = false;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text(
                    "$addedCount kelime sesleri ve okunuşlarıyla yüklendi! ✅"),
                backgroundColor: Colors.green),
          );
        }
      }
    } catch (e) {
      print("Excel Hatası: $e");
      setState(() => isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Hata: $e"), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _deleteWord(int index) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF2C2C2C),
        title:
            const Text("Silinsin mi?", style: TextStyle(color: Colors.white)),
        content: Text("'${globalWordList[index].english}' silinecek.",
            style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("İptal", style: TextStyle(color: Colors.grey))),
          TextButton(
              onPressed: () {
                setState(() {
                  globalWordList.removeAt(index);
                });
                StorageService.saveWords(globalWordList);
                Navigator.pop(ctx);
              },
              child: const Text("SİL", style: TextStyle(color: Colors.red))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          backgroundColor: const Color(0xFF121212),
          appBar: AppBar(
            title: Text("Kelimelerim (${globalWordList.length})"),
            actions: [
              IconButton(
                onPressed: isLoading ? null : _importExcel,
                icon: Icon(Icons.upload_file,
                    color: isLoading ? Colors.grey : Colors.greenAccent),
                tooltip: "Excel (.xlsx) Yükle",
              ),
            ],
          ),
          body: globalWordList.isEmpty
              ? const Center(
                  child: Text("Listen boş.\nExcel (.xlsx) yükleyebilirsin.",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white54)))
              : ListView.separated(
                  padding: const EdgeInsets.all(10),
                  itemCount: globalWordList.length,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 1, color: Colors.white10),
                  itemBuilder: (context, index) {
                    final word = globalWordList[index];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.indigoAccent.withOpacity(0.2),
                        child: Text("${index + 1}",
                            style: const TextStyle(color: Colors.indigoAccent)),
                      ),
                      title: Text(word.english,
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold)),
                      subtitle: Text(word.turkish,
                          style: TextStyle(color: Colors.grey.shade400)),
                      trailing: IconButton(
                          icon:
                              const Icon(Icons.delete, color: Colors.redAccent),
                          onPressed: () => _deleteWord(index)),
                    );
                  },
                ),
        ),

        // YÜKLEME EKRANI
        if (isLoading)
          Container(
            color: Colors.black.withOpacity(0.8),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(color: Colors.greenAccent),
                  const SizedBox(height: 20),
                  Text(
                    loadingMessage,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
