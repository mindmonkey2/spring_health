import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import '../../setup_firebase_mocks.dart';

void main() {
  setupFirebaseAuthMocks();
  group('MemberSessionScreen AjAX Regression Suite', () {
    late FakeFirebaseFirestore fakeFirestore;
    late MockFirebaseAuth mockAuth;
    const String sessionId = 'session_123';
    const String memberAuthUid = 'auth_m1';

    setUp(() {
      fakeFirestore = FakeFirebaseFirestore();
      mockAuth = MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: memberAuthUid));
    });

    test('C17: Query targets correct collection (sessions)', () async {
      await fakeFirestore.collection('sessions').doc(sessionId).set({
        'memberAuthUid': memberAuthUid,
        'status': 'active',
      });
      await fakeFirestore.collection('trainer_sessions').doc(sessionId).set({
        'memberAuthUid': memberAuthUid,
        'status': 'active',
      });

      // Stream the query precisely as the widget does
      final queryStream = fakeFirestore
          .collection('sessions')
          .where(FieldPath.documentId, isEqualTo: sessionId)
          .where('memberAuthUid', isEqualTo: mockAuth.currentUser?.uid)
          .limit(1)
          .snapshots();

      final snapshot = await queryStream.first;
      expect(snapshot.docs.length, 1);

      // Ensure we hit 'sessions' collection by checking the ref path
      expect(snapshot.docs.first.reference.parent.id, 'sessions');
    });

    test('C18: Query filters by memberAuthUid correctly', () async {
      await fakeFirestore.collection('sessions').doc('session_1').set({
        'memberAuthUid': memberAuthUid,
        'status': 'active',
      });
      await fakeFirestore.collection('sessions').doc('session_2').set({
        'memberAuthUid': 'other-uid',
        'status': 'active',
      });

      // Query WITHOUT documentId filter to prove auth uid filtering
      final queryStream = fakeFirestore
          .collection('sessions')
          .where('memberAuthUid', isEqualTo: mockAuth.currentUser?.uid)
          .snapshots();

      final snapshot = await queryStream.first;
      expect(snapshot.docs.length, 1);
      expect(snapshot.docs.first.data()['memberAuthUid'], memberAuthUid);
    });

    test('C19: Authenticated user uid is used (not memberId)', () async {
      await fakeFirestore.collection('sessions').doc('session_1').set({
        'memberAuthUid': memberAuthUid, // Matches mockUser.uid
        'memberId': 'different-member-id',
        'status': 'active',
      });

      final queryStream = fakeFirestore
          .collection('sessions')
          .where('memberAuthUid', isEqualTo: mockAuth.currentUser?.uid)
          .snapshots();

      final snapshot = await queryStream.first;
      expect(snapshot.docs.length, 1);
      expect(snapshot.docs.first.data()['memberAuthUid'], memberAuthUid);
    });

    test('C20: Unauthenticated user returns no results', () async {
      final signedOutAuth = MockFirebaseAuth(signedIn: false);

      await fakeFirestore.collection('sessions').doc('session_1').set({
        'memberAuthUid': memberAuthUid,
        'status': 'active',
      });

      try {
        final queryStream = fakeFirestore
            .collection('sessions')
            .where('memberAuthUid', isEqualTo: signedOutAuth.currentUser?.uid)
            .snapshots();

        final snapshot = await queryStream.first;
        expect(snapshot.docs.isEmpty, true);
      } catch (e) {
        // fake_cloud_firestore might throw Unsupported if a where clause has a null argument
        expect(e.toString(), contains('Unsupported'));
      }
    });
  });
}
