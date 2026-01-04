class Word {
  String id;
  String english;
  String turkish;
  String? pronunciation;
  String? audioUrl;
  String? definition;
  String? exampleSentence;
  bool isLearned;

  Word({
    required this.id,
    required this.english,
    required this.turkish,
    this.pronunciation,
    this.audioUrl,
    this.definition,
    this.exampleSentence,
    this.isLearned = false,
  });

  // Verileri hafızaya kaydederken (JSON'a çevir)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'english': english,
      'turkish': turkish,
      'pronunciation': pronunciation,
      'audioUrl': audioUrl,
      'definition': definition,
      'exampleSentence': exampleSentence,
      'isLearned': isLearned,
    };
  }

  // Hafızadan verileri çekerken (Word objesine çevir)
  factory Word.fromJson(Map<String, dynamic> json) {
    return Word(
      id: json['id'],
      english: json['english'],
      turkish: json['turkish'],
      pronunciation: json['pronunciation'],
      audioUrl: json['audioUrl'],
      definition: json['definition'],
      exampleSentence: json['exampleSentence'],
      isLearned: json['isLearned'] ?? false,
    );
  }
}

// --- MERKEZİ LİSTE ---
// Bütün uygulama kelimeleri bu listeden okuyacak.
List<Word> globalWordList = [];
