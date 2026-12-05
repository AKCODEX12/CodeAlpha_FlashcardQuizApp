import 'dart:math';
import 'package:flutter/material.dart';
import '../models/flashcard_model.dart';
import '../widgets/flip_card_widget.dart';

class StudyScreen extends StatefulWidget {
  final String deckTitle;
  final List<Flashcard> cards;
  final List<Flashcard> allCardsPool;
  final void Function(Flashcard updatedCard) onEditCard;
  final void Function(String cardId) onDeleteCard;
  final VoidCallback onAddCard;
  final void Function(Flashcard card, bool knewIt) onMasteryChanged;
  final void Function(int reviewedCount) onSessionCompleted;

  const StudyScreen({
    super.key,
    required this.deckTitle,
    required this.cards,
    required this.allCardsPool,
    required this.onEditCard,
    required this.onDeleteCard,
    required this.onAddCard,
    required this.onMasteryChanged,
    required this.onSessionCompleted,
  });

  @override
  State<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends State<StudyScreen> {
  final Random _random = Random();
  late List<Flashcard> _queue;
  final List<Flashcard> _weakCards = [];

  bool _isMcqMode = false;
  int _currentIndex = 0;
  int _knownCount = 0;
  int _reviewedCount = 0;
  bool _showAnswer = false;
  bool _isShuffled = false;
  bool _isFinished = false;
  bool _statsReported = false;

  List<String> _mcqOptions = [];
  String? _selectedOption;
  bool? _wasMcqCorrect;

  @override
  void initState() {
    super.initState();
    _initSession(List<Flashcard>.from(widget.cards), smartOrder: true);
  }

  @override
  void didUpdateWidget(covariant StudyScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.deckTitle != oldWidget.deckTitle) {
      _initSession(List<Flashcard>.from(widget.cards), smartOrder: true);
    }
  }

  void _initSession(
      List<Flashcard> sourceCards, {
        bool shuffle = false,
        bool smartOrder = false,
      }) {
    final list = List<Flashcard>.from(sourceCards);
    if (shuffle && list.length > 1) {
      list.shuffle(_random);
    } else if (smartOrder && list.length > 1) {
      list.sort((a, b) => a.masteryLevel.compareTo(b.masteryLevel));
    }
    _queue = list;
    _weakCards.clear();
    _currentIndex = 0;
    _knownCount = 0;
    _reviewedCount = 0;
    _showAnswer = false;
    _isShuffled = shuffle;
    _isFinished = false;
    _statsReported = false;
    _prepareMcqForCurrentCard();
  }

  void _prepareMcqForCurrentCard() {
    _selectedOption = null;
    _wasMcqCorrect = null;
    if (_queue.isEmpty || _currentIndex >= _queue.length) {
      _mcqOptions = [];
      return;
    }

    final current = _queue[_currentIndex];
    final distractors = <String>[];
    final pool = [
      ...widget.cards.where((c) => c.id != current.id),
      ...widget.allCardsPool.where((c) => c.id != current.id),
    ];

    final seenAnswers = <String>{current.answer};
    for (final item in pool) {
      if (!seenAnswers.contains(item.answer)) {
        seenAnswers.add(item.answer);
        distractors.add(item.answer);
      }
      if (distractors.length == 3) break;
    }

    final fallbackOptions = [
      'None of the above statements are true',
      'Requires O(n^2) time in all scenarios',
      'Only applicable to static memory allocation',
    ];
    for (final fb in fallbackOptions) {
      if (distractors.length >= 3) break;
      if (!seenAnswers.contains(fb)) {
        seenAnswers.add(fb);
        distractors.add(fb);
      }
    }

    final options = [current.answer, ...distractors.take(3)]..shuffle(_random);
    _mcqOptions = options;
  }

  void _switchMode(bool mcqMode) {
    setState(() {
      _isMcqMode = mcqMode;
      _showAnswer = false;
      _prepareMcqForCurrentCard();
    });
  }

  void _toggleShuffle() {
    setState(() {
      _initSession(
        widget.cards,
        shuffle: !_isShuffled,
        smartOrder: _isShuffled,
      );
    });
  }

  void _restartQuiz({bool onlyWeak = false}) {
    setState(() {
      if (onlyWeak && _weakCards.isNotEmpty) {
        _initSession(_weakCards, shuffle: false, smartOrder: false);
      } else {
        _initSession(
          widget.cards,
          shuffle: _isShuffled,
          smartOrder: !_isShuffled,
        );
      }
    });
  }

  void _finishSessionIfNeeded() {
    if (!_statsReported) {
      _statsReported = true;
      widget.onSessionCompleted(_reviewedCount);
    }
    _isFinished = true;
  }

  void _recordResult(bool knewIt) {
    if (_queue.isEmpty || _isFinished) return;
    final currentCard = _queue[_currentIndex];
    final nextMastery = knewIt
        ? (currentCard.masteryLevel + 1).clamp(0, 3)
        : (currentCard.masteryLevel - 1).clamp(0, 3);
    final updatedCard = currentCard.copyWith(masteryLevel: nextMastery);

    widget.onMasteryChanged(updatedCard, knewIt);

    setState(() {
      _queue[_currentIndex] = updatedCard;
      _reviewedCount++;
      if (knewIt) {
        _knownCount++;
        _weakCards.removeWhere((c) => c.id == updatedCard.id);
      } else {
        if (!_weakCards.any((c) => c.id == updatedCard.id)) {
          _weakCards.add(updatedCard);
        }
        if (!_isMcqMode &&
            _queue.length > 1 &&
            _currentIndex < _queue.length - 1) {
          final reinserted = updatedCard.copyWith(
            id: '${updatedCard.id}_retry_${DateTime.now().microsecondsSinceEpoch}',
          );
          final targetPos =
          (_currentIndex + 2).clamp(_currentIndex + 1, _queue.length);
          _queue.insert(targetPos, reinserted);
        }
      }

      if (_currentIndex < _queue.length - 1) {
        _currentIndex++;
        _showAnswer = false;
        _prepareMcqForCurrentCard();
      } else {
        _finishSessionIfNeeded();
      }
    });
  }

  void _selectMcqAnswer(String option) {
    if (_selectedOption != null || _queue.isEmpty) return;
    final current = _queue[_currentIndex];
    final isCorrect = option == current.answer;
    setState(() {
      _selectedOption = option;
      _wasMcqCorrect = isCorrect;
    });
  }

  void _continueAfterMcq() {
    if (_wasMcqCorrect == null) return;
    _recordResult(_wasMcqCorrect!);
  }

  void _prevCard() {
    if (_currentIndex > 0) {
      setState(() {
        _currentIndex--;
        _showAnswer = false;
        _prepareMcqForCurrentCard();
      });
    }
  }

  void _nextCard() {
    if (_currentIndex < _queue.length - 1) {
      setState(() {
        _currentIndex++;
        _showAnswer = false;
        _prepareMcqForCurrentCard();
      });
    } else if (_queue.isNotEmpty) {
      setState(() {
        _finishSessionIfNeeded();
      });
    }
  }

  double get _accuracyPercentage {
    if (_reviewedCount == 0) return 0;
    return (_knownCount / _reviewedCount) * 100;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.deckTitle),
        actions: [
          if (_queue.length > 1)
            IconButton(
              onPressed: _toggleShuffle,
              icon: Icon(
                Icons.shuffle,
                color: _isShuffled ? Theme.of(context).colorScheme.primary : null,
              ),
              tooltip: _isShuffled ? 'Shuffled Order' : 'Smart Order',
            ),
          IconButton(
            onPressed: widget.onAddCard,
            icon: const Icon(Icons.add),
            tooltip: 'Add Card',
          ),
        ],
      ),
      body: _queue.isEmpty
          ? _buildEmptyState()
          : _isFinished
          ? _buildSummaryView(context)
          : _buildActiveView(context),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.style_outlined, size: 56, color: Colors.grey),
            const SizedBox(height: 12),
            const Text(
              'No flashcards in this deck yet.',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: widget.onAddCard,
              icon: const Icon(Icons.add),
              label: const Text('Add Flashcard'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveView(BuildContext context) {
    final currentCard = _queue[_currentIndex];
    final accuracyText =
    _reviewedCount == 0 ? '0%' : '${_accuracyPercentage.toStringAsFixed(0)}%';

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment<bool>(
                value: false,
                label: Text('Flip Study'),
                icon: Icon(Icons.flip),
              ),
              ButtonSegment<bool>(
                value: true,
                label: Text('MCQ Quiz'),
                icon: Icon(Icons.quiz_outlined),
              ),
            ],
            selected: {_isMcqMode},
            onSelectionChanged: (set) => _switchMode(set.first),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${_currentIndex + 1} / ${_queue.length}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF2FF),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$_knownCount/$_reviewedCount • $accuracyText',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    color: Color(0xFF3730A3),
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: () => widget.onEditCard(currentCard),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                  IconButton(
                    onPressed: () {
                      final idToDelete = currentCard.id.split('_retry_').first;
                      widget.onDeleteCard(idToDelete);
                      setState(() {
                        _queue.removeWhere(
                              (c) => c.id.split('_retry_').first == idToDelete,
                        );
                        _weakCards.removeWhere(
                              (c) => c.id.split('_retry_').first == idToDelete,
                        );
                        _showAnswer = false;
                        if (_queue.isEmpty) {
                          _isFinished = false;
                          _currentIndex = 0;
                        } else {
                          if (_currentIndex >= _queue.length) {
                            _currentIndex = _queue.length - 1;
                          }
                          _prepareMcqForCurrentCard();
                        }
                      });
                    },
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: (_currentIndex + 1) / _queue.length,
              minHeight: 7,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _isMcqMode
                ? _buildMcqBody(currentCard)
                : _buildFlipBody(currentCard),
          ),
        ],
      ),
    );
  }

  Widget _buildFlipBody(Flashcard currentCard) {
    return Column(
      children: [
        Expanded(
          child: Center(
            child: FlipCardWidget(
              card: currentCard,
              showAnswer: _showAnswer,
              onToggleAnswer: () => setState(() => _showAnswer = !_showAnswer),
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (!_showAnswer)
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => setState(() => _showAnswer = true),
              icon: const Icon(Icons.visibility),
              label: const Text('Show Answer'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          )
        else
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _recordResult(false),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Need Review'),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.orange.shade700,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _recordResult(true),
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Know It'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF0F766E),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ],
          ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _currentIndex > 0 ? _prevCard : null,
                icon: const Icon(Icons.arrow_back),
                label: const Text('Previous'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _nextCard,
                icon: const Icon(Icons.arrow_forward),
                label: Text(_currentIndex < _queue.length - 1 ? 'Next' : 'Finish'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMcqBody(Flashcard currentCard) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${currentCard.deck} • ${currentCard.difficulty}',
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
                const SizedBox(height: 8),
                Text(
                  currentCard.question,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: ListView.separated(
            itemCount: _mcqOptions.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, idx) {
              final opt = _mcqOptions[idx];
              final isSelected = _selectedOption == opt;
              final isCorrectOption = opt == currentCard.answer;

              Color? bgColor;
              Color borderColor = Colors.grey.shade300;
              if (_selectedOption != null) {
                if (isCorrectOption) {
                  bgColor = const Color(0xFFD1FAE5);
                  borderColor = const Color(0xFF059669);
                } else if (isSelected) {
                  bgColor = const Color(0xFFFEE2E2);
                  borderColor = Colors.red;
                }
              }

              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _selectMcqAnswer(opt),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: bgColor ?? Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: borderColor, width: 1.4),
                  ),
                  child: Row(
                    children: [
                      Text(
                        '${String.fromCharCode(65 + idx)}. ',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Expanded(child: Text(opt)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        if (_selectedOption != null)
          FilledButton.icon(
            onPressed: _continueAfterMcq,
            icon: const Icon(Icons.arrow_forward),
            label: Text(
              _currentIndex < _queue.length - 1 ? 'Next Question' : 'See Summary',
            ),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
      ],
    );
  }

  Widget _buildSummaryView(BuildContext context) {
    final accuracy = _accuracyPercentage.toStringAsFixed(1);
    final needReviewCount = _reviewedCount - _knownCount;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: BorderSide(color: Colors.grey.shade200),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(
                    Icons.emoji_events_outlined,
                    size: 54,
                    color: Color(0xFF3730A3),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Session Summary',
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$accuracy% Accuracy',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F766E),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _statColumn('Score', '$_knownCount/$_reviewedCount'),
                      _statColumn('Correct', '$_knownCount'),
                      _statColumn('Review', '$needReviewCount'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (_weakCards.isNotEmpty)
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _restartQuiz(onlyWeak: true),
                icon: const Icon(Icons.replay),
                label: Text('Practice Weak Cards (${_weakCards.length})'),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.orange.shade700,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          if (_weakCards.isNotEmpty) const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _restartQuiz(onlyWeak: false),
              icon: const Icon(Icons.refresh),
              label: const Text('Restart Deck'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Back to Home'),
          ),
        ],
      ),
    );
  }

  Widget _statColumn(String title, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          title,
          style: const TextStyle(fontSize: 12, color: Colors.black54),
        ),
      ],
    );
  }
}