import 'dart:async'; // Timer için gerekli
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Kopyalama (Clipboard) için gerekli

// --- KENDİ DOSYALARIMIZ ---
import '../models/word_model.dart';
import '../services/storage_service.dart';
import 'word_list_screen.dart';
import 'all_words_screen.dart';
import 'dictionary_screen.dart';

// NOT: Eğer bu dosyalar henüz projende yoksa hata verebilir.
// Varsa sorun yok, yoksa oluşturana kadar satırları yorum satırı yapabilirsin.
import 'add_word_screen.dart';
import 'quiz_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // --- DERS TAKİP DEĞİŞKENLERİ ---
  bool isStudying = false;
  DateTime? startTime;
  Timer? timer;
  Timer? clockTimer;
  String timeString = "00:00:00";
  List<String> learnedWordsInSession = [];

  @override
  void initState() {
    super.initState();
    _loadData();

    // Sağ üstteki saati güncellemek için saniyelik sayaç
    clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    clockTimer?.cancel();
    super.dispose();
  }

  // --- HAFIZADAN VERİLERİ YÜKLE ---
  Future<void> _loadData() async {
    var savedWords = await StorageService.loadWords();
    if (mounted) {
      setState(() {
        globalWordList.clear();
        globalWordList.addAll(savedWords);

        // Eğer hafıza boşsa (ilk yükleme), örnek elma kelimesini ekleyelim
        if (globalWordList.isEmpty) {
          globalWordList.add(Word(
              id: '1',
              english: 'Apple',
              turkish: 'Elma, Amasya Elması',
              pronunciation: '/ˈæp.əl/',
              audioUrl:
                  'https://api.dictionaryapi.dev/media/pronunciations/en/apple-uk.mp3',
              definition: 'The round fruit of a tree of the rose family.',
              isLearned: false));
        }
      });
    }
  }

  // --- DERS ÇALIŞMA FONKSİYONLARI ---
  void startStudy() {
    setState(() {
      isStudying = true;
      startTime = DateTime.now();
      learnedWordsInSession.clear();
      timeString = "00:00:00";
    });

    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      final duration = DateTime.now().difference(startTime!);
      if (mounted) {
        setState(() {
          // Saat formatını (HH:MM:SS) ayarla
          String twoDigits(int n) => n.toString().padLeft(2, "0");
          String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
          String twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));
          timeString =
              "${twoDigits(duration.inHours)}:$twoDigitMinutes:$twoDigitSeconds";
        });
      }
    });
  }

  void stopStudy() {
    timer?.cancel();
    final duration = DateTime.now().difference(startTime!);

    // SONUÇ EKRANI (Dialog)
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF2C2C2C),
        title:
            const Text("Harika İş! 🚀", style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                "⏱️ Süre: ${duration.inMinutes} dk ${duration.inSeconds % 60} sn",
                style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 5),
            Text("📚 Öğrenilen: ${learnedWordsInSession.length} kelime",
                style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 10),
            if (learnedWordsInSession.isNotEmpty) ...[
              // --- KOPYALAMA BUTONLU BAŞLIK ---
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Neler Öğrendin:",
                      style: TextStyle(
                          fontWeight: FontWeight.bold, color: Colors.white)),
                  IconButton(
                    icon: const Icon(Icons.copy,
                        color: Colors.tealAccent, size: 20),
                    tooltip: "Listeyi Kopyala",
                    onPressed: () {
                      final textToCopy = learnedWordsInSession.join("\n");
                      Clipboard.setData(ClipboardData(text: textToCopy));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text("Kelimeler kopyalandı! 📋")),
                      );
                    },
                  )
                ],
              ),

              // --- KELİME LİSTESİ ---
              Container(
                height: 100,
                width: double.maxFinite,
                margin: const EdgeInsets.only(top: 5),
                decoration: BoxDecoration(
                    color: Colors.black38,
                    borderRadius: BorderRadius.circular(10)),
                child: ListView(
                  padding: const EdgeInsets.all(5),
                  children: learnedWordsInSession
                      .map((w) => Text("• $w",
                          style: const TextStyle(color: Colors.white60)))
                      .toList(),
                ),
              )
            ]
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child:
                  const Text("Kapat", style: TextStyle(color: Colors.white))),
        ],
      ),
    );

    setState(() {
      isStudying = false;
    });
  }

  // Bu fonksiyon WordListScreen tarafından çağrılır
  void onWordLearned(String word) {
    if (isStudying) {
      if (!learnedWordsInSession.contains(word)) {
        learnedWordsInSession.add(word);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final clockString =
        "${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}";

    return Scaffold(
      extendBodyBehindAppBar: true, // Arka plan yukarı taşsın
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Column(
          children: [
            const Text("N.S.R. Native Study Resource",
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Colors.white)),
            Text(clockString,
                style: const TextStyle(
                    fontSize: 14,
                    color: Colors.white54,
                    fontWeight: FontWeight.normal)),
          ],
        ),
      ),
      body: Stack(
        children: [
          // 1. KATMAN: ARKA PLAN VE IŞIK SÜZMESİ (GLOW EFFECT)
          Container(
            decoration: const BoxDecoration(
              color: Color(0xFF121212), // Ana koyu renk
            ),
          ),
          // Sağ üst köşedeki Işık
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 400,
              height: 400,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Colors.indigoAccent.withOpacity(0.3),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          // Sol alt köşedeki Işık
          Positioned(
            bottom: -100,
            left: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Colors.deepOrange.withOpacity(0.15),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          // 2. KATMAN: İÇERİK
          Column(
            children: [
              SizedBox(height: MediaQuery.of(context).padding.top + 60),

              // DERS ÇALIŞMA PANELİ
              Container(
                width: double.infinity,
                margin:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isStudying
                        ? [Colors.orange.shade900, Colors.deepOrange.shade700]
                        : [
                            Colors.white.withOpacity(0.1),
                            Colors.white.withOpacity(0.05)
                          ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(color: Colors.white.withOpacity(0.1)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isStudying
                              ? "Odaklanma Modu 🔥"
                              : "Ders Çalışmaya Başla",
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          isStudying ? timeString : "Bugün kendini geliştir!",
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 14),
                        ),
                      ],
                    ),
                    FloatingActionButton(
                      onPressed: isStudying ? stopStudy : startStudy,
                      backgroundColor: Colors.white,
                      mini: true,
                      child: Icon(
                        isStudying ? Icons.stop : Icons.play_arrow,
                        color: isStudying ? Colors.orange : Colors.black,
                      ),
                    )
                  ],
                ),
              ),

              // GRID BUTONLAR (MENÜ)
              Expanded(
                child: GridView.count(
                  crossAxisCount: 2,
                  padding: const EdgeInsets.all(20),
                  crossAxisSpacing: 15,
                  mainAxisSpacing: 15,
                  children: [
                    // ÖĞREN
                    _buildDarkGridCard(
                        "Öğren",
                        Icons.school,
                        Colors.orange,
                        () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) => WordListScreen(
                                        mode: WordListMode.learn,
                                        onWordLearned: onWordLearned)))
                            .then((_) => setState(() {}))),

                    // TEKRAR ET
                    _buildDarkGridCard(
                        "Tekrar Et",
                        Icons.loop,
                        Colors.blue,
                        () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) => WordListScreen(
                                        mode: WordListMode.review,
                                        onWordLearned: onWordLearned)))
                            .then((_) => setState(() {}))),

                    // SÖZLÜK
                    _buildDarkGridCard(
                        "Sözlük",
                        Icons.search,
                        Colors.indigoAccent,
                        () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) =>
                                        const DictionaryScreen()))
                            .then((_) => setState(() {}))),

                    // LİSTEM
                    _buildDarkGridCard(
                        "Listem",
                        Icons.list_alt,
                        Colors.tealAccent,
                        () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) =>
                                        const AllWordsScreen()))
                            .then((_) => setState(() {}))),

                    // EKLE (AddWordScreen varsa çalışır)
                    _buildDarkGridCard(
                        "Ekle",
                        Icons.add,
                        Colors.greenAccent,
                        () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) =>
                                        const AddWordScreen()))
                            .then((_) => setState(() {}))),

                    // QUIZ (QuizScreen varsa çalışır)
                    _buildQuizCard(context),
                  ],
                ),
              ),

              // İMZA KISMI
              Padding(
                padding: const EdgeInsets.only(bottom: 20.0),
                child: Text(
                  "Designed & Developed by Hasan Can Uysal",
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.3),
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- WIDGET TASARIMLARI ---
  Widget _buildDarkGridCard(
      String title, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
            color: const Color(0xFF1E1E1E),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.05)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.5),
                blurRadius: 10,
                offset: const Offset(0, 5),
              )
            ]),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 28, color: color),
            ),
            const SizedBox(height: 15),
            Text(
              title,
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildQuizCard(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
          color: const Color(0xFF1E1E1E),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.pinkAccent.withOpacity(0.3)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.5),
              blurRadius: 10,
              offset: const Offset(0, 5),
            )
          ]),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text("Kendini Sına",
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: Colors.pinkAccent)),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _miniDarkButton(context, "Yazılı", Icons.edit, false),
              _miniDarkButton(context, "Şıklı", Icons.grid_view, true),
            ],
          )
        ],
      ),
    );
  }

  Widget _miniDarkButton(
      BuildContext context, String title, IconData icon, bool isMulti) {
    return InkWell(
      onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (context) => QuizScreen(isMultipleChoice: isMulti))),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
            color: Colors.pinkAccent.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.pinkAccent.withOpacity(0.3))),
        child: Column(
          children: [
            Icon(icon, size: 20, color: Colors.pinkAccent),
            const SizedBox(height: 4),
            Text(title,
                style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Colors.white70)),
          ],
        ),
      ),
    );
  }
}

