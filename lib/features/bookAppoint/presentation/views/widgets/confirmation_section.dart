import 'package:docdoc/core/helper_functions/build_error_bar.dart';
import 'package:docdoc/core/utils/app_text_styles.dart';
import 'package:docdoc/core/utils/assets.dart';
import 'package:docdoc/core/helper_models/doctor_model.dart';
import 'package:docdoc/core/helper_models/appointment_model.dart';
import 'package:docdoc/core/services/get_it_service.dart';
import 'package:docdoc/core/widgets/custom_doctor_info_model.dart';
import 'package:docdoc/core/widgets/custom_text_button.dart';
import 'package:docdoc/features/bookAppoint/domain/entities/booking_entity.dart';
import 'package:docdoc/features/bookAppoint/presentation/views/widgets/booking_info_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:docdoc/features/my_appointments/data/appointments_refresh_notifier.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../../core/helper_functions/responsive_dimesions.dart';
import '../../../../../core/widgets/custom_button.dart';

class ConfirmationSection extends StatelessWidget {
  const ConfirmationSection({
    super.key,
    required this.doctorModel,
    required this.pageController,
  });

  final DoctorModel doctorModel;
  final PageController pageController;
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Booking Information',
          style: TextStyles.semiBold16.copyWith(color: const Color(0xff242424)),
        ),
        const SizedBox(
          height: 14,
        ),
        const BookingInfoItem(
          isBookingDetailsSection: false,
        ),
        const SizedBox(
          height: 22,
        ),
        Text(
          'Doctor Information',
          style: TextStyles.semiBold16.copyWith(color: const Color(0xff242424)),
        ),
        const SizedBox(
          height: 8,
        ),
        CustomDoctorInfoModel(
          doctorModel: doctorModel,
          isAboutDoctorView: true,
          height: 80,
          width: 80,
        ),
        const SizedBox(
          height: 40,
        ),
        Text(
          'Payment Information',
          style: TextStyles.semiBold16.copyWith(color: const Color(0xff242424)),
        ),
        const SizedBox(
          height: 20,
        ),
        Consumer<BookingEntity>(
          builder: (context, bookingEntity, child) {
            final paymentOption =
                bookingEntity.paymentOptionEntity?.paymentOption ??
                    'Not selected';

            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Image.asset(
                      Assets.imagesPaypal,
                      height: 40,
                      width: 40,
                    ),
                    const SizedBox(
                      width: 8,
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          paymentOption,
                          style: TextStyles.medium14
                              .copyWith(color: const Color(0xff242424)),
                        ),
                        /*Text(
                          '***** ***** ***** 37842',
                          style: TextStyles.regular10
                              .copyWith(color: const Color(0xff616161)),
                        ),*/
                      ],
                    ),
                  ],
                ),
                SizedBox(
                    width: 80,
                    height: 38,
                    child: CustomTextButton(
                      text: 'Change',
                      onPressed: () {
                        pageController.animateToPage(
                          1,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeIn,
                        );
                      },
                    ))
              ],
            );
          },
        )
      ],
    );
  }

  static void confirmationSheet(
    BuildContext context,
    DoctorModel doctorModel, {
    required Function(AppointmentModel appointment, int? supabaseAppointmentId)
        onBookingSuccess,
  }) {
    // Capture providers from the parent route before showing the modal sheet,
    // since modal routes do not inherit them automatically.
    final bookingEntity = Provider.of<BookingEntity>(context, listen: false);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: ResponsiveDimensions.responsiveHeight(context, 300),
        minHeight: ResponsiveDimensions.responsiveHeight(context, 300),
      ),
      builder: (modalContext) {
        String? paidIntentId;
        var isBooking = false;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  height: 40,
                ),
                Text(
                  'Payment Info',
                  style: TextStyles.semiBold14
                      .copyWith(color: const Color(0xff242424)),
                ),
                const SizedBox(
                  height: 32,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Subtotal',
                      style: TextStyles.regular14
                          .copyWith(color: const Color(0xff757575)),
                    ),
                    Text(
                      '\$${doctorModel.appointPrice.toString()}',
                      style: TextStyles.semiBold14
                          .copyWith(color: const Color(0xff242424)),
                    ),
                  ],
                ),
                const SizedBox(
                  height: 12,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Tax',
                      style: TextStyles.regular14
                          .copyWith(color: const Color(0xff757575)),
                    ),
                    Text(
                      '\$250',
                      style: TextStyles.semiBold14
                          .copyWith(color: const Color(0xff242424)),
                    ),
                  ],
                ),
                const SizedBox(
                  height: 24,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Payment Total',
                      style: TextStyles.semiBold16
                          .copyWith(color: const Color(0xff242424)),
                    ),
                    Text(
                      '\$${(doctorModel.appointPrice + 250).toString()}',
                      style: TextStyles.semiBold16
                          .copyWith(color: const Color(0xff242424)),
                    ),
                  ],
                ),
                const SizedBox(
                  height: 18,
                ),
                StatefulBuilder(
                  builder: (buttonContext, setLocalState) {
                    return CustomButton(
                      text: 'Book Now',
                      isLoading: isBooking,
                      onPressed: () async {
                        if (isBooking) return;
                        final dateTime = bookingEntity.dateTimeEntity;
                        if (dateTime == null ||
                            dateTime.isAvailableTimeChosen != true) {
                          buildErrorBar(
                              buttonContext, 'Please select date and time');
                          return;
                        }
                        if (bookingEntity.paymentOptionEntity?.paymentOption !=
                            'Credit Card') {
                          buildErrorBar(buttonContext,
                              'Select Credit Card to book this appointment.');
                          return;
                        }

                        setLocalState(() => isBooking = true);
                        try {
                          if (paidIntentId == null) {
                            final date = DateFormat('EEEE, dd MMMM yyyy')
                                .parseStrict(dateTime.date);
                            final time = DateFormat('hh.mm a')
                                .parseStrict(dateTime.time);
                            final slot = DateTime(date.year, date.month,
                                date.day, time.hour, time.minute);
                            final checkout = await _callBooking({
                              'action': 'start',
                              'doctor_id': doctorModel.id,
                              'start': DateFormat("yyyy-MM-dd'T'HH:mm:ss")
                                  .format(slot),
                            });
                            if (checkout['paid'] != true) {
                              if (!buttonContext.mounted) return;
                              await Stripe.instance.initPaymentSheet(
                                paymentSheetParameters:
                                    SetupPaymentSheetParameters(
                                  paymentIntentClientSecret:
                                      checkout['client_secret'] as String,
                                  merchantDisplayName: 'Docdoc Corp.',
                                ),
                              );
                              await Stripe.instance.presentPaymentSheet();
                            }
                            paidIntentId = checkout['intent_id'] as String;
                          }

                          final row = await _callBooking(
                              {'action': 'confirm', 'intent_id': paidIntentId});
                          final appointment = AppointmentModel(
                            id: row['id'] as int,
                            doctor: doctorModel,
                            appoint_time: row['start_time'] as String,
                            appoint_end_time: row['end_time'] as String,
                            status: row['status'] as String,
                            notes: row['notes'] as String? ?? '',
                            appoint_price: row['appoint_price'] as String,
                          );
                          getIt<AppointmentsRefreshNotifier>().refresh();
                          if (buttonContext.mounted && context.mounted) {
                            Navigator.of(buttonContext).pop();
                            onBookingSuccess(appointment, appointment.id);
                          }
                        } on FunctionException catch (error) {
                          final details = error.details;
                          if (details is Map &&
                              details['code'] == 'reservation_refunded') {
                            paidIntentId = null;
                          }
                          final message = details is Map
                              ? details['error']?.toString()
                              : null;
                          if (buttonContext.mounted) {
                            buildErrorBar(
                                buttonContext,
                                message ??
                                    'Card booking could not be completed.');
                          }
                        } catch (_) {
                          if (buttonContext.mounted) {
                            buildErrorBar(buttonContext,
                                'Card booking could not be completed. Please try again.');
                          }
                        } finally {
                          if (buttonContext.mounted)
                            setLocalState(() => isBooking = false);
                        }
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static Future<Map<String, dynamic>> _callBooking(
      Map<String, dynamic> body) async {
    final response = await Supabase.instance.client.functions.invoke(
      'booking-card',
      body: body,
    );
    return Map<String, dynamic>.from(response.data as Map);
  }
}
