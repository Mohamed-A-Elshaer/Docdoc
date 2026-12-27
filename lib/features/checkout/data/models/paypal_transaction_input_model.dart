// PayPal pricing comes from reserve_booking, never from the device.
class PayPalTransactionInputModel {
  const PayPalTransactionInputModel(
      {required this.doctorId, required this.start});

  final int doctorId;
  final String start;

  Map<String, dynamic> toJson() => {
        'action': 'start',
        'doctor_id': doctorId,
        'start': start,
      };
}

typedef PayPalApproval = Future<bool> Function(Uri approvalUrl, String orderId);
