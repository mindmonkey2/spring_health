import 'package:flutter_test/flutter_test.dart';
import 'package:spring_health_member/screens/trainers/trainer_notes_screen.dart';

void main() {
  testWidgets('TrainerNotesScreen tests exist', (WidgetTester tester) async {
    // For now we test that the screen can be instantiated.
    const screen = TrainerNotesScreen(memberId: 'mem_123');
    expect(screen, isNotNull);
  });
}
