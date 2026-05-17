import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spring_health_member/screens/home/widgets/membership_expiry_banner.dart';
import 'package:spring_health_member/screens/lockout/membership_expired_screen.dart';
import 'package:spring_health_member/screens/renewal/renewal_screen.dart';
import 'package:spring_health_member/models/member_model.dart';

void main() {
  late MemberModel testMember;
  late MemberModel expiredMember;

  setUp(() {
    testMember = MemberModel(
      id: 'm123',
      name: 'Test Member',
      phone: '1234567890',
      branch: 'Hanamkonda',
      membershipPlan: '1 Month',
      joiningDate: DateTime.now().subtract(const Duration(days: 28)),
      expiryDate: DateTime.now().add(const Duration(days: 2)),
      photoUrl: null,
      fcmToken: null,
      uid: 'u123',
    );

    expiredMember = MemberModel(
      id: 'm123',
      name: 'Test Member',
      phone: '1234567890',
      branch: 'Hanamkonda',
      membershipPlan: '1 Month',
      joiningDate: DateTime.now().subtract(const Duration(days: 35)),
      expiryDate: DateTime.now().subtract(const Duration(days: 5)),
      photoUrl: null,
      fcmToken: null,
      uid: 'u123',
    );
  });

  Widget createTestWidget(Widget child) {
    return MaterialApp(
      home: Scaffold(body: child),
    );
  }

  group('Renewal Flow Navigation Tests', () {
    testWidgets('MembershipExpiryBanner navigates to RenewalScreen on tap', (tester) async {
      await tester.pumpWidget(createTestWidget(MembershipExpiryBanner(member: testMember)));
      await tester.pump(); // Let animations settle
      await tester.pump(const Duration(milliseconds: 500));

      final renewButton = find.text('Renew');
      expect(renewButton, findsOneWidget);

      await tester.ensureVisible(renewButton);
      await tester.tap(renewButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(RenewalScreen), findsOneWidget);
    });

    testWidgets('MembershipExpiredScreen navigates to RenewalScreen on tap', (tester) async {
      // Use a larger surface to prevent overflow during testing
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(createTestWidget(MembershipExpiredScreen(member: expiredMember)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500)); // allow animations

      final renewButton = find.text('RENEW MEMBERSHIP');
      expect(renewButton, findsOneWidget);

      await tester.ensureVisible(renewButton);
      await tester.tap(renewButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(RenewalScreen), findsOneWidget);

      // Reset test window size
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    });
  });
}
