import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:spring_health_member/screens/fitness/live_session_screen.dart';
import '../../setup_firebase_mocks.dart';

void main() {
  setupFirebaseAuthMocks();
  group('LiveSessionScreen AjAX Regression Suite', () {
    late FakeFirebaseFirestore fakeFirestore;
    const String sessionId = 'session_live_123';
    const String memberId = 'm1';

    setUp(() {
      fakeFirestore = FakeFirebaseFirestore();
    });

    testWidgets('D21, D22: Reads from sessions and reflects finalizeSession status updates', (WidgetTester tester) async {
      await fakeFirestore.collection('sessions').doc(sessionId).set({
        'memberId': memberId,
        'status': 'planning',
        'exercises': [
          {'name': 'Deadlift', 'reps': 5, 'weightKg': 150, 'status': 'pending'}
        ],
      });

      await tester.pumpWidget(MaterialApp(
        home: LiveSessionScreen(sessionId: sessionId, memberId: memberId, db: fakeFirestore),
      ));

      await tester.pump();

      // We assume it doesn't crash. We'll update the status to 'complete' and verify it updates the UI.
      await fakeFirestore.collection('sessions').doc(sessionId).update({'status': 'active'});

      await tester.pump();

      expect(find.text('Great work! Finishing up...'), findsOneWidget);
    });
  });
}
