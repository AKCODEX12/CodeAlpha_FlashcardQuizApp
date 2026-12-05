import 'package:flutter/material.dart';
import '../models/flashcard_model.dart';

class ManageCardsScreen extends StatefulWidget {
  final Flashcard? existingCard;
  final String initialDeck;

  const ManageCardsScreen({
    super.key,
    this.existingCard,
    this.initialDeck = 'General',
  });

  @override
  State<ManageCardsScreen> createState() => _ManageCardsScreenState();
}

class _ManageCardsScreenState extends State<ManageCardsScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _deckController;
  late final TextEditingController _questionController;
  late final TextEditingController _answerController;
  late String _selectedDifficulty;

  static const List<String> _difficulties = ['Easy', 'Medium', 'Hard'];

  bool get _isEditing => widget.existingCard != null;

  @override
  void initState() {
    super.initState();
    _deckController = TextEditingController(
      text: widget.existingCard?.deck ??
          (widget.initialDeck == 'All' ? 'General' : widget.initialDeck),
    );
    _questionController = TextEditingController(
      text: widget.existingCard?.question ?? '',
    );
    _answerController = TextEditingController(
      text: widget.existingCard?.answer ?? '',
    );
    _selectedDifficulty = widget.existingCard?.difficulty ?? 'Medium';
  }

  @override
  void dispose() {
    _deckController.dispose();
    _questionController.dispose();
    _answerController.dispose();
    super.dispose();
  }

  void _saveCard() {
    if (!_formKey.currentState!.validate()) return;

    final deck = _deckController.text.trim().isEmpty
        ? 'General'
        : _deckController.text.trim();
    final question = _questionController.text.trim();
    final answer = _answerController.text.trim();

    final result = _isEditing
        ? widget.existingCard!.copyWith(
      deck: deck,
      question: question,
      answer: answer,
      difficulty: _selectedDifficulty,
    )
        : Flashcard(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      deck: deck,
      question: question,
      answer: answer,
      difficulty: _selectedDifficulty,
      masteryLevel: 0,
    );

    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Flashcard' : 'Add Flashcard'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _deckController,
              decoration: const InputDecoration(
                labelText: 'Topic / Deck',
                hintText: 'e.g., Computer Science, Flutter',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Difficulty Level',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: _difficulties
                  .map((d) => ButtonSegment<String>(value: d, label: Text(d)))
                  .toList(),
              selected: {_selectedDifficulty},
              onSelectionChanged: (set) {
                setState(() => _selectedDifficulty = set.first);
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _questionController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Question',
                hintText: 'Enter the question...',
                border: OutlineInputBorder(),
              ),
              validator: (val) =>
              (val == null || val.trim().isEmpty) ? 'Please enter a question' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _answerController,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Answer',
                hintText: 'Enter the answer...',
                border: OutlineInputBorder(),
              ),
              validator: (val) =>
              (val == null || val.trim().isEmpty) ? 'Please enter an answer' : null,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _saveCard,
              icon: const Icon(Icons.check),
              label: Text(_isEditing ? 'Update Card' : 'Save Card'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}