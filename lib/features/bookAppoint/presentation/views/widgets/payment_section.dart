import 'package:docdoc/core/utils/app_text_styles.dart';
import 'package:docdoc/features/bookAppoint/presentation/views/widgets/payment_option_item.dart';
import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';
import '../../../domain/entities/booking_entity.dart';
import '../../../domain/entities/payment_option_entity.dart';

class PaymentSection extends StatelessWidget {
  const PaymentSection({super.key});

  @override
  Widget build(BuildContext context) {
    final booking = context.watch<BookingEntity>();
    final selected = booking.paymentOptionEntity?.paymentOption;
    return Column(
      children: [
        const SizedBox(
          height: 21,
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              child: Text(
                'Payment Option',
                style: TextStyles.semiBold16
                    .copyWith(color: const Color(0xff070C18)),
              )),
        ),
        const SizedBox(
          height: 10,
        ),
        for (final method in const [
          PaymentOptionEntity.creditCard,
          PaymentOptionEntity.payPal,
        ])
          PaymentOptionItem(
            text: method,
            isSelected: selected == method,
            isCreditCard: method == PaymentOptionEntity.creditCard,
            onTap: () => booking.paymentOptionEntity = PaymentOptionEntity(
              paymentOption: method,
              isPaymentOptionChosen: true,
            ),
          ),
      ],
    );
  }
}
