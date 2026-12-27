import 'dart:developer' as developer;

import 'package:docdoc/features/checkout/data/models/paypal_transaction_input_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PayPalPaymentFailedException implements Exception {
  PayPalPaymentFailedException(this.message);

  final String message;
}

class PayPalService {
  PayPalService(
      {Future<Map<String, dynamic>> Function(Map<String, dynamic>)? invoke})
      : _invoke = invoke ?? _callBooking;

  final Future<Map<String, dynamic>> Function(Map<String, dynamic>) _invoke;

  // Keep the approved order for retries if the confirmation response is lost.
  ({int doctorId, String start, String orderId})? _pending;

  Future<Map<String, dynamic>> makePayment({
    required PayPalApproval approve,
    required PayPalTransactionInputModel transactionInputModel,
  }) async {
    final input = transactionInputModel;
    var action = 'start';
    try {
      final pending = _pending;
      String orderId;
      if (pending != null &&
          pending.doctorId == input.doctorId &&
          pending.start == input.start) {
        orderId = pending.orderId;
      } else {
        final checkout = await _invoke(input.toJson());
        orderId = checkout['order_id'] as String;
        if (checkout['approved'] != true) {
          final url = Uri.parse(checkout['approval_url'] as String);
          if (url.scheme != 'https' ||
              !(url.host == 'paypal.com' || url.host.endsWith('.paypal.com'))) {
            throw PayPalPaymentFailedException('Invalid PayPal checkout URL.');
          }
          if (!await approve(url, orderId)) {
            throw PayPalPaymentFailedException('Payment cancelled.');
          }
        }
        _pending =
            (doctorId: input.doctorId, start: input.start, orderId: orderId);
      }
      action = 'confirm';
      final appointment =
          await _invoke({'action': action, 'order_id': orderId});
      _pending = null;
      return appointment;
    } on FunctionException catch (error) {
      developer.log('booking-paypal $action failed (HTTP ${error.status})',
          name: 'PayPalService');
      final details = error.details;
      if (details is Map) {
        if (details['retry_checkout'] == true) _pending = null;
        if (details['error'] is String) {
          throw PayPalPaymentFailedException(details['error'] as String);
        }
      }
      final message = switch (error.status) {
        404 =>
          'PayPal checkout is unavailable. The booking service was not found.',
        401 => 'Please sign in again to use PayPal.',
        _ when action == 'start' =>
          'Could not start PayPal checkout. Please retry.',
        _ => 'Could not verify PayPal payment. Please retry.',
      };
      throw PayPalPaymentFailedException(message);
    }
  }

  static Future<Map<String, dynamic>> _callBooking(
      Map<String, dynamic> body) async {
    final response = await Supabase.instance.client.functions.invoke(
      'booking-paypal',
      body: body,
    );
    return Map<String, dynamic>.from(response.data as Map);
  }
}
