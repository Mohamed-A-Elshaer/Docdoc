import 'package:docdoc/core/utils/app_text_styles.dart';
import 'package:docdoc/features/bookAppoint/presentation/views/widgets/payment_option_item.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/entities/booking_entity.dart';
import '../../../domain/entities/payment_option_entity.dart';

class PaymentSection extends StatefulWidget {
  const PaymentSection({super.key});

  @override
  State<PaymentSection> createState() => _PaymentSectionState();
}

class _PaymentSectionState extends State<PaymentSection>
    with AutomaticKeepAliveClientMixin {
  int selectedPaymentOption = -1;

  @override
  Widget build(BuildContext context) {
    super.build(context);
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
        PaymentOptionItem(
            isSelected: selectedPaymentOption == 0,
            isCreditCard: selectedPaymentOption == 0,
            onTap: () {
              setState(() {
                selectedPaymentOption = 0;
                final bookingEntity = context.read<BookingEntity>();
                // Create or update paymentOptionEntity with current selection
                bookingEntity.paymentOptionEntity = PaymentOptionEntity(
                  paymentOption: 'Credit Card',
                  isPaymentOptionChosen: true,
                );
              });
            },
            text: 'Credit Card'),
      ],
    );
  }

  @override
  bool get wantKeepAlive => true;
}
