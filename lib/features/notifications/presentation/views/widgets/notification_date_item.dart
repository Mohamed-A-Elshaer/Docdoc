import 'package:docdoc/core/helper_functions/notification_display_format.dart';
import 'package:docdoc/core/utils/app_colors.dart';
import 'package:docdoc/core/utils/app_text_styles.dart';
import 'package:docdoc/core/utils/assets.dart';
import 'package:docdoc/features/notifications/domain/entities/app_notification_entity.dart';
import 'package:docdoc/features/my_appointments/presentation/views/my_appointments_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class NotificationDateItem extends StatelessWidget {
  const NotificationDateItem({
    super.key,
    required this.item,
    required this.showMarkAllAsRead,
    required this.onMarkAllAsRead,
  });

  final AppNotificationEntity item;
  final bool showMarkAllAsRead;
  final VoidCallback onMarkAllAsRead;

  String get _iconAsset {
    switch (item.kind) {
      case AppNotificationKind.booked:
        return Assets.imagesAppointSuccess;
      case AppNotificationKind.cancelled:
        return Assets.imagesAppointCancellation;
      case AppNotificationKind.rescheduled:
        return Assets.imagesRescheduleIcon;
      case AppNotificationKind.reminder:
        return Assets.imagesReminderIcon;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            children: [
              Text(
                formatNotificationDayLabel(item.createdAt),
                style: TextStyles.medium12.copyWith(
                  color: const Color(0xff9E9E9E),
                ),
              ),
              const Spacer(),
              if (showMarkAllAsRead)
                GestureDetector(
                  onTap: onMarkAllAsRead,
                  child: Text(
                    'Mark all as read',
                    style: TextStyles.regular12.copyWith(
                      color: AppColors.primaryColor,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        InkWell(
          onTap: () =>
              Navigator.of(context).pushNamed(MyAppointmentsView.routeName),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SvgPicture.asset(
                  _iconAsset,
                  width: 40,
                  height: 40,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.listTitle,
                        style: TextStyles.semiBold14.copyWith(
                          color: const Color(0xff242424),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.listDescription,
                        style: TextStyles.regular12.copyWith(
                          color: const Color(0xff757575),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  children: [
                    Text(
                      formatNotificationAge(item.createdAt),
                      style: TextStyles.regular10.copyWith(
                        color: const Color(0xff9E9E9E),
                      ),
                    ),
                    if (!item.isRead) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Color(0xffFF4C5E),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
