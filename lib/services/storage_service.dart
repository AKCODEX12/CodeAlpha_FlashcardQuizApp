import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/flashcard_model.dart';

class StudyStats {
  final int streakDays;
  final int studiedToday;
  final int dailyGoal;

  const StudyStats({
    required this.streakDays,
    required this.studiedToday,
    this.dailyGoal = 10,
  });

  double get goalProgress => (studiedToday / dailyGoal).clamp(0.0, 1.0);
}

class StorageService {
  static const String _cardsKey = 'codealpha_flashcards_data_v3';
  static const String _streakKey = 'codealpha_study_streak_v1';
  static const String _lastStudyDateKey = 'codealpha_last_study_date_v1';
  static const String _studiedTodayKey = 'codealpha_studied_today_v1';
  static const int dailyGoal = 10;

  static const List<Flashcard> defaultCards = [
    Flashcard(
      id: '1',
      deck: 'Computer Science',
      question: 'What is the time complexity of Binary Search on a sorted array?',
      answer: 'O(log n), because the search space is halved at every step.',
      difficulty: 'Easy',
      masteryLevel: 1,
    ),
    Flashcard(
      id: '2',
      deck: 'Computer Science',
      question: 'Why does a HashMap have O(1) average lookup time?',
      answer: 'A hash function computes the direct index bucket for each key.',
      difficulty: 'Medium',
      masteryLevel: 0,
    ),
    Flashcard(
      id: '3',
      deck: 'Computer Science',
      question: 'Which data structure uses BFS traversal by default?',
      answer: 'Queue (FIFO order) is used to explore nodes level by level.',
      difficulty: 'Easy',
      masteryLevel: 2,
    ),
    Flashcard(
      id: '4',
      deck: 'Flutter & Dart',
      question: 'What is the main advantage of const widgets in Flutter?',
      answer: 'Flutter reuses the same widget instance across rebuilds, saving work.',
      difficulty: 'Easy',
      masteryLevel: 2,
    ),
    Flashcard(
      id: '5',
      deck: 'Flutter & Dart',
      question: 'Where should heavy async or network calls generally not run?',
      answer: 'Directly inside the build() method, which can run on every frame.',
      difficulty: 'Medium',
      masteryLevel: 0,
    ),
    Flashcard(
      id: '6',
      deck: 'General Knowledge',
      question: 'Which planet in our solar system has the most moons?',
      answer: 'Saturn has the highest number of confirmed moons.',
      difficulty: 'Easy',
      masteryLevel: 1,
    ),
  ];

  String _todayKey(DateTime dt) {
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '${dt.year}-$m-$d';
  }

  String _yesterdayKey(DateTime dt) {
    return _todayKey(dt.subtract(const Duration(days: 1)));
  }

  Future<List<Flashcard>> loadFlashcards() async {
    final prefs = await SharedPreferences.getInstance();
    final rawJson = prefs.getString(_cardsKey);

    if (rawJson == null || rawJson.isEmpty) {
      await saveFlashcards(defaultCards);
      return List<Flashcard>.from(defaultCards);
    }

    try {
      final List<dynamic> decoded = jsonDecode(rawJson) as List<dynamic>;
      return decoded
          .map((item) => Flashcard.fromMap(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return List<Flashcard>.from(defaultCards);
    }
  }

  Future<void> saveFlashcards(List<Flashcard> cards) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(cards.map((c) => c.toMap()).toList());
    await prefs.setString(_cardsKey, encoded);
  }

  Future<List<Flashcard>> resetToSampleCards() async {
    final fresh = List<Flashcard>.from(defaultCards);
    await saveFlashcards(fresh);
    return fresh;
  }

  Future<StudyStats> loadStudyStats() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final today = _todayKey(now);
    final yesterday = _yesterdayKey(now);

    final lastDate = prefs.getString(_lastStudyDateKey);
    int streak = prefs.getInt(_streakKey) ?? 0;
    int studiedToday = prefs.getInt(_studiedTodayKey) ?? 0;

    if (lastDate != null && lastDate != today && lastDate != yesterday) {
      streak = 0;
      studiedToday = 0;
    } else if (lastDate != today) {
      studiedToday = 0;
    }

    return StudyStats(
      streakDays: streak,
      studiedToday: studiedToday,
      dailyGoal: dailyGoal,
    );
  }

  Future<StudyStats> recordCardsReviewed(int count) async {
    if (count <= 0) return loadStudyStats();

    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final today = _todayKey(now);
    final yesterday = _yesterdayKey(now);

    final lastDate = prefs.getString(_lastStudyDateKey);
    int streak = prefs.getInt(_streakKey) ?? 0;
    int studiedToday = prefs.getInt(_studiedTodayKey) ?? 0;

    if (lastDate == today) {
      studiedToday += count;
      if (streak == 0) streak = 1;
    } else if (lastDate == yesterday) {
      streak += 1;
      studiedToday = count;
    } else {
      streak = 1;
      studiedToday = count;
    }

    await prefs.setString(_lastStudyDateKey, today);
    await prefs.setInt(_streakKey, streak);
    await prefs.setInt(_studiedTodayKey, studiedToday);

    return StudyStats(
      streakDays: streak,
      studiedToday: studiedToday,
      dailyGoal: dailyGoal,
    );
  }
}