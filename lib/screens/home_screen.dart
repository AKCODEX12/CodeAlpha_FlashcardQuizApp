import 'package:flutter/material.dart';
import '../models/flashcard_model.dart';
import '../services/storage_service.dart';
import 'manage_cards_screen.dart';
import 'study_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final StorageService _storageService = StorageService();
  final TextEditingController _searchController = TextEditingController();

  List<Flashcard> _cards = [];
  StudyStats _stats = const StudyStats(streakDays: 0, studiedToday: 0);
  String _selectedDeck = 'All';
  String _searchQuery = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _initData() async {
    final loadedCards = await _storageService.loadFlashcards();
    final loadedStats = await _storageService.loadStudyStats();
    if (!mounted) return;
    setState(() {
      _cards = loadedCards;
      _stats = loadedStats;
      _isLoading = false;
    });
  }

  Future<void> _persistCards() async {
    await _storageService.saveFlashcards(_cards);
  }

  Future<void> _restoreDefaults() async {
    final resetCards = await _storageService.resetToSampleCards();
    if (!mounted) return;
    setState(() {
      _cards = resetCards;
      _selectedDeck = 'All';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Sample flashcards restored.')),
    );
  }

  List<String> get _decks {
    final set = <String>{'All'};
    for (final card in _cards) {
      set.add(card.deck);
    }
    return set.toList();
  }

  List<Flashcard> get _filteredCards {
    return _cards.where((c) {
      final matchesDeck = _selectedDeck == 'All' || c.deck == _selectedDeck;
      final q = _searchQuery.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          c.question.toLowerCase().contains(q) ||
          c.answer.toLowerCase().contains(q) ||
          c.deck.toLowerCase().contains(q);
      return matchesDeck && matchesQuery;
    }).toList();
  }

  int get _masteredCount => _cards.where((c) => c.masteryLevel >= 3).length;

  Future<void> _addCard() async {
    final created = await Navigator.push<Flashcard>(
      context,
      MaterialPageRoute(
        builder: (_) => ManageCardsScreen(initialDeck: _selectedDeck),
      ),
    );

    if (created != null) {
      setState(() => _cards.add(created));
      await _persistCards();
    }
  }

  Future<void> _editCard(Flashcard card) async {
    final baseId = card.id.split('_retry_').first;
    final target = _cards.firstWhere(
          (c) => c.id == baseId,
      orElse: () => card,
    );

    final updated = await Navigator.push<Flashcard>(
      context,
      MaterialPageRoute(
        builder: (_) => ManageCardsScreen(existingCard: target),
      ),
    );

    if (updated != null) {
      setState(() {
        final idx = _cards.indexWhere((item) => item.id == updated.id);
        if (idx != -1) _cards[idx] = updated;
      });
      await _persistCards();
    }
  }

  Future<void> _deleteCard(String id) async {
    setState(() {
      _cards.removeWhere((item) => item.id == id);
      if (!_decks.contains(_selectedDeck)) {
        _selectedDeck = 'All';
      }
    });
    await _persistCards();
  }

  Future<void> _handleMasteryChanged(Flashcard updatedCard, bool _) async {
    final baseId = updatedCard.id.split('_retry_').first;
    setState(() {
      final idx = _cards.indexWhere((c) => c.id == baseId);
      if (idx != -1) {
        _cards[idx] = updatedCard.copyWith(id: baseId);
      }
    });
    await _persistCards();
  }

  Future<void> _handleSessionCompleted(int reviewedCount) async {
    final updatedStats = await _storageService.recordCardsReviewed(reviewedCount);
    if (!mounted) return;
    setState(() {
      _stats = updatedStats;
    });
  }

  void _openStudyMode() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StatefulBuilder(
          builder: (context, setStudyState) {
            final currentDeckCards = _filteredCards;
            return StudyScreen(
              deckTitle: _selectedDeck == 'All' ? 'All Flashcards' : _selectedDeck,
              cards: currentDeckCards,
              allCardsPool: _cards,
              onAddCard: () async {
                await _addCard();
                setStudyState(() {});
              },
              onEditCard: (card) async {
                await _editCard(card);
                setStudyState(() {});
              },
              onDeleteCard: (id) async {
                await _deleteCard(id);
                setStudyState(() {});
              },
              onMasteryChanged: (updatedCard, knewIt) async {
                await _handleMasteryChanged(updatedCard, knewIt);
                setStudyState(() {});
              },
              onSessionCompleted: (reviewedCount) async {
                await _handleSessionCompleted(reviewedCount);
              },
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleCards = _filteredCards;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Flashcard Quiz',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          Chip(
            avatar: const Icon(
              Icons.local_fire_department,
              size: 18,
              color: Colors.orange,
            ),
            label: Text('${_stats.streakDays}d'),
          ),
          PopupMenuButton<String>(
            onSelected: (val) {
              if (val == 'reset') _restoreDefaults();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'reset',
                child: Text('Restore Sample Cards'),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addCard,
        icon: const Icon(Icons.add),
        label: const Text('New Card'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: Card(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: Colors.grey.shade200),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Daily Goal & Mastery',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.black54,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${_stats.studiedToday}/${_stats.dailyGoal} today • $_masteredCount/${_cards.length} mastered',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        FilledButton.icon(
                          onPressed: visibleCards.isEmpty ? null : _openStudyMode,
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Start Quiz'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: _stats.goalProgress,
                        minHeight: 7,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => setState(() => _searchQuery = val),
              decoration: InputDecoration(
                hintText: 'Search question, answer, or deck...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isEmpty
                    ? null
                    : IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                ),
                filled: true,
                fillColor: Colors.white,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: Colors.grey.shade200),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: Colors.grey.shade200),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 42,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: _decks.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final deck = _decks[index];
                final selected = deck == _selectedDeck;
                return ChoiceChip(
                  label: Text(deck),
                  selected: selected,
                  onSelected: (_) => setState(() => _selectedDeck = deck),
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: visibleCards.isEmpty
                ? const Center(
              child: Text('No matching flashcards found.'),
            )
                : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
              itemCount: visibleCards.length,
              itemBuilder: (context, index) {
                final card = visibleCards[index];
                return Card(
                  elevation: 0,
                  color: Colors.white,
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: Colors.grey.shade200),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    title: Text(
                      card.question,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Text(
                        '${card.deck} • ${card.difficulty} • ${card.masteryLabel}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _editCard(card),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.redAccent,
                          ),
                          onPressed: () => _deleteCard(card.id),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}