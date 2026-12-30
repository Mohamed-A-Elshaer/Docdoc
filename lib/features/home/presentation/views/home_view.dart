import 'package:docdoc/core/services/local_notifications_service.dart';
import 'package:docdoc/core/services/get_it_service.dart';
import 'package:docdoc/features/notifications/data/repos/notifications_repo_impl.dart';
import 'package:docdoc/features/my_appointments/presentation/views/my_appointments_view.dart';
import 'package:docdoc/features/home/presentation/views/widgets/home_view_body.dart';
import 'package:docdoc/features/home/presentation/views/widgets/custom_bottom_navigation_bar.dart';
import 'package:docdoc/features/my_appointments/presentation/views/widgets/my_appointments_view_body.dart';
import 'package:docdoc/features/profile/presentation/views/profile_view.dart';
import 'package:docdoc/features/search/presentation/views/widgets/search_view_body.dart';
import 'package:flutter/material.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  static const routeName = 'home';
  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  int _selectedIndex = 0;
  bool _isSearchActive = false;
  late final AppLifecycleListener _lifecycleListener;

  @override
  void initState() {
    super.initState();
    final notifications = getIt<NotificationsRepoImpl>();
    _lifecycleListener = AppLifecycleListener(
      onResume: notifications.fetchNotifications,
    );
    notifications.fetchNotifications();
    LocalNotificationsService.pendingAppointmentNavigation
        .addListener(_openAppointments);
    _openAppointments();
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    LocalNotificationsService.pendingAppointmentNavigation
        .removeListener(_openAppointments);
    super.dispose();
  }

  void _openAppointments() {
    final pending = LocalNotificationsService.pendingAppointmentNavigation;
    if (!pending.value) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !pending.value) return;
      pending.value = false;
      Navigator.of(context, rootNavigator: true)
          .pushNamed(MyAppointmentsView.routeName);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _onItemSelected(int index) {
    setState(() {
      _isSearchActive = false;
      _selectedIndex = index;
    });
  }

  void _onSearchTap() {
    setState(() {
      _isSearchActive = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomeViewBody(),
      const _MainTabPlaceholder(title: 'Messages'),
      const MyAppointmentsViewBody(showBackButton: false),
      ProfileView(onMyAppointmentsTap: () => _onItemSelected(2)),
    ];

    return Scaffold(
      body: _isSearchActive
          ? const SearchViewBody(showBackButton: false, useInTabShell: true)
          : IndexedStack(
              index: _selectedIndex,
              children: pages,
            ),
      bottomNavigationBar: CustomBottomNavigationBar(
        selectedIndex: _selectedIndex,
        onItemSelected: _onItemSelected,
        onSearchTap: _onSearchTap,
        isSearchActive: _isSearchActive,
      ),
    );
  }
}

class _MainTabPlaceholder extends StatelessWidget {
  const _MainTabPlaceholder({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Text('$title feature is coming soon'),
      ),
    );
  }
}
