import 'package:docdoc/features/checkout/data/models/paypal_transaction_input_model.dart';
import 'package:docdoc/features/checkout/domain/repos/checkout_repo.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'paypal_payment_state.dart';

class PayPalPaymentCubit extends Cubit<PayPalPaymentState> {
  PayPalPaymentCubit(this.checkoutRepo) : super(PayPalPaymentInitial());

  final CheckoutRepo checkoutRepo;

  Future<Map<String, dynamic>?> makePaymentAsync({
    required PayPalApproval approve,
    required PayPalTransactionInputModel transactionInputModel,
  }) async {
    if (isClosed || state is PayPalPaymentLoading) return null;
    emit(PayPalPaymentLoading());
    final data = await checkoutRepo.makePayPalPayment(
      approve: approve,
      transactionInputModel: transactionInputModel,
    );
    if (isClosed) return null;
    return data.fold(
      (failure) {
        emit(PayPalPaymentFailure(failure.message));
        return null;
      },
      (appointment) {
        emit(PayPalPaymentSuccess());
        return appointment;
      },
    );
  }
}
