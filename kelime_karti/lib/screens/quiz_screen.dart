import 'package:flutter/material.dart';
import 'dart:math';
import '../models/word_model.dart'; // Listeye erişmek için

class QuizScreen extends StatefulWidget {
  final bool isMultipleChoice; // Şıklı mı, Yazılı mı?

  const QuizScreen({super.key, required this.isMultipleChoice});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  // Sınav Değişkenleri
  Word? currentQuestion;
  bool isAnswered = false;
  int score = 0;
  int totalQuestions = 0;
  String? feedbackMessage; // "Doğru!" veya "Yanlış!" yazısı

  // Şıklı Sınav İçin
  List<String> options = [];
  String? selectedOption;

  // Yazılı Sınav İçin
  final TextEditingController _textAnswerController = TextEditingController();
  int writtenMode = 1; // 1: Türkçe -> İngilizce, 2: İngilizce -> Türkçe

  @override
  void initState() {
    super.initState();
    generateQuestion();
  }

  // YENİ SORU OLUŞTUR
  void generateQuestion() {
    if (globalWordList.isEmpty) return;

    // Şıklı test için en az 4 kelime lazım
    if (widget.isMultipleChoice && globalWordList.length < 4) return;

    final random = Random();
    setState(() {
      isAnswered = false;
      feedbackMessage = null;
      selectedOption = null;
      _textAnswerController.clear();

      // Rastgele bir kelime seç
      currentQuestion = globalWordList[random.nextInt(globalWordList.length)];

      // --- EĞER ŞIKLI İSE ŞIKLARI HAZIRLA ---
      if (widget.isMultipleChoice) {
        String correctAnswer = currentQuestion!.turkish.split(',')[0].trim();
        Set<String> distractors = {};

        // 3 tane rastgele YANLIŞ cevap bul
        int safetyCount = 0;
        while (distractors.length < 3 && safetyCount < 50) {
          safetyCount++;
          String randomWord =
              globalWordList[random.nextInt(globalWordList.length)]
                  .turkish
                  .split(',')[0]
                  .trim();

          if (randomWord != correctAnswer) {
            distractors.add(randomWord);
          }
        }

        // Eğer yeterince kelime yoksa "Yanlış 1", "Yanlış 2" diye doldur (Hata vermesin)
        while (distractors.length < 3) {
          distractors.add("Seçenek ${distractors.length + 1}");
        }

        // Doğru cevabı ekle ve karıştır
        options = [correctAnswer, ...distractors];
        options.shuffle();
      }
    });
  }

  // CEVABI KONTROL ET
  void checkAnswer(String answer) {
    if (isAnswered) return;

    // Kullanıcının cevabını temizle
    String cleanAnswer = answer.trim().toLowerCase();

    bool isCorrect = false;
    String correctAnswerText = "";

    if (widget.isMultipleChoice) {
      // Şıklı ise (Türkçe anlamın ilk kısmını baz alıyoruz)
      String correct = currentQuestion!.turkish.split(',')[0].trim();
      isCorrect = (cleanAnswer == correct.toLowerCase());
      correctAnswerText = correct;
    } else {
      if (writtenMode == 1) {
        // Türkçe -> İngilizce (Tek cevap var)
        String correct = currentQuestion!.english.trim();
        isCorrect = (cleanAnswer == correct.toLowerCase());
        correctAnswerText = correct;
      } else {
        // İngilizce -> Türkçe (Virgülle ayrılmış TÜM anlamları kontrol et)
        // Veritabanında: "Elma, Amasya Elması"
        // Kullanıcı: "Elma" -> Doğru
        // Kullanıcı: "Amasya elması" -> Doğru
        List<String> validMeanings = currentQuestion!.turkish.split(',');

        for (var meaning in validMeanings) {
          if (meaning.trim().toLowerCase() == cleanAnswer) {
            isCorrect = true;
            break;
          }
        }
        correctAnswerText =
            currentQuestion!.turkish; // Doğrusunu gösterirken hepsini göster
      }
    }

    setState(() {
      isAnswered = true;
      totalQuestions++;
      selectedOption = answer;

      if (isCorrect) {
        score++;
        feedbackMessage = "✅ DOĞRU!";
      } else {
        feedbackMessage = "❌ YANLIŞ! Doğrusu: $correctAnswerText";
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // KELİME YETERSİZSE UYARI VER
    if (widget.isMultipleChoice && globalWordList.length < 4) {
      return Scaffold(
        appBar: AppBar(title: const Text("Hata")),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(20.0),
            child: Text(
              "Şıklı test için en az 4 kelime eklemelisin.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, color: Colors.white70),
            ),
          ),
        ),
      );
    }

    if (globalWordList.isEmpty) {
      return Scaffold(
          appBar: AppBar(), body: const Center(child: Text("Listen boş!")));
    }

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: Text(widget.isMultipleChoice ? "Şıklı Test" : "Yazılı Sınav"),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // SKOR TABLOSU
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(20)),
              child: Text("Skor: $score / $totalQuestions",
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.amberAccent)),
            ),

            const SizedBox(height: 30),

            // YAZILI SINAV İÇİN DİL SEÇİMİ
            if (!widget.isMultipleChoice)
              Padding(
                padding: const EdgeInsets.only(bottom: 20.0),
                child: DropdownButtonFormField<int>(
                  value: writtenMode,
                  dropdownColor: const Color(0xFF1E1E1E),
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: "Sınav Modu",
                    labelStyle: TextStyle(color: Colors.grey),
                    enabledBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: Colors.white24)),
                    focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: Colors.blueAccent)),
                  ),
                  items: const [
                    DropdownMenuItem(
                        value: 1,
                        child: Text("Soru: Türkçe -> Cevap: İngilizce")),
                    DropdownMenuItem(
                        value: 2,
                        child: Text("Soru: İngilizce -> Cevap: Türkçe")),
                  ],
                  onChanged: (val) {
                    setState(() {
                      writtenMode = val!;
                      generateQuestion(); // Mod değişince yeni soru sor
                    });
                  },
                ),
              ),

            // SORU METNİ
            const Text("Bu kelime nedir?",
                style: TextStyle(color: Colors.grey, fontSize: 16)),
            const SizedBox(height: 10),
            Text(
              // Yazılı modda (1) ise Türkçe soruyoruz, yoksa İngilizce
              (!widget.isMultipleChoice && writtenMode == 1)
                  ? currentQuestion!.turkish.split(',')[0]
                  : currentQuestion!.english,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: Colors.white),
            ),

            const SizedBox(height: 40),

            // --- SEÇENEKLER veya YAZI ALANI ---
            if (widget.isMultipleChoice)
              // ŞIKLI ARAYÜZ
              Column(
                children: options.map((option) {
                  // Renkleri belirle (Doğruysa yeşil, Yanlışsa kırmızı)
                  Color btnColor = const Color(0xFF1E1E1E); // Varsayılan
                  Color txtColor = Colors.white;

                  if (isAnswered) {
                    String correctAnswer =
                        currentQuestion!.turkish.split(',')[0].trim();
                    if (option == correctAnswer) {
                      btnColor = Colors.green.shade800; // Doğru cevap yeşil
                    } else if (option == selectedOption) {
                      btnColor = Colors.red.shade900; // Yanlış seçilen kırmızı
                    }
                  }

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        onPressed: () => checkAnswer(option),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: btnColor,
                          foregroundColor: txtColor,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                              side: BorderSide(
                                  color: Colors.white.withOpacity(0.1))),
                        ),
                        child:
                            Text(option, style: const TextStyle(fontSize: 18)),
                      ),
                    ),
                  );
                }).toList(),
              )
            else
              // YAZILI ARAYÜZ
              Column(
                children: [
                  TextField(
                    controller: _textAnswerController,
                    enabled: !isAnswered,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: "Cevabını buraya yaz...",
                      hintStyle:
                          TextStyle(color: Colors.white.withOpacity(0.3)),
                      filled: true,
                      fillColor: const Color(0xFF1E1E1E),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15)),
                    ),
                  ),
                  const SizedBox(height: 15),
                  if (!isAnswered)
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () =>
                            checkAnswer(_textAnswerController.text),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blueAccent,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text("KONTROL ET"),
                      ),
                    ),
                ],
              ),

            // SONUÇ VE DEVAM ET BUTONU
            if (isAnswered) ...[
              const SizedBox(height: 30),
              Text(
                feedbackMessage ?? "",
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: feedbackMessage!.contains("DOĞRU")
                        ? Colors.greenAccent
                        : Colors.redAccent),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: 200,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: generateQuestion,
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text("SIRADAKİ SORU"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                  ),
                ),
              )
            ]
          ],
        ),
      ),
    );
  }
}
