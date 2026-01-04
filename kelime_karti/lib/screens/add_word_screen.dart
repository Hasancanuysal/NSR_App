import 'package:flutter/material.dart';
import '../models/word_model.dart';
import '../services/storage_service.dart';

class AddWordScreen extends StatefulWidget {
  const AddWordScreen({super.key});

  @override
  State<AddWordScreen> createState() => _AddWordScreenState();
}

class _AddWordScreenState extends State<AddWordScreen> {
  final TextEditingController _englishController = TextEditingController();
  // 3 AYRI TÜRKÇE KUTUSU
  final TextEditingController _trController1 = TextEditingController();
  final TextEditingController _trController2 = TextEditingController();
  final TextEditingController _trController3 = TextEditingController();
  final TextEditingController _sentenceController = TextEditingController();

  void _saveWord() {
    if (_englishController.text.trim().isEmpty ||
        _trController1.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text("En azından İngilizce ve 1. Türkçe anlamı girmelisin."),
          backgroundColor: Colors.red));
      return;
    }

    // Dolu olan Türkçe kutularını al ve birleştir
    List<String> meanings = [];
    if (_trController1.text.isNotEmpty)
      meanings.add(_trController1.text.trim());
    if (_trController2.text.isNotEmpty)
      meanings.add(_trController2.text.trim());
    if (_trController3.text.isNotEmpty)
      meanings.add(_trController3.text.trim());

    String finalTurkish =
        meanings.join(", "); // "Elma, Amasya Elması" gibi kaydeder

    Word newWord = Word(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      english: _englishController.text.trim(),
      turkish: finalTurkish,
      exampleSentence: _sentenceController.text.trim().isEmpty
          ? null
          : _sentenceController.text.trim(),
      isLearned: false,
    );

    setState(() {
      globalWordList.add(newWord);
    });
    StorageService.saveWords(globalWordList);

    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text("Eklendi!"), backgroundColor: Colors.green));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(title: const Text("Yeni Kelime Ekle")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildInput(_englishController, "İngilizce Kelime", Icons.language),
            const SizedBox(height: 15),
            const Text("Türkçe Anlamlar:",
                style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 5),
            _buildInput(_trController1, "1. Anlam (Zorunlu)", Icons.looks_one),
            const SizedBox(height: 8),
            _buildInput(
                _trController2, "2. Anlam (İsteğe Bağlı)", Icons.looks_two),
            const SizedBox(height: 8),
            _buildInput(
                _trController3, "3. Anlam (İsteğe Bağlı)", Icons.looks_3),
            const SizedBox(height: 20),
            _buildInput(_sentenceController, "Örnek Cümle", Icons.short_text,
                maxLines: 2),
            const SizedBox(height: 30),
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _saveWord,
                icon: const Icon(Icons.save),
                label: const Text("KAYDET"),
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.greenAccent,
                    foregroundColor: Colors.black),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInput(
      TextEditingController controller, String hint, IconData icon,
      {int maxLines = 1}) {
    return Container(
      decoration: BoxDecoration(
          color: const Color(0xFF1E1E1E),
          borderRadius: BorderRadius.circular(15)),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: hint,
          labelStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
          prefixIcon: Icon(icon, color: Colors.blueAccent),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
        ),
      ),
    );
  }
}
