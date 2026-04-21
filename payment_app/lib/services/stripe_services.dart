import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/stripe_config.dart';

class StripeServices {

  static const Map<String, String> _testTokens = {

    '1234567891234567': 'tok_visa',
    '1111111111111111': 'tok_visa_debit',
    '7894561230789456': 'tok_mastercard',
    '0000000000777770': 'tok_mastercard_debit',
    '7777777777777777': 'tok_chargedDecline',
    '3698521470000000': 'tok_chargedDeclineInsufficientFunds',

  };

  static Future<Map<String, dynamic>> processPayment({

    required double amount,
    required String cardNumber,
    required String expMonth,
    required String expYear,
    required String cvc,
  }) async {
    final amountInCentavos = (amount * 100).round().toString();
    final cleanCard = cardNumber.replaceAll('', '');
    final token = _testTokens[cleanCard];

    if (token == null) {
      return <String, dynamic>{ 'success': false, 'error': 'unknown test card'};
    }

    try {
      final response = await http.post(
        Uri.parse('${StripeConfig.apiUrl}/payment_intents'),
        headers: <String, String>{
          'authorization': 'Bearer ${StripeConfig.secretKey}',
          'Content_Type': 'application/x-www-form-urlencoded',
        },
        body: <String, String>{
          'amount': amountInCentavos,
          'currency': 'php',
          'payment_method_types[]': 'card',
          'payment_method_data[type]': 'card',
          'payment_method_data[card][token]': token,
          'confirm': 'true',
        },
      );

      final data = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode == 200 && data['status'] == 'succeeded') {
        return {
          'success': true,
          'id': data['id'].toString(),
          'amount': (data['amount'] as num) / 100,
          'status': data['status'].toString(),
        };
      } else {
        final errorMsg = data['error'] is Map
            ? (data['error'] as Map)['message']?.toString() ?? 'Payment Failed'
            : 'Payment Failed';
        return {'success': false, 'error': errorMsg};
      }
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }
}