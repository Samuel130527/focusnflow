import 'package:flutter/material.dart';

import '../../models/app_notification.dart';
import '../../services/notification_service.dart';
import '../sessions/session_details_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _service = NotificationService();

  late Stream<List<AppNotification>> _notificationStream;

  bool _busy = false;
  bool _unreadOnly = false;

  @override
  void initState() {
    super.initState();

    _notificationStream = _service.watchNotifications();
  }

  void _changeFilter(bool unreadOnly) {
    if (_unreadOnly == unreadOnly) return;

    setState(() {
      _unreadOnly = unreadOnly;

      _notificationStream = _service.watchNotifications(unreadOnly: unreadOnly);
    });
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  IconData _notificationIcon(AppNotification item) {
    if (item.isInvitation) {
      return Icons.event_available;
    }

    if (item.isConfirmed) {
      return Icons.check_circle_outline;
    }

    if (item.isRevised) {
      return Icons.update;
    }

    if (item.isCancelled) {
      return Icons.event_busy;
    }

    return Icons.notifications_outlined;
  }

  Color _notificationColor(AppNotification item) {
    if (item.isCancelled) return Colors.red;
    if (item.isConfirmed) return Colors.green;
    if (item.isRevised) return Colors.orange.shade800;

    return const Color(0xFF0039A6);
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Just now';

    final local = date.toLocal();

    final time = TimeOfDay.fromDateTime(local).format(context);

    return '${local.month}/${local.day}/${local.year}'
        ' • $time';
  }

  Future<void> _markAllAsRead() async {
    if (_busy) return;

    setState(() => _busy = true);

    try {
      await _service.markAllAsRead();

      _showMessage('Notifications marked as read.');
    } catch (_) {
      _showMessage('Unable to mark all notifications as read.');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _markAsRead(AppNotification item) async {
    if (item.isRead) return;

    try {
      await _service.markAsRead(item.id);
    } catch (_) {
      _showMessage('Unable to mark notification as read.');
    }
  }

  Future<void> _openNotification(AppNotification item) async {
    await _markAsRead(item);

    if (!mounted) return;

    if (!item.canOpenSession) {
      _showMessage('Session details are unavailable.');
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SessionDetailsScreen(
          groupId: item.groupId,
          sessionId: item.sessionId,
        ),
      ),
    );
  }

  Widget _buildNotificationCard(AppNotification item) {
    final color = _notificationColor(item);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: item.isUnread ? const Color(0xFFF0F3FC) : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openNotification(item),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: color.withValues(alpha: 0.12),
                child: Icon(_notificationIcon(item), color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: item.isUnread
                            ? FontWeight.bold
                            : FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(item.message),
                    const SizedBox(height: 8),
                    Text(
                      item.groupName,
                      style: const TextStyle(color: Colors.black54),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatDate(item.createdAt),
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        if (item.canOpenSession)
                          TextButton(
                            onPressed: () => _openNotification(item),
                            child: const Text('View Session'),
                          ),
                        if (item.isUnread)
                          TextButton(
                            onPressed: () => _markAsRead(item),
                            child: const Text('Mark as read'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (item.isUnread)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Icon(Icons.circle, size: 10, color: Color(0xFF0039A6)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          IconButton(
            tooltip: 'Mark all as read',
            onPressed: _busy ? null : _markAllAsRead,
            icon: const Icon(Icons.done_all),
          ),
        ],
      ),
      body: StreamBuilder<List<AppNotification>>(
        stream: _notificationStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Unable to load notifications.'));
          }

          if (snapshot.connectionState == ConnectionState.waiting ||
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final notifications = snapshot.data!;

          final unreadCount = notifications
              .where((item) => item.isUnread)
              .length;

          final visible = _unreadOnly
              ? notifications.where((item) => item.isUnread).toList()
              : notifications;

          return SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Your Notifications',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '$unreadCount unread '
                            'in recent notifications',
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              ChoiceChip(
                                label: const Text('All'),
                                selected: !_unreadOnly,
                                onSelected: (_) => _changeFilter(false),
                              ),
                              const SizedBox(width: 8),
                              ChoiceChip(
                                label: const Text('Unread'),
                                selected: _unreadOnly,
                                onSelected: (_) => _changeFilter(true),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (_busy) const LinearProgressIndicator(),
                    Expanded(
                      child: visible.isEmpty
                          ? Center(
                              child: Text(
                                _unreadOnly
                                    ? 'No unread notifications.'
                                    : 'No notifications yet.',
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: visible.length,
                              itemBuilder: (context, index) {
                                return _buildNotificationCard(visible[index]);
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
