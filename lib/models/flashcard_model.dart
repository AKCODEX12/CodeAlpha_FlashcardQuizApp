class Flashcard {
  final String id;
  final String deck;
  final String question;
  final String answer;
  final String difficulty; // Easy, Medium, Hard
  final int masteryLevel; // 0 = Needs Practice, 1 = Learning, 2 = Good, 3 = Mastered

  const Flashcard({
    required this.id,
    required this.deck,
    required this.question,
    required this.answer,
    this.difficulty = 'Medium',
    this.masteryLevel = 0,
  });

  String get masteryLabel {
    if (masteryLevel >= 3) return 'Mastered';
    if (masteryLevel == 2) return 'Good';
    if (masteryLevel == 1) return 'Learning';
    return 'Needs Practice';
  }

  Flashcard copyWith({
    String? id,
    String? deck,
    String? question,
    String? answer,
    String? difficulty,
    int? masteryLevel,
  }) {
    return Flashcard(
      id: id ?? this.id,
      deck: deck ?? this.deck,
      question: question ?? this.question,
      answer: answer ?? this.answer,
      difficulty: difficulty ?? this.difficulty,
      masteryLevel: masteryLevel ?? this.masteryLevel,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'deck': deck,
      'question': question,
      'answer': answer,
      'difficulty': difficulty,
      'masteryLevel': masteryLevel,
    };
  }

  factory Flashcard.fromMap(Map<String, dynamic> map) {
    return Flashcard(
      id: map['id'] as String? ?? '',
      deck: map['deck'] as String? ?? 'General',
      question: map['question'] as String? ?? '',
      answer: map['answer'] as String? ?? '',
      difficulty: map['difficulty'] as String? ?? 'Medium',
      masteryLevel: (map['masteryLevel'] as int? ?? 0).clamp(0, 3),
    );
  }
}