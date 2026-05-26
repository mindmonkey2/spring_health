import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:spring_health_studio/screens/trainer/trainer_member_detail_screen.dart';
import 'package:spring_health_studio/models/member_model.dart';

void main() {
  group('TrainerMemberDetailScreen AjAX Regression Suite', () {
    late FakeFirebaseFirestore fakeFirestore;

    setUp(() {
      fakeFirestore = FakeFirebaseFirestore();
    });

    testWidgets('E23, E24: _buildSessionsTab queries sessions using memberAuthUid', (WidgetTester tester) async {
      final now = Timestamp.now();

      final member = MemberModel(
        id: 'member_id_1',
        name: 'Test Member',
        phone: '1234567890',
        email: 'test@example.com',
        gender: 'Male',
        dateOfBirth: null,
        branch: 'Branch 1',
        category: 'Standard',
        plan: 'Monthly',
        joiningDate: DateTime.now(),
        expiryDate: DateTime.now(),
        paymentMode: 'Cash',
        totalFee: 100,
        discount: 0,
        discountDescription: '',
        finalAmount: 100,
        cashAmount: 100,
        upiAmount: 0,
        dueAmount: 0,
        isActive: true,
        loyaltyMilestonesAwarded: [],
        isArchived: false,
        lastCheckIn: null,
        qrCode: 'QR123',
        createdAt: DateTime.now(),
        trainerId: 'trainer_1',
        photoUrl: null,
        documentHistory: [],
      );

      await fakeFirestore.collection('members').doc('member_id_1').set({'uid': 'auth_uid_1'});

      await fakeFirestore.collection('sessions').doc('session_id_1').set({
        'memberAuthUid': 'auth_uid_1',
        'trainerId': 'trainer_1',
        'status': 'complete',
        'date': now,
        'musclesWorked': ['chest', 'triceps'],
      });

      await tester.pumpWidget(MaterialApp(
        home: TrainerMemberDetailScreen(
          member: member,
          trainerId: 'trainer_1',
          trainerName: 'Trainer Name',
          trainerBranch: 'Branch 1',
          db: fakeFirestore,
        ),
      ));

      await tester.pumpAndSettle();

      await tester.tap(find.text('Sessions'));
      await tester.pumpAndSettle();

      expect(find.text('0 exercises'), findsOneWidget);
    });
  });
}
