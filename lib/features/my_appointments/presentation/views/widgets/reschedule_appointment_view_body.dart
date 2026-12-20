import 'dart:async';

import 'package:docdoc/core/helper_functions/build_error_bar.dart';
import 'package:docdoc/core/helper_functions/responsive_dimesions.dart';
import 'package:docdoc/core/widgets/custom_app_bar.dart';
import 'package:docdoc/core/widgets/custom_button.dart';
import 'package:docdoc/features/bookAppoint/domain/entities/booking_entity.dart';
import 'package:docdoc/features/bookAppoint/presentation/views/widgets/booking_details_section.dart';
import 'package:docdoc/features/bookAppoint/presentation/views/widgets/booking_flow_success_header.dart';
import 'package:docdoc/features/bookAppoint/presentation/views/widgets/date_time_section.dart';
import 'package:docdoc/features/bookAppoint/domain/entities/date_time_entity.dart';
import 'package:docdoc/features/my_appointments/presentation/views/reschedule_appointment_view.dart';
import 'package:docdoc/core/services/get_it_service.dart';
import 'package:docdoc/features/bookAppoint/domain/usecases/notify_reschedule_success_usecase.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:docdoc/features/my_appointments/data/appointments_refresh_notifier.dart';

class RescheduleAppointmentViewBody extends StatefulWidget {
  const RescheduleAppointmentViewBody({super.key, required this.args});

  final RescheduleAppointmentArgs args;

  @override
  State<RescheduleAppointmentViewBody> createState() =>
      _RescheduleAppointmentViewBodyState();
}

class _RescheduleAppointmentViewBodyState
    extends State<RescheduleAppointmentViewBody> {
  bool _success = false;
  bool _submitting = false;

  Future<void> _submit() async {
    final bookingEntity = context.read<BookingEntity>();
    final dt = bookingEntity.dateTimeEntity;
    if (dt == null || dt.isAvailableTimeChosen != true) {
      buildErrorBar(context, 'Please choose an appointment time');
      return;
    }

    setState(() => _submitting = true);
    try {
      final date = DateFormat('EEEE, dd MMMM yyyy').parseStrict(dt.date);
      final time = DateFormat('hh.mm a').parseStrict(dt.time);
      final slot =
          DateTime(date.year, date.month, date.day, time.hour, time.minute);
      await Supabase.instance.client.rpc<void>(
        'reschedule_appointment',
        params: {
          'p_appointment_id': widget.args.supabaseAppointmentId,
          'p_start': DateFormat("yyyy-MM-dd'T'HH:mm:ss").format(slot),
        },
      );
      getIt<AppointmentsRefreshNotifier>().refresh();
      if (!mounted) return;
      bookingEntity.dateTimeEntity = DateTimeEntity(
        date: dt.date,
        time: dt.time,
        appointType: dt.appointType,
        isAvailableTimeChosen: true,
      );

      setState(() {
        _success = true;
      });
      unawaited(
        getIt<NotifyRescheduleSuccessUsecase>().call(
          doctorName: widget.args.doctor.name,
          notificationId: widget.args.supabaseAppointmentId,
          appointmentId: widget.args.supabaseAppointmentId,
          appointmentStart: slot,
        ),
      );
    } on PostgrestException catch (error) {
      if (mounted) buildErrorBar(context, error.message);
    } on FormatException {
      if (mounted)
        buildErrorBar(context, 'Please choose a valid appointment time.');
    } catch (_) {
      if (mounted)
        buildErrorBar(context, 'Failed to reschedule. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDetails = _success;

    return Scaffold(
      appBar: CustomAppBar(
        title: 'Reschedule',
        leftPadding: 55,
        onTap: () => Navigator.of(context).pop(),
      ),
      body: Column(
        children: [
          if (isDetails)
            const BookingFlowSuccessHeader(
              title: 'Booking has been rescheduled',
            ),
          Expanded(
            child: Transform.translate(
              offset:
                  Offset(0, ResponsiveDimensions.responsiveHeight(context, 5)),
              child: isDetails
                  ? Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: BookingDetailsSection(
                        doctor: widget.args.doctor,
                        extraSpaceBeforeBookingInformation: 30,
                        extraSpaceBeforeDoctorInformation: 30,
                      ),
                    )
                  : Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 21,
                        horizontal: 24,
                      ),
                      child: DateTimeSection(
                        doctorId: widget.args.doctor.id,
                        initialStartTime: widget.args.initialStartTime,
                        excludeAppointmentRowIdFromBookedSlots:
                            widget.args.supabaseAppointmentId,
                        extraSpaceBeforeAvailableTime: 30,
                        extraSpaceBeforeAppointmentType: 30,
                      ),
                    ),
            ),
          ),
          CustomButton(
            text: isDetails ? 'Done' : 'Reschedule',
            isLoading: _submitting,
            onPressed: () {
              if (isDetails) {
                Navigator.of(context).pop(true);
              } else {
                _submit();
              }
            },
          ),
        ],
      ),
    );
  }
}
