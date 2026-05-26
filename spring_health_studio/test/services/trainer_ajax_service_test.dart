import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:spring_health_studio/services/trainer_ajax_service.dart';

void main() {
  group('TrainerAjaxService AjAX Regression Suite', () {
    late FakeFirebaseFirestore fakeFirestore;
    const String memberId = 'member_123';
    const String memberAuthUid = 'auth_123';
    const String trainerId = 'trainer_123';
    const String sessionId = 'session_123';

    setUp(() {
      fakeFirestore = FakeFirebaseFirestore();
    });

    test('A1-A5: analyzeAndGenerate queries collections using memberAuthUid', () async {
      await fakeFirestore.collection('members').doc(memberId).set({'uid': memberAuthUid});
      await fakeFirestore.collection('healthProfiles').doc(memberAuthUid).set({'medicalHold': false});
      await fakeFirestore.collection('aiPlans').doc(memberAuthUid).collection('current').doc('current').set({'currentFocus': 'chest'});
      await fakeFirestore.collection('wearableSnapshots').doc(memberAuthUid).collection('daily').doc('latest').set({'musclesWorked': ['back']});

      await fakeFirestore.collection('personalbests').doc(memberId).set({'Squat': {'weightKg': 100}});

      await TrainerAjaxService.analyzeAndGenerate(
        db: fakeFirestore,
        memberId: memberId,
        memberAuthUid: memberAuthUid,
        trainerId: trainerId,
        sessionId: sessionId,
      );

      final sessionDoc = await fakeFirestore.collection('sessions').doc(sessionId).get();
      expect(sessionDoc.exists, true);
      final data = sessionDoc.data()!;
      expect(data['nextSessionFocus'], 'chest');
      expect(data['status'], 'planning');
    });

    test('A6: analyzeAndGenerate writes to sessions, not trainingSessions', () async {
      await fakeFirestore.collection('members').doc(memberId).set({'uid': memberAuthUid});
      await fakeFirestore.collection('healthProfiles').doc(memberAuthUid).set({'medicalHold': false});

      await TrainerAjaxService.analyzeAndGenerate(
        db: fakeFirestore,
        memberId: memberId,
        memberAuthUid: memberAuthUid,
        trainerId: trainerId,
        sessionId: sessionId,
      );

      final sessionDoc = await fakeFirestore.collection('sessions').doc(sessionId).get();
      expect(sessionDoc.exists, true);

      final trainingSessionsSnap = await fakeFirestore.collection('trainingSessions').get();
      expect(trainingSessionsSnap.docs.isEmpty, true);
    });

    test('A7-A9: finalizeSession updates sessions, creates workouts, and is idempotent', () async {
      final now = Timestamp.now();
      await fakeFirestore.collection('sessions').doc(sessionId).set({
        'memberId': memberId,
        'memberAuthUid': memberAuthUid,
        'trainerId': trainerId,
        'status': 'planning',
        'createdAt': now,
        'exercises': [
          {'exerciseName': 'Squat', 'completedSets': 3, 'weightKg': 100, 'reps': 8}
        ],
        'musclesWorked': ['quads'],
        'sessionXpAwarded': false,
      });

      await TrainerAjaxService.finalizeSession(sessionId, db: fakeFirestore);

      final sessionDoc = await fakeFirestore.collection('sessions').doc(sessionId).get();
      expect(sessionDoc.data()!['status'], 'complete');
      expect(sessionDoc.data()!['sessionXpAwarded'], true);

      final workoutsSnap = await fakeFirestore.collection('workouts').get();
      expect(workoutsSnap.docs.length, 1);
      expect(workoutsSnap.docs.first.data()['sessionId'], sessionId);
      expect(workoutsSnap.docs.first.data()['memberId'], memberId);
      expect(workoutsSnap.docs.first.data()['memberAuthUid'], memberAuthUid);

      await TrainerAjaxService.finalizeSession(sessionId, db: fakeFirestore);

      final workoutsSnapAfter = await fakeFirestore.collection('workouts').get();
      expect(workoutsSnapAfter.docs.length, 1);
    });

    test('A10: Medical hold prevents generation', () async {
      await fakeFirestore.collection('members').doc(memberId).set({'uid': memberAuthUid});
      await fakeFirestore.collection('healthProfiles').doc(memberAuthUid).set({'medicalHold': true});

      try {
        await TrainerAjaxService.analyzeAndGenerate(
          db: fakeFirestore,
          memberId: memberId,
          memberAuthUid: memberAuthUid,
          trainerId: trainerId,
          sessionId: sessionId,
        );
      } catch (e) {
        expect(e.toString(), contains('Medical hold active. Cannot generate session.'));
      }

      final sessionDoc = await fakeFirestore.collection('sessions').doc(sessionId).get();
      expect(sessionDoc.exists, true);
      expect(sessionDoc.data()!['status'], 'medical_hold');
    });
  });
}
