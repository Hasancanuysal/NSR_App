import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart'; // TTS Paketi
import '../models/word_model.dart';
import '../services/storage_service.dart';
import '../services/dictionary_service.dart';

enum WordListMode { learn, review }

class WordListScreen extends StatefulWidget {
  final WordListMode mode;
  final Function(String) onWordLearned;

  const WordListScreen(
      {super.key, required this.mode, required this.onWordLearned});

  @override
  State<WordListScreen> createState() => _WordListScreenState();
}

class _WordListScreenState extends State<WordListScreen> {
  late List<Word> displayList;

  @override
  void initState() {
    super.initState();
    _prepareList();
  }

  void _prepareList() {
    displayList = widget.mode == WordListMode.learn
        ? globalWordList.where((w) => !w.isLearned).toList()
        : globalWordList.where((w) => w.isLearned).toList();

    if (widget.mode == WordListMode.learn) {
      displayList.shuffle();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: Text(widget.mode == WordListMode.learn
            ? "Öğrenme Modu (${displayList.length})"
            : "Tekrar Modu (${displayList.length})"),
      ),
      body: displayList.isEmpty
          ? _buildEmptyState()
          : PageView.builder(
              itemCount: displayList.length,
              itemBuilder: (context, index) {
                return SingleWordCard(
                  key: ValueKey(displayList[index].id),
                  word: displayList[index],
                  mode: widget.mode,
                  onWordLearned: (wordText) {
                    widget.onWordLearned(wordText);
                    setState(() {
                      displayList.removeAt(index);
                    });
                  },
                );
              },
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            widget.mode == WordListMode.learn
                ? Icons.check_circle_outline
                : Icons.library_books,
            size: 80,
            color: Colors.white24,
          ),
          const SizedBox(height: 20),
          Text(
            widget.mode == WordListMode.learn
                ? "Tebrikler! Hepsi bitti. 🎉"
                : "Tekrar listen boş.",
            style: const TextStyle(fontSize: 18, color: Colors.white54),
          ),
        ],
      ),
    );
  }
}

// --- TEKİL KART YAPISI ---
class SingleWordCard extends StatefulWidget {
  final Word word;
  final WordListMode mode;
  final Function(String) onWordLearned;

  const SingleWordCard(
      {super.key,
      required this.word,
      required this.mode,
      required this.onWordLearned});

  @override
  State<SingleWordCard> createState() => _SingleWordCardState();
}

class _SingleWordCardState extends State<SingleWordCard> {
  bool isRevealed = false;
  bool isImageVisible = false;

  final AudioPlayer audioPlayer = AudioPlayer();
  final FlutterTts flutterTts = FlutterTts();

  bool isFetchingData = false;

  @override
  void initState() {
    super.initState();
    _checkAndFetchMissingData();
    _initTts();
  }

  void _initTts() async {
    await flutterTts.setLanguage("en-US");
    await flutterTts.setSpeechRate(0.5);
  }

  Future<void> _checkAndFetchMissingData() async {
    // Okunuş veya ses yoksa tamamla
    if (widget.word.pronunciation == null) {
      if (mounted) setState(() => isFetchingData = true);

      try {
        final data = await DictionaryService.fetchWordData(widget.word.english);

        if (mounted) {
          setState(() {
            if (data['audio'] != null) widget.word.audioUrl = data['audio'];
            if (data['phonetic'] != null)
              widget.word.pronunciation = data['phonetic'];
            isFetchingData = false;
          });
          StorageService.saveWords(globalWordList);
        }
      } catch (e) {
        if (mounted) setState(() => isFetchingData = false);
      }
    }
  }

  Future<void> _playSmartAudio() async {
    try {
      if (widget.word.audioUrl != null && widget.word.audioUrl!.isNotEmpty) {
        await audioPlayer.play(UrlSource(widget.word.audioUrl!));
      } else {
        await flutterTts.speak(widget.word.english);
      }
    } catch (e) {
      await flutterTts.speak(widget.word.english);
    }
  }

  @override
  void dispose() {
    audioPlayer.dispose();
    flutterTts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 40.0),
      child: Card(
        elevation: 10,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
        color: const Color(0xFF1E1E1E),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(30.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text("English",
                    style: TextStyle(color: Colors.grey, fontSize: 12)),
                const SizedBox(height: 10),

                // İNGİLİZCE KELİME
                Text(
                  widget.word.english,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 42,
                      fontWeight: FontWeight.bold,
                      color: Colors.white),
                ),

                // --- İŞTE BURASI EKLENDİ (OKUNUŞ) ---
                const SizedBox(height: 5), // Hafif boşluk
                if (isFetchingData)
                  const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                else if (widget.word.pronunciation != null &&
                    widget.word.pronunciation!.isNotEmpty)
                  Text(widget.word.pronunciation!,
                      style: const TextStyle(
                          fontSize: 18,
                          color: Colors.grey,
                          fontStyle: FontStyle.italic)),
                // ------------------------------------

                const SizedBox(height: 20),

                if (isImageVisible)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: Image.network(
                      "https://image.pollinations.ai/prompt/${widget.word.english}?width=600&height=400&nologo=true&seed=42",
                      height: 200,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (c, e, s) => const SizedBox(),
                    ),
                  ),

                const SizedBox(height: 20),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _circleButton(
                      icon: Icons.volume_up_rounded,
                      color: Colors.blueAccent,
                      onTap: _playSmartAudio,
                    ),
                    const SizedBox(width: 20),
                    _circleButton(
                      icon: isImageVisible ? Icons.visibility_off : Icons.image,
                      color: Colors.purpleAccent,
                      onTap: () =>
                          setState(() => isImageVisible = !isImageVisible),
                    ),
                  ],
                ),

                const Divider(height: 40, color: Colors.white24),

                if (isRevealed) ...[
                  const Text("Türkçe Anlamı:",
                      style: TextStyle(color: Colors.grey, fontSize: 12)),
                  const SizedBox(height: 10),
                  Text(widget.word.turkish,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.greenAccent)),
                  if (widget.word.exampleSentence != null) ...[
                    const SizedBox(height: 15),
                    Text('"${widget.word.exampleSentence}"',
                        style: const TextStyle(
                            color: Colors.orange, fontStyle: FontStyle.italic),
                        textAlign: TextAlign.center)
                  ],
                  const SizedBox(height: 30),
                  if (widget.mode == WordListMode.learn)
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          setState(() => widget.word.isLearned = true);
                          StorageService.saveWords(globalWordList);
                          widget.onWordLearned(widget.word.english);
                        },
                        icon: const Icon(Icons.check_circle),
                        label: const Text("TAMAMDIR, ÖĞRENDİM",
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15))),
                      ),
                    ),
                ] else
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () => setState(() => isRevealed = true),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.amber,
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15))),
                      child: const Text("ÇEVİR",
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _circleButton(
      {required IconData icon,
      required Color color,
      required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(50),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
            border: Border.all(color: color.withOpacity(0.5), width: 1)),
        child: Icon(icon, color: color, size: 28),
      ),
    );
  }
}
