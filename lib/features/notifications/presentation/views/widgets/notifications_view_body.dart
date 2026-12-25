import 'package:docdoc/core/services/get_it_service.dart';
import 'package:docdoc/core/utils/app_text_styles.dart';
import 'package:docdoc/core/widgets/custom_app_bar.dart';
import 'package:docdoc/core/widgets/custom_button.dart';
import 'package:docdoc/features/notifications/data/repos/notifications_repo_impl.dart';
import 'package:docdoc/features/notifications/presentation/views/widgets/notification_date_item.dart';
import 'package:flutter/material.dart';

class NotificationsViewBody extends StatefulWidget {
  const NotificationsViewBody({super.key});

  @override
  State<NotificationsViewBody> createState() => _NotificationsViewBodyState();
}

class _NotificationsViewBodyState extends State<NotificationsViewBody> {
  final NotificationsRepoImpl _notificationsRepo =
      getIt<NotificationsRepoImpl>();
  bool _initialLoading = true;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    try {
      await _notificationsRepo.fetchNotifications();
    } finally {
      if (mounted) {
        setState(() => _initialLoading = false);
      }
    }
  }

  Future<void> _onRefresh() {
    return _notificationsRepo.fetchNotifications();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _notificationsRepo,
      builder: (context, _) {
        final items = _notificationsRepo.items;
        final newNotsCount = _notificationsRepo.unreadCount;

        return Scaffold(
          appBar: CustomAppBar(
            title: 'Notifications',
            leftPadding: 50,
            showLeading: true,
            showAction: true,
            onTap: () => Navigator.of(context).pop(),
            actionWidget: IgnorePointer(
              child: CustomButton(
                text: '$newNotsCount NEW',
                onPressed: () {},
                width: 58,
                height: 22,
                fontSize: 8,
                padding: EdgeInsets.zero,
                val: 20,
                textStyle: TextStyles.medium8,
              ),
            ),
          ),
          body: _initialLoading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _onRefresh,
                  child: items.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: const [
                            SizedBox(height: 160),
                            Center(
                              child: Text(
                                'No notifications yet',
                                style: TextStyle(color: Color(0xff757575)),
                              ),
                            ),
                          ],
                        )
                      : ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.only(top: 32, bottom: 24),
                          itemCount: items.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 24),
                          itemBuilder: (context, index) {
                            return NotificationDateItem(
                              item: items[index],
                              showMarkAllAsRead: index == 0,
                              onMarkAllAsRead: () {
                                _notificationsRepo.markAllAsRead();
                              },
                            );
                          },
                        ),
                ),
        );
      },
    );
  }
}
