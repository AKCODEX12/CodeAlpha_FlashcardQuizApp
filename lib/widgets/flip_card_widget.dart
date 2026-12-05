import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/flashcard_model.dart';

class FlipCardWidget extends StatelessWidget {
  final Flashcard card;
  final bool showAnswer;
  final VoidCallback onToggleAnswer;

  const FlipCardWidget({
    super.key,
    required this.card,
    required this.showAnswer,
    required this.onToggleAnswer,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onToggleAnswer,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: showAnswer ? 1 : 0),
        duration: const Duration(milliseconds: 340),
        curve: Curves.easeInOutCubic,
        builder: (context, value, _) {
          final angle = value * math.pi;
          final isBack = value >= 0.5;

          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..rotateY(angle),
            child: isBack
                ? Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()..rotateY(math.pi),
              child: _buildFace(
                tag: 'ANSWER',
                bodyText: card.answer,
                isAnswer: true,
              ),
            )
                : _buildFace(
              tag: 'QUESTION',
              bodyText: card.question,
              isAnswer: false,
            ),
          );
        },
      ),
    );
  }

  Widget _buildFace({
    required String tag,
    required String bodyText,
    required bool isAnswer,
  }) {
    final startColor =
    isAnswer ? const Color(0xFF0F766E) : const Color(0xFF3730A3);
    final endColor =
    isAnswer ? const Color(0xFF0D9488) : const Color(0xFF4F46E5);

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 240),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [startColor, endColor],
        ),
        boxShadow: [
          BoxShadow(
            color: startColor.withValues(alpha: 0.24),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  tag,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
              Text(
                '${card.deck} • ${card.difficulty}',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Center(
            child: Text(
              bodyText,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                height: 1.45,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: Text(
              isAnswer ? 'Tap to flip back' : 'Tap to flip answer',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}