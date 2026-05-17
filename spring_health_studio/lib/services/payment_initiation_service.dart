import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';

class PaymentInitiationService {
  static final PaymentInitiationService instance = PaymentInitiationService._internal();
  final FirebaseFunctions _functions = FirebaseFunctions.instance;

  PaymentInitiationService._internal();

  factory PaymentInitiationService() {
    return instance;
  }

  /// Initiates a payment link for a member and returns the link URL.
  Future<String?> generatePaymentLink({
    required String memberId,
    required double amount,
    required String type, // 'renewal' or 'due'
    String? planName,
  }) async {
    try {
      final callable = _functions.httpsCallable('initiateRazorpayPayment');
      final response = await callable.call({
        'memberId': memberId,
        'amount': amount,
        'type': type,
        'planName': planName,
      });

      if (response.data['success'] == true) {
        return response.data['paymentLinkUrl'] as String?;
      } else {
        throw Exception(response.data['error'] ?? 'Unknown error occurred');
      }
    } catch (e) {
      debugPrint('Error generating payment link: $e');
      rethrow;
    }
  }
}
