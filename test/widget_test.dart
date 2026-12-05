import 'package:flutter_test/flutter_test.dart';
import 'package:codealpha_flashcard_quiz_app/main.dart';

void main() {
  testWidgets('Flashcard Quiz App loads home screen', (WidgetTester tester) async {
    await tester.pumpWidget(const FlashcardQuizApp());
    await tester.pumpAndSettle();

    expect(find.text('Flashcard Quiz'), findsOneWidget);
  });
}