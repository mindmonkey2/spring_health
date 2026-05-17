import 'package:flutter_test/flutter_test.dart';
import 'package:spring_health_member/models/payment_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

void main() {
  group('Payment Initiation Flow Requirements', () {
    test('PaymentModel handles missing transactionId safely', () {
        final now = DateTime.now();
        final data = {
          'memberId': 'mem123',
          'amount': 1500.0,
          'planName': '3 Months',
          'paymentMode': 'razorpay_webhook',
          'status': 'paid',
          'paymentDate': Timestamp.fromDate(now),
          'membershipStartDate': Timestamp.fromDate(now),
          'membershipEndDate': Timestamp.fromDate(now.add(const Duration(days: 90))),
          // Note: transactionId is missing
        };

        final model = PaymentModel.fromMap(data, 'doc123');

        expect(model.id, 'doc123');
        expect(model.paymentMode, 'razorpay_webhook');
        expect(model.transactionId, isNull);
    });
  });
}
