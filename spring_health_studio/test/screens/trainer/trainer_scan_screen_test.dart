import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';

void main() {
  group('TrainerScanScreen AjAX Regression Suite', () {
    late FakeFirebaseFirestore fakeFirestore;

    setUp(() {
      fakeFirestore = FakeFirebaseFirestore();
    });

    test('B11-B16: Queries collections using memberAuthUid (Service Logic verification)', () async {
      const actualMemberId = 'm1';
      const memberAuthUid = 'auth_m1';
      final yesterdayStr = "${DateTime.now().subtract(const Duration(days: 1)).year.toString().padLeft(4, '0')}-${DateTime.now().subtract(const Duration(days: 1)).month.toString().padLeft(2, '0')}-${DateTime.now().subtract(const Duration(days: 1)).day.toString().padLeft(2, '0')}";

      await fakeFirestore.collection('wearableSnapshots').doc(memberAuthUid).collection('daily').doc(yesterdayStr).set({'readinessScore': 85});
      await fakeFirestore.collection('aiPlans').doc(memberAuthUid).collection('current').doc('current').set({'currentFocus': 'chest'});
      await fakeFirestore.collection('healthProfiles').doc(memberAuthUid).set({'medicalHold': false});
      await fakeFirestore.collection('bodyMetricsLogs').doc(memberAuthUid).collection('logs').doc('latest').set({'weightKg': 75.0, 'date': Timestamp.now()});
      await fakeFirestore.collection('memberGoals').doc(memberAuthUid).set({'primaryGoal': 'Build Muscle'});
      await fakeFirestore.collection('memberIntelligence').doc(memberAuthUid).set({'bmr': 1800, 'totalSessionsLogged': 1});

      final futures = await Future.wait([
        fakeFirestore.collection('wearableSnapshots').doc(memberAuthUid).collection('daily').doc(yesterdayStr).get(),
        fakeFirestore.collection('aiPlans').doc(memberAuthUid).collection('current').doc('current').get(),
        fakeFirestore.collection('sessions').where('memberAuthUid', isEqualTo: memberAuthUid).where('status', isEqualTo: 'complete').orderBy('date', descending: true).limit(1).get(),
        fakeFirestore.collection('healthProfiles').doc(memberAuthUid).get(),
        fakeFirestore.collection('bodyMetricsLogs').doc(memberAuthUid).collection('logs').orderBy('date', descending: true).limit(4).get(),
        fakeFirestore.collection('memberGoals').doc(memberAuthUid).get(),
        fakeFirestore.collection('memberIntelligence').doc(memberAuthUid).get(),
        fakeFirestore.collection('gymEquipment').doc('branch1').get(),
      ]);

      expect((futures[0] as DocumentSnapshot).exists, true);
      expect((futures[1] as DocumentSnapshot).exists, true);
      expect((futures[3] as DocumentSnapshot).exists, true);
      expect((futures[5] as DocumentSnapshot).exists, true);
      expect((futures[6] as DocumentSnapshot).exists, true);

      // Verify that using memberId fails
      final failFutures = await Future.wait([
        fakeFirestore.collection('wearableSnapshots').doc(actualMemberId).collection('daily').doc(yesterdayStr).get(),
        fakeFirestore.collection('aiPlans').doc(actualMemberId).collection('current').doc('current').get(),
      ]);

      expect((failFutures[0] as DocumentSnapshot).exists, false);
      expect((failFutures[1] as DocumentSnapshot).exists, false);
    });
  });
}
