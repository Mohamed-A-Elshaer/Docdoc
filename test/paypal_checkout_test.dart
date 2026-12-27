import 'package:docdoc/core/services/paypal_service.dart';
import 'package:docdoc/features/bookAppoint/domain/entities/booking_entity.dart';
import 'package:docdoc/features/bookAppoint/presentation/views/widgets/payment_section.dart';
import 'package:docdoc/features/checkout/data/models/paypal_transaction_input_model.dart';
import 'package:docdoc/features/checkout/data/repos/checkout_repo_impl.dart';
import 'package:docdoc/features/checkout/presentation/cubits/paypal_payment_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show FunctionException;

void main() {
  const input =
      PayPalTransactionInputModel(doctorId: 4, start: '2026-12-27T15:30:00');
  const order = {
    'order_id': 'ORDER1',
    'approval_url': 'https://www.sandbox.paypal.com/checkoutnow?token=ORDER1',
  };

  testWidgets(
      'picker follows the booking when changing between PayPal and card',
      (tester) async {
    final booking = BookingEntity();
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: booking,
      child: const MaterialApp(home: Scaffold(body: PaymentSection())),
    ));
    await tester.tap(find.byType(IconButton).last);
    await tester.pump();
    expect(booking.paymentOptionEntity?.paymentOption, 'PayPal');
    expect(booking.paymentOptionEntity?.isPaymentOptionChosen, isTrue);
    expect(find.byIcon(Icons.radio_button_checked), findsOneWidget);
    await tester.tap(find.byType(IconButton).first);
    await tester.pump();
    expect(booking.paymentOptionEntity?.paymentOption, 'Credit Card');
  });

  test(
      'a missing Edge Function reports an unavailable checkout before approval',
      () async {
    final service = PayPalService(invoke: (_) async {
      throw const FunctionException(status: 404, details: {
        'code': 'NOT_FOUND',
        'message': 'Requested function was not found',
      });
    });
    await expectLater(
      service.makePayment(
        transactionInputModel: input,
        approve: (_, __) async => fail('Unexpected approval request'),
      ),
      throwsA(isA<PayPalPaymentFailedException>().having(
          (error) => error.message,
          'message',
          contains('service was not found'))),
    );
  });

  test('checkout preserves the server configuration error', () async {
    final service = PayPalService(invoke: (_) async {
      throw const FunctionException(status: 503, details: {
        'error': 'PayPal checkout is not configured.',
      });
    });
    await expectLater(
      service.makePayment(
        transactionInputModel: input,
        approve: (_, __) async => fail('Unexpected approval request'),
      ),
      throwsA(isA<PayPalPaymentFailedException>().having(
          (error) => error.message,
          'message',
          'PayPal checkout is not configured.')),
    );
  });

  test('cancellation does not confirm a booking', () async {
    final repo = CheckoutRepoImpl()
      ..payPalService = PayPalService(invoke: (body) async {
        expect(body, {'action': 'start', 'doctor_id': 4, 'start': input.start});
        return order;
      });
    final cubit = PayPalPaymentCubit(repo);
    addTearDown(cubit.close);
    final row = await cubit.makePaymentAsync(
      transactionInputModel: input,
      approve: (url, id) async => false,
    );
    expect(row, isNull);
    expect((cubit.state as PayPalPaymentFailure).errMsg, 'Payment cancelled.');
  });

  test('a lost confirmation retries the same order without repeating approval',
      () async {
    var starts = 0;
    var approvals = 0;
    var confirms = 0;
    final repo = CheckoutRepoImpl()
      ..payPalService = PayPalService(invoke: (body) async {
        if (body['action'] == 'start') {
          starts++;
          return order;
        }
        expect(body, {'action': 'confirm', 'order_id': 'ORDER1'});
        if (++confirms == 1) throw Exception('Connection lost');
        return {'id': 17};
      });
    final cubit = PayPalPaymentCubit(repo);
    addTearDown(cubit.close);
    Future<Map<String, dynamic>?> pay() => cubit.makePaymentAsync(
          transactionInputModel: input,
          approve: (url, id) async {
            expect(url.queryParameters['token'], id);
            approvals++;
            return true;
          },
        );
    expect(await pay(), isNull);
    expect(cubit.state, isA<PayPalPaymentFailure>());
    expect(await pay(), {'id': 17});
    expect(cubit.state, isA<PayPalPaymentSuccess>());
    expect([starts, approvals, confirms], [1, 1, 2]);
  });
}
