import 'package:docdoc/core/services/get_it_service.dart';
import 'package:docdoc/features/notifications/data/repos/notifications_repo_impl.dart';
import 'package:docdoc/core/services/user_profile_display_notifier.dart';
import 'package:docdoc/core/utils/app_text_styles.dart';
import 'package:docdoc/core/utils/assets.dart';
import 'package:docdoc/features/notifications/presentation/views/notifications_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class CustomHomeAppBar extends StatelessWidget {
  const CustomHomeAppBar({super.key});

  @override
  Widget build(BuildContext context) {
    final profileNotifier = UserProfileDisplayNotifier.instance;
    final notifications = getIt<NotificationsRepoImpl>();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListenableBuilder(
                listenable: profileNotifier,
                builder: (context, _) {
                  return FutureBuilder<String?>(
                    key: ValueKey(profileNotifier.refreshGeneration),
                    future: profileNotifier.fetchDisplayName(),
                    builder: (context, snapshot) {
                      final name = snapshot.data;
                      final greeting = (name == null) ? 'Hi!' : 'Hi, $name!';
                      return Text(greeting, style: TextStyles.bold18);
                    },
                  );
                },
              ),
              const SizedBox(
                height: 5,
              ),
              Text(
                'How Are you Today?',
                style: TextStyles.regular11
                    .copyWith(color: const Color(0xff616161)),
              ),
            ],
          ),
          const Spacer(),
          GestureDetector(
            onTap: () => Navigator.pushNamed(
              context,
              NotificationsView.routeName,
            ),
            child: ListenableBuilder(
              listenable: notifications,
              child: SvgPicture.asset(Assets.imagesNotificationIcon),
              builder: (context, child) => CircleAvatar(
                backgroundColor: const Color(0xffF5F5F5),
                radius: 28,
                child: Stack(
                  clipBehavior: Clip.none,
                children: [
                  child!,
                  if (notifications.unreadCount > 0)
                    const Positioned(
                      top: -1,
                      right: -1,
                      child:
                          CircleAvatar(radius: 5, backgroundColor: Colors.red),
                    ),
                ],
                ),
              ),
            ),
          )
        ],
      ),
    );
  }
}
