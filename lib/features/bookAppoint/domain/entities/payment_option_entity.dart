class PaymentOptionEntity {
  static const creditCard = 'Credit Card';
  static const payPal = 'PayPal';

  final String paymentOption;
  final bool? isPaymentOptionChosen;

  PaymentOptionEntity({
    required this.paymentOption,
    this.isPaymentOptionChosen,
  });
}
