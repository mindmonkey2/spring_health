import 'package:flutter_test/flutter_test.dart';
import 'package:spring_health_studio/models/payment_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

void main() {
  test('MemberDetailScreen payment history handles razorpay fields safely', () {
      final now = DateTime.now();
      final data = {
        'id': 'pay_123',
        'memberId': 'mem_123',
        'memberName': 'John Doe',
        'branch': 'Hanamkonda',
        'amount': 1500.0,
        'paymentMode': 'razorpay_webhook',
        'cashAmount': 0.0,
        'upiAmount': 0.0,
        'discount': 0.0,
        'type': 'renewal',
        'paymentDate': Timestamp.fromDate(now),
      };

      final model = PaymentModel.fromMap(data);
      expect(model.id, 'pay_123');
      expect(model.paymentMode, 'razorpay_webhook');
      expect(model.type, 'renewal');
  });
}
