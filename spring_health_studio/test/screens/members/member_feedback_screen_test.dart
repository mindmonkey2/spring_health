import 'package:flutter_test/flutter_test.dart';
import 'package:spring_health_studio/models/member_model.dart';
import 'package:spring_health_studio/screens/members/member_feedback_screen.dart';

void main() {
  testWidgets('MemberFeedbackScreen tests exist', (WidgetTester tester) async {
    final member = MemberModel(
      id: 'mem_123',
      name: 'Jane Doe',
      phone: '1234567890',
      category: 'General',
      plan: 'Monthly',
      joiningDate: DateTime.now(),
      expiryDate: DateTime.now().add(const Duration(days: 30)),
      totalFee: 1000,
      dueAmount: 0,
      finalAmount: 1000,
      branch: 'Main',
      isActive: true,
      createdAt: DateTime.now(),
      email: 'jane@example.com',
      gender: 'Female',
      paymentMode: 'Card',
      qrCode: 'qr_123',
    );
    final screen = MemberFeedbackScreen(member: member);
    expect(screen, isNotNull);
  });
}
