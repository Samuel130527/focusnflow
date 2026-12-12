import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../../services/notification_service.dart';
import '../../app/app_theme.dart';

import '../profile/profile_screen.dart';
import '../rooms/study_rooms_screen.dart';
import '../groups/study_groups_screen.dart';
import '../planner/study_planner_screen.dart';
import '../timer/timer_groups_screen.dart';
import '../schedule/my_schedule_screen.dart';
import '../notifications/notifications_screen.dart';
import '../notifications/push_notification_button.dart';
import '../../services/remote_config_service.dart';
import '../../services/crashlytics_service.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();
    final user = authService.currentUser;
    final name = user?.displayName ?? 'Student';
    final remoteConfig = RemoteConfigService.instance;

    return Scaffold(
      appBar: AppBar(
        title: const Text('FocusNFlow'),
        actions: [
          // Real-time notification bell.
          if (user != null) _NotificationBell(key: ValueKey(user.uid)),
          if (user != null) const PushNotificationButton(),

          if (CrashlyticsService.instance.canTestCrash)
            PopupMenuButton<String>(
              tooltip: 'Crashlytics Testing',
              icon: const Icon(Icons.bug_report_outlined),
              onSelected: (value) async {
                if (value == 'nonfatal') {
                  await CrashlyticsService.instance.recordTestError();

                  if (!context.mounted) return;

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Test error recorded.')),
                  );
                } else if (value == 'crash') {
                  CrashlyticsService.instance.triggerTestCrash();
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'nonfatal',
                  child: Text('Record Test Error'),
                ),
                PopupMenuItem(
                  value: 'crash',
                  child: Text('Trigger Test Crash'),
                ),
              ],
            ),

          // Sign out.
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await authService.logout();
            },
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome, $name!',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primary,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                remoteConfig.announcementMessage,
                style: const TextStyle(fontSize: 16),
              ),

              const SizedBox(height: 24),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your Study Workspace',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Plan your studies, collaborate with friends '
                      'and stay focused on your goals.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              const Text(
                'Quick Actions',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 16),

              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                children: [
                  const _FeatureCard(
                    icon: Icons.meeting_room_outlined,
                    title: 'Study Rooms',
                  ),
                  const _FeatureCard(
                    icon: Icons.groups_outlined,
                    title: 'Study Groups',
                  ),
                  const _FeatureCard(
                    icon: Icons.timer_outlined,
                    title: 'Focus Timer',
                  ),
                  if (remoteConfig.plannerEnabled)
                    const _FeatureCard(
                      icon: Icons.auto_awesome,
                      title: 'AI Planner',
                    ),
                  const _FeatureCard(
                    icon: Icons.calendar_month_outlined,
                    title: 'My Schedule',
                  ),
                  const _FeatureCard(
                    icon: Icons.person_outline,
                    title: 'My Profile',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Dashboard feature card.
class _FeatureCard extends StatelessWidget {
  final IconData icon;
  final String title;

  const _FeatureCard({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),

        onTap: () {
          if (title == 'My Profile') {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfileScreen()),
            );
          } else if (title == 'Study Rooms') {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const StudyRoomsScreen()),
            );
          } else if (title == 'Study Groups') {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const StudyGroupsScreen()),
            );
          } else if (title == 'AI Planner') {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const StudyPlannerScreen()),
            );
          } else if (title == 'Focus Timer') {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TimerGroupsScreen()),
            );
          } else if (title == 'My Schedule') {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MyScheduleScreen()),
            );
          }
        },

        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 38, color: AppTheme.primary),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

// Real-time notification bell.
class _NotificationBell extends StatefulWidget {
  const _NotificationBell({super.key});

  @override
  State<_NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<_NotificationBell> {
  late final Stream<int> _unreadStream;

  @override
  void initState() {
    super.initState();

    _unreadStream = NotificationService().watchUnreadCount();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<int>(
      stream: _unreadStream,
      builder: (context, snapshot) {
        final count = snapshot.data ?? 0;

        return IconButton(
          tooltip: snapshot.hasError
              ? 'Notifications: count unavailable'
              : 'Notifications ($count unread)',

          icon: Badge(
            isLabelVisible: !snapshot.hasError && count > 0,

            label: Text(count > 99 ? '99+' : '$count'),

            child: const Icon(Icons.notifications_outlined),
          ),

          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
            );
          },
        );
      },
    );
  }
}
